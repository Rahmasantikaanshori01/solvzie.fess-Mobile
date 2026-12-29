import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:mobile/features/moment/models/moment_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kMomentsStorageKeyPrefix = 'solvzie_moments_v1_';

/// Pre-seeded sample wishes (<= 200 chars, short/long, named/anonymous)
/// matching `samples` in `DesignMobileNew/src/MomentCard.tsx` for local
/// testing of `Ucapan Masuk`, `Detail Ucapan`, and `Story Kartu Momen`.
List<MomentWish> buildSampleMomentWishes(String momentId) {
  final now = DateTime.now();
  const samples = <(String?, String)>[
    (null, 'Semoga semua mimpimu tercapai tahun ini!'),
    (
      'Dinda',
      'Selamat merayakan hari istimewamu! Semoga selalu dikelilingi orang baik dan hal-hal kecil yang bikin kamu tersenyum setiap hari.',
    ),
    ('Rahma', 'Bangga sama kamu. Semoga langkah berikutnya penuh kabar baik!'),
    (null, 'Semoga hari ini jadi kenangan yang hangat.'),
    ('Jihan', 'Peluk jauh dan doa baik untukmu!'),
    ('Rani', 'Bahagia selalu!'),
    (null, 'Jangan lupa rayakan dirimu hari ini, ya.'),
  ];
  return [
    for (var i = 0; i < samples.length; i++)
      MomentWish(
        id: '${momentId}_sample_$i',
        momentId: momentId,
        sender: samples[i].$1,
        text: samples[i].$2,
        createdAt: now.subtract(Duration(minutes: 5 + i * 7)),
        isRead: i >= 3,
      ),
  ];
}

/// Repository contract for Kartu Ucapan (Moment Cards) and their wishes.
///
/// Wishes are strictly scoped per card ID and completely separated from
/// Menfess & Songfess (`NglRepository` / `MessageRepository`).
///
/// Note: Backend `/api/v1/moments` endpoints are not implemented yet, so
/// [LocalMomentRepository] persists per-account state locally using
/// [SharedPreferences] without making any network calls or storing credentials.
abstract class MomentRepository extends ChangeNotifier {
  List<MomentCardItem> get moments;
  String get currentAccountKey;

  MomentCardItem? findById(String id);
  bool isSlugAvailable(String slug, {String? excludeId});

  // Backend-ready async contract
  Future<MomentCardItem> createCard(MomentCardItem card);
  Future<List<MomentCardItem>> listCards();
  Future<List<MomentWish>> listWishes(String cardId);
  Future<void> markRead(String cardId, String wishId);
  Future<void> archive(String cardId, String wishId);
  Future<bool> checkSlugAvailable(String slug, {String? excludeId});

  // Account lifecycle & synchronous-friendly helpers used across existing screens
  Future<void> bindAccount(String accountId);
  Future<void> addMoment(MomentCardItem item);
  Future<void> deleteMoment(String id);
  Future<void> addWish(String momentId, MomentWish wish);
  Future<void> markWishRead(String momentId, String wishId);
  Future<void> archiveWish(String momentId, String wishId);
  void clearSessionCache();
}

/// Account-isolated persistent implementation backed by [SharedPreferences].
class LocalMomentRepository extends MomentRepository {
  static final LocalMomentRepository instance = LocalMomentRepository();

  final SharedPreferences? _injectedPrefs;
  final List<MomentCardItem> _items = [];
  String _accountKey = '';
  bool _loaded = false;

  LocalMomentRepository({SharedPreferences? preferences})
    : _injectedPrefs = preferences;

  @override
  List<MomentCardItem> get moments => List.unmodifiable(_items);

  @override
  String get currentAccountKey => _accountKey;

  @override
  MomentCardItem? findById(String id) {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  bool isSlugAvailable(String slug, {String? excludeId}) {
    final normalized = slug.trim().toLowerCase();
    return !_items.any(
      (item) => item.id != excludeId && item.slug.toLowerCase() == normalized,
    );
  }

  @override
  Future<MomentCardItem> createCard(MomentCardItem card) async {
    await addMoment(card);
    return card;
  }

  @override
  Future<List<MomentCardItem>> listCards() async => moments;

  @override
  Future<List<MomentWish>> listWishes(String cardId) async {
    final item = findById(cardId);
    return item?.activeWishes ?? const [];
  }

  @override
  Future<void> markRead(String cardId, String wishId) =>
      markWishRead(cardId, wishId);

  @override
  Future<void> archive(String cardId, String wishId) =>
      archiveWish(cardId, wishId);

  @override
  Future<bool> checkSlugAvailable(String slug, {String? excludeId}) async =>
      isSlugAvailable(slug, excludeId: excludeId);

  String _storageKeyFor(String accountId) {
    final safe = accountId.trim().isEmpty ? 'default' : accountId.trim();
    return '$kMomentsStorageKeyPrefix$safe';
  }

  Future<SharedPreferences> _getPrefs() async =>
      _injectedPrefs ?? await SharedPreferences.getInstance();

  @override
  Future<void> bindAccount(String accountId) async {
    final nextKey = _storageKeyFor(accountId);
    if (_loaded && _accountKey == nextKey) return;
    _accountKey = nextKey;
    _items.clear();
    _loaded = false;

    final prefs = await _getPrefs();
    // Guard against concurrent account switch during async read.
    if (_accountKey != nextKey) return;

    final raw = prefs.getString(nextKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final entry in decoded) {
            if (entry is Map<String, dynamic>) {
              _items.add(MomentCardItem.fromJson(entry));
            } else if (entry is Map) {
              _items.add(
                MomentCardItem.fromJson(Map<String, dynamic>.from(entry)),
              );
            }
          }
        }
      } catch (e) {
        debugPrint('LocalMomentRepository decode error: $e');
      }
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    if (_accountKey.isEmpty) return;
    final prefs = await _getPrefs();
    final encoded = jsonEncode(_items.map((e) => e.toJson()).toList());
    await prefs.setString(_accountKey, encoded);
  }

  @override
  Future<void> addMoment(MomentCardItem item) async {
    if (_accountKey.isEmpty) {
      await bindAccount(item.ownerId);
    }
    _items.insert(0, item);
    notifyListeners();
    await _persist();
  }

  @override
  Future<void> deleteMoment(String id) async {
    final before = _items.length;
    _items.removeWhere((item) => item.id == id);
    if (_items.length == before) return;
    notifyListeners();
    await _persist();
  }

  @override
  Future<void> addWish(String momentId, MomentWish wish) async {
    final idx = _items.indexWhere((item) => item.id == momentId);
    if (idx == -1) return;
    final current = _items[idx];
    final updatedWishes = [wish, ...current.wishes];
    _items[idx] = current.copyWith(wishes: updatedWishes);
    notifyListeners();
    await _persist();
  }

  @override
  Future<void> markWishRead(String momentId, String wishId) async {
    final idx = _items.indexWhere((item) => item.id == momentId);
    if (idx == -1) return;
    final current = _items[idx];
    bool changed = false;
    final updatedWishes = current.wishes.map((w) {
      if (w.id == wishId && !w.isRead) {
        changed = true;
        return w.copyWith(isRead: true);
      }
      return w;
    }).toList();
    if (!changed) return;
    _items[idx] = current.copyWith(wishes: updatedWishes);
    notifyListeners();
    await _persist();
  }

  @override
  Future<void> archiveWish(String momentId, String wishId) async {
    final idx = _items.indexWhere((item) => item.id == momentId);
    if (idx == -1) return;
    final current = _items[idx];
    bool changed = false;
    final updatedWishes = current.wishes.map((w) {
      if (w.id == wishId && !w.isArchived) {
        changed = true;
        return w.copyWith(isArchived: true);
      }
      return w;
    }).toList();
    if (!changed) return;
    _items[idx] = current.copyWith(wishes: updatedWishes);
    notifyListeners();
    await _persist();
  }

  @override
  void clearSessionCache() {
    _items.clear();
    _accountKey = '';
    _loaded = false;
    notifyListeners();
  }
}
