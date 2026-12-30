import 'dart:typed_data';

import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/features/inbox/repository/api_message_repository.dart';
import 'package:mobile/features/ngl_create/models/ngl_draft.dart';
import 'package:mobile/features/ngl_create/models/pattern_templates.dart';
import 'package:mobile/features/ngl_create/repository/ngl_repository.dart';

class ApiNglRepository extends NglRepository {
  final ApiClient _client;
  final ApiMessageRepository _messageRepo;

  final List<NglItem> _items = [];
  final List<NglActivityRecord> _activities = [];
  final Map<String, Uint8List> _photoByteCache = {};

  ApiNglRepository({
    required ApiClient client,
    required ApiMessageRepository messageRepository,
  }) : _client = client,
       _messageRepo = messageRepository {
    _messageRepo.addListener(_onMessagesChanged);
  }

  void _onMessagesChanged() {
    notifyListeners();
  }

  @override
  void dispose() {
    _messageRepo.removeListener(_onMessagesChanged);
    super.dispose();
  }

  @override
  List<NglItem> get ngls =>
      List.unmodifiable(_items.where((item) => !item.deleted));

  @override
  List<NglMessageRecord> get messages => List.unmodifiable(
    _messageRepo.messages.map(
      (m) => NglMessageRecord(
        id: m.id,
        nglId: m.nglId,
        body: m.text,
        read: m.isRead,
        archived: m.isArchived,
        createdAt: m.createdAt,
      ),
    ),
  );

  @override
  List<NglActivityRecord> get activities => List.unmodifiable(_activities);

  @override
  int get activeNglCount =>
      _items.where((item) => !item.deleted && item.active).length;

  @override
  int get totalMessageCount => _messageRepo.inboxMessageCount;

  @override
  int get unreadMessageCount => _messageRepo.unreadCount;

  @override
  Future<List<NglItem>> getNgls() async {
    if (!_client.hasToken) {
      await _client.loadSavedToken();
      if (!_client.hasToken) return ngls;
    }

    final nglRes = await _client.get('/api/v1/ngls');
    final rawList = nglRes.data;
    if (rawList is List) {
      final parsed = rawList
          .whereType<Map<String, dynamic>>()
          .map(_fromJson)
          .toList();
      _items
        ..clear()
        ..addAll(parsed);
      notifyListeners();
      // Hydrate remote design images into photoBytes in background so Story & Edit Desain work identically across devices.
      for (final item in parsed) {
        if (item.backgroundType == BackgroundType.photo &&
            item.photoBytes == null &&
            item.photoUrl != null &&
            item.photoUrl!.isNotEmpty) {
          _hydratePhotoBytes(item);
        }
      }
    }

    // Fetch latest dashboard activities as well.
    try {
      final dashRes = await _client.get('/api/v1/dashboard');
      final dashData = dashRes.data;
      if (dashData is Map<String, dynamic> && dashData['activities'] is List) {
        final rawActs = dashData['activities'] as List;
        _activities
          ..clear()
          ..addAll(
            rawActs.whereType<Map<String, dynamic>>().map(_activityFromJson),
          );
        notifyListeners();
      }
    } catch (_) {
      // Non-critical if activities fail independently.
    }

    return ngls;
  }

  @override
  Future<bool> isSlugAvailable(String slug, {String? excludeNglId}) async {
    final normalized = Uri.encodeQueryComponent(slug.trim().toLowerCase());
    final exclude = excludeNglId != null
        ? '&exclude_id=${Uri.encodeQueryComponent(excludeNglId)}'
        : '';
    final res = await _client.get(
      '/api/v1/ngls/check-slug?slug=$normalized$exclude',
    );
    final data = res.data;
    if (data is Map<String, dynamic> && data['available'] is bool) {
      return data['available'] as bool;
    }
    return false;
  }

  @override
  Future<void> addNgl(NglItem item) async {
    final fields = <String, String>{
      'title': item.name,
      'slug': item.slug,
      'type': item.type.toLowerCase(),
      'background_type': _backgroundTypeToApi(item.backgroundType),
      'gradient_key': _gradientToApi(item.gradientKey),
      if (item.backgroundType == BackgroundType.pattern &&
          item.patternTemplate != null)
        'pattern_template': patternTemplateToApi(item.patternTemplate!),
      'bubble_position': _positionToApi(item.bubblePosition),
    };

    final ApiResponse res;
    if (item.backgroundType == BackgroundType.photo &&
        item.photoBytes != null) {
      res = await _client.multipart(
        '/api/v1/ngls',
        fields: fields,
        files: [
          MultipartFilePayload(
            field: 'design_image',
            fileName: 'ngl_design_${DateTime.now().millisecondsSinceEpoch}.jpg',
            bytes: item.photoBytes!,
          ),
        ],
      );
    } else {
      res = await _client.post('/api/v1/ngls', body: fields);
    }

    final data = res.data;
    if (data is Map<String, dynamic>) {
      var created = _fromJson(data);
      if (created.photoUrl != null && item.photoBytes != null) {
        _photoByteCache[created.photoUrl!] = item.photoBytes!;
        created = created.copyWith(photoBytes: item.photoBytes);
      }
      _items.insert(0, created);
      _activities.insert(
        0,
        NglActivityRecord(
          title: 'Link NGL dibuat',
          subtitle: created.name,
          timeLabel: 'Baru saja',
          kind: NglActivityKind.linkShared,
        ),
      );
      notifyListeners();
    }
  }

  @override
  Future<void> updateNgl(NglItem item) async {
    final existingIdx = _items.indexWhere((e) => e.id == item.id);
    final existing = existingIdx != -1 ? _items[existingIdx] : null;

    // 1. If title or slug changed (or Edit Link mode), update NGL metadata
    if (existing == null ||
        existing.name != item.name ||
        existing.slug != item.slug ||
        existing.type != item.type) {
      final res = await _client.patch(
        '/api/v1/ngls/${item.id}',
        body: {
          'title': item.name,
          'slug': item.slug,
          'type': item.type.toLowerCase(),
        },
      );
      final data = res.data;
      if (data is Map<String, dynamic> && existingIdx != -1) {
        _items[existingIdx] = _fromJson(data)
            .copyWith(photoBytes: _items[existingIdx].photoBytes);
      }
    }

    // 2. If design changed, update NGL design
    final designChanged =
        existing == null ||
        existing.backgroundType != item.backgroundType ||
        existing.gradientKey != item.gradientKey ||
        existing.patternTemplate != item.patternTemplate ||
        existing.bubblePosition != item.bubblePosition ||
        !identical(existing.photoBytes, item.photoBytes);

    if (designChanged) {
      final fields = <String, String>{
        'background_type': _backgroundTypeToApi(item.backgroundType),
        'gradient_key': _gradientToApi(item.gradientKey),
        if (item.backgroundType == BackgroundType.pattern &&
            item.patternTemplate != null)
          'pattern_template': patternTemplateToApi(item.patternTemplate!),
        'bubble_position': _positionToApi(item.bubblePosition),
      };

      final ApiResponse res;
      if (item.backgroundType == BackgroundType.photo &&
          item.photoBytes != null &&
          (existing == null ||
              !identical(existing.photoBytes, item.photoBytes))) {
        res = await _client.multipart(
          '/api/v1/ngls/${item.id}/design',
          fields: fields,
          files: [
            MultipartFilePayload(
              field: 'design_image',
              fileName:
                  'ngl_design_${DateTime.now().millisecondsSinceEpoch}.jpg',
              bytes: item.photoBytes!,
            ),
          ],
        );
      } else {
        res = await _client.post(
          '/api/v1/ngls/${item.id}/design',
          body: fields,
        );
      }

      final data = res.data;
      if (data is Map<String, dynamic>) {
        var updated = _fromJson(data);
        if (updated.backgroundType == BackgroundType.photo &&
            updated.photoUrl != null &&
            item.photoBytes != null) {
          _photoByteCache[updated.photoUrl!] = item.photoBytes!;
          updated = updated.copyWith(photoBytes: item.photoBytes);
        }
        final idx = _items.indexWhere((e) => e.id == item.id);
        if (idx != -1) {
          _items[idx] = updated;
        }
      }
    }

    // Sync message display name when link name changes
    await _messageRepo.refresh();
    notifyListeners();
  }

  @override
  Future<void> toggleActive(String id) async {
    final res = await _client.patch('/api/v1/ngls/$id/toggle');
    final data = res.data;
    if (data is Map<String, dynamic>) {
      final updated = _fromJson(data);
      final idx = _items.indexWhere((e) => e.id == id);
      if (idx != -1) {
        _items[idx] = updated.copyWith(photoBytes: _items[idx].photoBytes);
        notifyListeners();
      }
    }
  }

  @override
  Future<void> recordShare(String id) async {
    try {
      await _client.post('/api/v1/ngls/$id/shared');
      final idx = _items.indexWhere((e) => e.id == id);
      if (idx != -1) {
        _activities.insert(
          0,
          NglActivityRecord(
            title: 'Link dibagikan',
            subtitle: _items[idx].name,
            timeLabel: 'Baru saja',
            kind: NglActivityKind.linkShared,
          ),
        );
        notifyListeners();
      }
    } catch (_) {}
  }

  @override
  Future<void> softDelete(String id) async {
    await _client.delete('/api/v1/ngls/$id');
    _items.removeWhere((e) => e.id == id);
    await _messageRepo.refresh();
    notifyListeners();
  }

  @override
  void clearSessionCache() {
    _items.clear();
    _activities.clear();
    _photoByteCache.clear();
    notifyListeners();
  }

  Future<void> _hydratePhotoBytes(NglItem item) async {
    final url = item.photoUrl;
    if (url == null || url.isEmpty) return;

    final cached = _photoByteCache[url];
    if (cached != null) {
      _applyPhotoBytes(item.id, cached);
      return;
    }

    final bytes = await _client.downloadBytes(url);
    if (bytes != null && bytes.isNotEmpty) {
      _photoByteCache[url] = bytes;
      _applyPhotoBytes(item.id, bytes);
    }
  }

  void _applyPhotoBytes(String nglId, Uint8List bytes) {
    final idx = _items.indexWhere((e) => e.id == nglId);
    if (idx != -1) {
      _items[idx] = _items[idx].copyWith(photoBytes: bytes);
      notifyListeners();
    }
  }

  NglItem _fromJson(Map<String, dynamic> json) {
    final rawBg = json['background_type']?.toString().trim().toLowerCase();
    final parsedPattern = patternTemplateFromApi(
      json['pattern_template']?.toString(),
    );
    final BackgroundType bgType;
    if (rawBg == 'photo') {
      bgType = BackgroundType.photo;
    } else if (rawBg == 'pattern' && parsedPattern != null) {
      bgType = BackgroundType.pattern;
    } else {
      bgType = BackgroundType.gradient;
    }
    final rawPhotoUrl = json['design_image_url']?.toString();
    final photoUrl =
        bgType == BackgroundType.photo &&
            rawPhotoUrl != null &&
            rawPhotoUrl.isNotEmpty
        ? rawPhotoUrl
        : null;
    final cachedBytes = photoUrl != null ? _photoByteCache[photoUrl] : null;

    return NglItem(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? json['title'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      link: (json['link'] ?? 'https://solvzie.fess/@${json['slug'] ?? ''}')
          .toString(),
      type: (json['type_label'] ?? 'Menfess').toString(),
      backgroundType: bgType,
      photoUrl: photoUrl,
      photoBytes: cachedBytes,
      gradientKey: _gradientFromApi(json['gradient_key']?.toString()),
      patternTemplate: bgType == BackgroundType.pattern ? parsedPattern : null,
      bubblePosition: _positionFromApi(json['bubble_position']?.toString()),
      active: json['active'] != false,
      deleted: json['deleted'] == true,
      messageCount: (json['message_count'] as num?)?.toInt() ?? 0,
      newMessageCount: (json['new_message_count'] as num?)?.toInt() ?? 0,
    );
  }

  NglActivityRecord _activityFromJson(Map<String, dynamic> json) {
    final kindStr = json['kind']?.toString() ?? 'newMessage';
    final kind = switch (kindStr) {
      'linkShared' || 'linkCreated' => NglActivityKind.linkShared,
      'storyCreated' => NglActivityKind.storyCreated,
      _ => NglActivityKind.newMessage,
    };

    final createdAt = DateTime.tryParse(json['created_at']?.toString() ?? '');
    return NglActivityRecord(
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      timeLabel: _formatActivityTime(createdAt),
      kind: kind,
    );
  }

  static String _formatActivityTime(DateTime? dt) {
    if (dt == null) return 'Baru saja';
    final diff = DateTime.now().difference(dt.toLocal());
    if (diff.inSeconds < 60) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mnt';
    if (diff.inHours < 24) return '${diff.inHours} jam';
    if (diff.inDays == 1) return 'Kemarin';
    return '${diff.inDays} hari';
  }

  static String _backgroundTypeToApi(BackgroundType type) {
    switch (type) {
      case BackgroundType.photo:
        return 'photo';
      case BackgroundType.gradient:
        return 'gradient';
      case BackgroundType.pattern:
        return 'pattern';
    }
  }

  static GradientPreset _gradientFromApi(String? value) {
    switch (value) {
      case 'purplePop':
        return GradientPreset.purplePop;
      case 'mintySky':
        return GradientPreset.mintySky;
      default:
        return GradientPreset.candySunset;
    }
  }

  static String _gradientToApi(GradientPreset preset) {
    switch (preset) {
      case GradientPreset.candySunset:
        return 'candySunset';
      case GradientPreset.purplePop:
        return 'purplePop';
      case GradientPreset.mintySky:
        return 'mintySky';
    }
  }

  static BubblePosition _positionFromApi(String? value) {
    switch (value) {
      case 'atas':
        return BubblePosition.atas;
      case 'bawah':
        return BubblePosition.bawah;
      default:
        return BubblePosition.tengah;
    }
  }

  static String _positionToApi(BubblePosition pos) {
    switch (pos) {
      case BubblePosition.atas:
        return 'atas';
      case BubblePosition.tengah:
        return 'tengah';
      case BubblePosition.bawah:
        return 'bawah';
    }
  }
}
