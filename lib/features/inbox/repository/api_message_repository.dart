import 'package:flutter/foundation.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/features/inbox/models/message_item.dart';
import 'package:mobile/features/inbox/repository/message_repository.dart';

class ApiMessageRepository extends MessageRepository {
  final ApiClient _client;

  final List<MessageItem> _items = [];
  bool _isLoading = false;
  String? _errorMessage;

  ApiMessageRepository({required ApiClient client}) : _client = client;

  @override
  bool get isLoading => _isLoading;

  @override
  String? get errorMessage => _errorMessage;

  @override
  List<MessageItem> get messages => List.unmodifiable(_items);

  @override
  List<MessageItem> get allInboxMessages =>
      List.unmodifiable(_items.where((m) => !m.isArchived));

  @override
  List<MessageItem> get unreadMessages =>
      List.unmodifiable(_items.where((m) => !m.isRead && !m.isArchived));

  @override
  List<MessageItem> get archivedMessages =>
      List.unmodifiable(_items.where((m) => m.isArchived));

  @override
  int get unreadCount => _items.where((m) => !m.isRead && !m.isArchived).length;

  @override
  int get inboxMessageCount => _items.where((m) => !m.isArchived).length;

  @override
  List<MessageItem> messagesByNglId(String nglId) =>
      List.unmodifiable(_items.where((m) => m.nglId == nglId));

  @override
  int messageCountForNgl(String nglId) =>
      _items.where((m) => m.nglId == nglId).length;

  @override
  int unreadCountForNgl(String nglId) => _items
      .where((m) => m.nglId == nglId && !m.isRead && !m.isArchived)
      .length;

  @override
  MessageItem? getById(String id) {
    final idx = _items.indexWhere((m) => m.id == id);
    return idx == -1 ? null : _items[idx];
  }

  @override
  Future<void> refresh() async {
    if (!_client.hasToken) {
      await _client.loadSavedToken();
      if (!_client.hasToken) return;
    }

    if (_items.isEmpty) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final res = await _client.get('/api/v1/messages');
      final raw = res.data;
      if (raw is List) {
        _items
          ..clear()
          ..addAll(raw.whereType<Map<String, dynamic>>().map(_fromJson));
        _items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      }
      _errorMessage = null;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Gagal memuat pesan: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  Future<void> markRead(String id) async {
    final idx = _items.indexWhere((m) => m.id == id);
    if (idx != -1 && !_items[idx].isRead) {
      _items[idx] = _items[idx].copyWith(isRead: true);
      notifyListeners();
    }

    try {
      final res = await _client.patch('/api/v1/messages/$id/read');
      final data = res.data;
      if (data is Map<String, dynamic>) {
        _upsertItem(_fromJson(data));
      }
    } catch (_) {
      // Keep UI responsive; next refresh reconciles state.
    }
  }

  @override
  Future<void> archive(String id) async {
    final res = await _client.patch('/api/v1/messages/$id/archive');
    final data = res.data;
    if (data is Map<String, dynamic>) {
      _upsertItem(_fromJson(data));
    }
  }

  @override
  Future<void> unarchive(String id) async {
    final res = await _client.patch('/api/v1/messages/$id/restore');
    final data = res.data;
    if (data is Map<String, dynamic>) {
      _upsertItem(_fromJson(data));
    }
  }

  @override
  Future<void> markStoryPublished(String id, {bool archive = false}) async {
    final res = await _client.post(
      '/api/v1/messages/$id/story-published',
      body: {'archive': archive},
    );
    final data = res.data;
    if (data is Map<String, dynamic>) {
      _upsertItem(_fromJson(data));
    }
  }

  @override
  Future<void> addMessage(MessageItem item) async {
    _upsertItem(item);
  }

  @override
  void clearSessionCache() {
    _items.clear();
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  void _upsertItem(MessageItem item) {
    final idx = _items.indexWhere((m) => m.id == item.id);
    if (idx == -1) {
      _items.insert(0, item);
    } else {
      _items[idx] = item;
    }
    _items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    notifyListeners();
  }

  static MessageItem _fromJson(Map<String, dynamic> json) => fromJson(json);

  /// Parses an API message payload, separating clean message body from
  /// structured `song_request` / `song` metadata (or strict backend trailer).
  @visibleForTesting
  static MessageItem fromJson(Map<String, dynamic> json) {
    final rawContent = (json['text'] ?? json['content'] ?? '').toString();
    final parsed = parseMessageWithSongRequest(
      rawContent: rawContent,
      structuredSong: json['song_request'] ?? json['song'],
    );
    return MessageItem(
      id: (json['id'] ?? '').toString(),
      nglId: (json['ngl_id'] ?? '').toString(),
      nglName: (json['ngl_name'] ?? '-').toString(),
      text: parsed.bodyText,
      songRequest: parsed.songRequest,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      isRead: json['is_read'] == true,
      isArchived: json['is_archived'] == true,
      storyPublishedAt: json['story_published_at'] != null
          ? DateTime.tryParse(json['story_published_at'].toString())
          : null,
      storySharedCount: (json['story_shared_count'] as num?)?.toInt() ?? 0,
    );
  }
}
