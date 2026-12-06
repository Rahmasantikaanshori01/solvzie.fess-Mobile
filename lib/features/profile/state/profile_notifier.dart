import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/features/ngl_create/services/image_picker_service.dart';
import 'package:mobile/features/profile/repository/account_repository.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Accordion sections inside Profile settings card.
enum ProfileSection { none, editProfil, ubahPassword }

/// Key for storing notification toggle in SharedPreferences.
const String kPesanBaruNotifPrefKey = 'pesanBaruNotif';

/// Prefix for storing local profile avatar file path per account in SharedPreferences.
const String kProfileAvatarPathPrefPrefix = 'profileAvatarPath_';

/// State controller for the Profile screen, backed by [AccountRepository] and [SharedPreferences].
class ProfileNotifier extends ChangeNotifier {
  ProfileNotifier({
    required AccountRepository repository,
    SharedPreferences? preferences,
    Future<Directory> Function()? documentsDirectoryProvider,
  })  : _repository = repository,
        _preferences = preferences,
        _documentsDirectoryProvider =
            documentsDirectoryProvider ?? getApplicationDocumentsDirectory {
    _repository.addListener(_onAccountChanged);
    _pesanBaruNotif = _repository.notifyNewMessage;
    if (_preferences != null) {
      if (!_repository.isRemote) {
        _pesanBaruNotif = _preferences!.getBool(kPesanBaruNotifPrefKey) ?? true;
        _restoreAvatarFromPrefs(_preferences!);
      }
    } else {
      loadPreferences();
    }
  }

  final AccountRepository _repository;
  SharedPreferences? _preferences;
  final Future<Directory> Function() _documentsDirectoryProvider;
  bool _disposed = false;

  void _onAccountChanged() {
    if (!_disposed) {
      if (_repository.isRemote) {
        _pesanBaruNotif = _repository.notifyNewMessage;
      }
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _repository.removeListener(_onAccountChanged);
    super.dispose();
  }

  AccountData get account => _repository.account;

  // ── Notification toggle ────────────────────────────────────────────────────
  bool _pesanBaruNotif = true;
  bool get pesanBaruNotif => _pesanBaruNotif;

  Future<void> loadPreferences() async {
    if (_repository.isRemote) {
      try {
        await _repository.refreshProfile();
      } catch (_) {}
      if (!_disposed) {
        _pesanBaruNotif = _repository.notifyNewMessage;
        notifyListeners();
      }
      return;
    }

    final prefs = _preferences ?? await SharedPreferences.getInstance();
    if (_disposed) return;
    _preferences = prefs;
    final stored = prefs.getBool(kPesanBaruNotifPrefKey) ?? true;
    if (_pesanBaruNotif != stored) {
      _pesanBaruNotif = stored;
      notifyListeners();
    }
    await _restoreAvatarFromPrefs(prefs);
  }

  String get _avatarPrefKey =>
      '$kProfileAvatarPathPrefPrefix${account.id.isNotEmpty ? account.id : 'default'}';

  Future<void> _restoreAvatarFromPrefs(SharedPreferences prefs) async {
    final storedPath = prefs.getString(_avatarPrefKey);
    if (storedPath == null || storedPath.isEmpty) return;
    if (!kIsWeb && !File(storedPath).existsSync()) {
      await prefs.remove(_avatarPrefKey);
      return;
    }
    if (account.avatarPath != storedPath) {
      await _repository.updateAvatar(avatarPath: storedPath);
    }
  }

  Future<void> toggleNotif(bool value) async {
    _pesanBaruNotif = value;
    _toastMessage = value ? 'Notifikasi aktif' : 'Notifikasi dimatikan';
    notifyListeners();

    if (_repository.isRemote) {
      try {
        await _repository.updateNotificationSetting(value);
      } on ApiException catch (e) {
        _toastMessage = e.message;
        _toastIsError = true;
        if (!_disposed) notifyListeners();
      }
      return;
    }

    final prefs = _preferences ?? await SharedPreferences.getInstance();
    if (_disposed) return;
    _preferences = prefs;
    await prefs.setBool(kPesanBaruNotifPrefKey, value);
  }

  // ── Accordion ──────────────────────────────────────────────────────────────
  ProfileSection _openSection = ProfileSection.none;
  ProfileSection get openSection => _openSection;

  void toggleSection(ProfileSection section) {
    _openSection = (_openSection == section) ? ProfileSection.none : section;
    _clearFieldErrors();
    notifyListeners();
  }

  // ── Per-field errors ───────────────────────────────────────────────────────
  String? _usernameError;
  String? get usernameError => _usernameError;

  String? _emailError;
  String? get emailError => _emailError;

  String? _oldPasswordError;
  String? get oldPasswordError => _oldPasswordError;

  String? _newPasswordError;
  String? get newPasswordError => _newPasswordError;

  String? _confirmPasswordError;
  String? get confirmPasswordError => _confirmPasswordError;

  void clearUsernameError() {
    if (_usernameError == null) return;
    _usernameError = null;
    notifyListeners();
  }

  void clearEmailError() {
    if (_emailError == null) return;
    _emailError = null;
    notifyListeners();
  }

  void clearOldPasswordError() {
    if (_oldPasswordError == null) return;
    _oldPasswordError = null;
    notifyListeners();
  }

  void clearNewPasswordError() {
    if (_newPasswordError == null) return;
    _newPasswordError = null;
    notifyListeners();
  }

  void clearConfirmPasswordError() {
    if (_confirmPasswordError == null) return;
    _confirmPasswordError = null;
    notifyListeners();
  }

  void _clearFieldErrors() {
    _usernameError = null;
    _emailError = null;
    _oldPasswordError = null;
    _newPasswordError = null;
    _confirmPasswordError = null;
  }

  // ── Async state & toast feedback ───────────────────────────────────────────
  bool _isSaving = false;
  bool get isSaving => _isSaving;

  String? _toastMessage;
  String? get toastMessage => _toastMessage;

  bool _toastIsError = false;
  bool get toastIsError => _toastIsError;

  void clearToast() {
    _toastMessage = null;
    _toastIsError = false;
  }

  // ── Profile Avatar ─────────────────────────────────────────────────────────
  Future<bool> pickAndSaveAvatar({
    required ImageSource source,
    ImagePickerService? pickerService,
    BuildContext? context,
  }) async {
    if (_isSaving) return false;
    _isSaving = true;
    notifyListeners();

    try {
      final service = pickerService ?? DefaultImagePickerService();
      final picked = await service.pickProfileImage(
        source: source,
        context: context,
      );
      if (picked == null) {
        return false;
      }

      String? savedPath = picked.path;
      if (!kIsWeb) {
        final docsDir = await _documentsDirectoryProvider();
        final safeId = account.id.isNotEmpty ? account.id : 'user';
        final targetFile = File(
          '${docsDir.path}/avatar_${safeId}_${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
        targetFile.writeAsBytesSync(picked.bytes, flush: true);

        final oldPath = account.avatarPath;
        if (oldPath != null && oldPath.isNotEmpty && oldPath != targetFile.path) {
          try {
            final oldFile = File(oldPath);
            if (oldFile.existsSync()) {
              oldFile.deleteSync();
            }
          } catch (_) {}
        }
        savedPath = targetFile.path;
      }

      if (savedPath != null && savedPath.isNotEmpty) {
        final prefs = _preferences ?? await SharedPreferences.getInstance();
        if (!_disposed) {
          _preferences = prefs;
          await prefs.setString(_avatarPrefKey, savedPath);
        }
      }

      await _repository.uploadAvatarBytes(
        picked.bytes,
        fileName: picked.name,
        localPath: savedPath,
      );
      _toastMessage = 'Foto profil diperbarui';
      _toastIsError = false;
      return true;
    } on ApiException catch (e) {
      _toastMessage = e.message;
      _toastIsError = true;
      return false;
    } catch (e) {
      debugPrint('ProfileNotifier.pickAndSaveAvatar error: $e');
      _toastMessage = 'Izin akses ditolak atau gagal memilih foto';
      _toastIsError = true;
      return false;
    } finally {
      _isSaving = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> removeAvatar() async {
    if (_isSaving) return;
    _isSaving = true;
    notifyListeners();

    try {
      final oldPath = account.avatarPath;
      if (!kIsWeb && oldPath != null && oldPath.isNotEmpty) {
        try {
          final file = File(oldPath);
          if (file.existsSync()) {
            await file.delete();
          }
        } catch (_) {}
      }

      final prefs = _preferences ?? await SharedPreferences.getInstance();
      if (!_disposed) {
        _preferences = prefs;
        await prefs.remove(_avatarPrefKey);
      }

      await _repository.updateAvatar(
        clearAvatarPath: true,
        clearAvatarUrl: true,
      );
      _toastMessage = 'Foto profil dihapus';
      _toastIsError = false;
    } finally {
      _isSaving = false;
      if (!_disposed) notifyListeners();
    }
  }

  // ── Edit profil ────────────────────────────────────────────────────────────
  Future<bool> saveProfile({
    required String username,
    required String email,
  }) async {
    if (_isSaving) return false;

    final trimmedUsername = username.trim();
    final trimmedEmail = email.trim();

    if (trimmedUsername == account.username && trimmedEmail == account.email) {
      _clearFieldErrors();
      _toastMessage = 'Tidak ada perubahan';
      notifyListeners();
      return false;
    }

    _isSaving = true;
    _usernameError = null;
    _emailError = null;
    notifyListeners();

    try {
      String? uErr;
      String? eErr;

      if (trimmedUsername.length < 3) {
        uErr = 'Minimal 3 karakter, ya.';
      } else if (trimmedUsername.toLowerCase() !=
              account.username.toLowerCase() &&
          await _repository.isUsernameTaken(trimmedUsername)) {
        uErr = 'Username sudah dipakai';
      }

      if (!isValidAccountEmail(trimmedEmail)) {
        eErr = 'Masukkan email yang valid.';
      } else if (trimmedEmail.toLowerCase() != account.email.toLowerCase() &&
          await _repository.isEmailTaken(trimmedEmail)) {
        eErr = 'Email sudah dipakai';
      }

      if (uErr != null || eErr != null) {
        _usernameError = uErr;
        _emailError = eErr;
        return false;
      }

      await _repository.updateProfile(
        username: trimmedUsername,
        email: trimmedEmail,
      );
      _openSection = ProfileSection.none;
      _clearFieldErrors();
      _toastMessage = 'Profil diperbarui';
      return true;
    } on ApiException catch (e) {
      final uErr = e.firstFieldError('username');
      final eErr = e.firstFieldError('email');
      if (uErr != null || eErr != null) {
        _usernameError = uErr;
        _emailError = eErr;
      } else if (e.message.toLowerCase().contains('email')) {
        _emailError = e.message;
      } else {
        _usernameError = e.message;
      }
      return false;
    } on ArgumentError catch (e) {
      final msg = '${e.message}';
      if (msg.toLowerCase().contains('email')) {
        _emailError = msg;
      } else {
        _usernameError = msg;
      }
      return false;
    } finally {
      _isSaving = false;
      if (!_disposed) notifyListeners();
    }
  }

  // ── Ubah password ──────────────────────────────────────────────────────────
  Future<bool> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (_isSaving) return false;

    _isSaving = true;
    _oldPasswordError = null;
    _newPasswordError = null;
    _confirmPasswordError = null;
    notifyListeners();

    try {
      String? oldErr;
      String? newErr;
      String? confirmErr;

      final oldValid =
          oldPassword.isNotEmpty && await _repository.verifyPassword(oldPassword);
      if (!oldValid) {
        oldErr = 'Password lama salah';
      }

      if (newPassword.length < 6) {
        newErr = 'Password minimal 6 karakter.';
      } else if (oldValid && newPassword == oldPassword) {
        newErr = 'Password baru harus beda dari yang lama';
      }

      if (confirmPassword != newPassword) {
        confirmErr = 'Password belum sama.';
      }

      if (oldErr != null || newErr != null || confirmErr != null) {
        _oldPasswordError = oldErr;
        _newPasswordError = newErr;
        _confirmPasswordError = confirmErr;
        return false;
      }

      final ok = await _repository.changePassword(
        oldPassword: oldPassword,
        newPassword: newPassword,
      );
      if (!ok) {
        _oldPasswordError = 'Password lama salah';
        return false;
      }

      _openSection = ProfileSection.none;
      _clearFieldErrors();
      _toastMessage = 'Password berhasil diubah';
      return true;
    } on ApiException catch (e) {
      final oldErr = e.firstFieldError('old_password');
      final newErr = e.firstFieldError('new_password');
      if (oldErr != null) {
        _oldPasswordError = oldErr;
      } else if (newErr != null) {
        _newPasswordError = newErr;
      } else if (e.message.toLowerCase().contains('lama')) {
        _oldPasswordError = e.message;
      } else {
        _newPasswordError = e.message;
      }
      return false;
    } on ArgumentError catch (e) {
      _newPasswordError = '${e.message}';
      return false;
    } finally {
      _isSaving = false;
      if (!_disposed) notifyListeners();
    }
  }

  // ── Logout ─────────────────────────────────────────────────────────────────
  Future<void> signOut() async {
    _openSection = ProfileSection.none;
    _clearFieldErrors();
    _toastMessage = null;
    await _repository.signOut();
  }
}
