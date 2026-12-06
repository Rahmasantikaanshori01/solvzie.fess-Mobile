import 'dart:typed_data';

import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/features/profile/repository/account_repository.dart';

class ApiAccountRepository extends AccountRepository {
  final ApiClient _client;

  AccountData? _currentAccount;
  bool _notifyNewMessage = true;

  ApiAccountRepository({required ApiClient client}) : _client = client;

  static const AccountData _guestFallback = AccountData(
    id: '',
    username: '',
    email: '',
    passwordHash: '',
  );

  @override
  bool get isRemote => true;

  @override
  bool get isSignedIn => _currentAccount != null;

  @override
  AccountData? get currentAccount => _currentAccount;

  @override
  AccountData get account => _currentAccount ?? _guestFallback;

  @override
  bool get notifyNewMessage => _notifyNewMessage;

  @override
  Future<bool> restoreSession() async {
    final token = await _client.loadSavedToken();
    if (token == null || token.isEmpty) {
      _currentAccount = null;
      notifyListeners();
      return false;
    }

    try {
      final res = await _client.get('/api/v1/auth/me');
      final data = res.data;
      if (data is Map<String, dynamic>) {
        _applyServerUser(data);
        return true;
      }
      return false;
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await _client.clearToken();
        _currentAccount = null;
        notifyListeners();
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> refreshProfile() async {
    if (!_client.hasToken) {
      await _client.loadSavedToken();
      if (!_client.hasToken) return;
    }
    final res = await _client.get('/api/v1/profile');
    final data = res.data;
    if (data is Map<String, dynamic>) {
      _applyServerUser(data);
    }
  }

  @override
  Future<void> register({
    required String username,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final res = await _client.post(
      '/api/v1/auth/register',
      body: {
        'username': username.trim(),
        'email': email.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
        'device_name': 'solvzie-mobile',
      },
    );

    final data = res.data;
    if (data is Map<String, dynamic>) {
      final token = data['token']?.toString() ?? '';
      if (token.isNotEmpty) {
        await _client.setToken(token, persist: true);
      }
      final userJson = data['user'];
      if (userJson is Map<String, dynamic>) {
        _applyServerUser(userJson);
      }
    }
  }

  @override
  Future<bool> signIn({
    required String username,
    required String password,
    bool rememberMe = true,
  }) async {
    final res = await _client.post(
      '/api/v1/auth/login',
      body: {
        'username': username.trim(),
        'password': password,
        'device_name': 'solvzie-mobile',
      },
    );

    final data = res.data;
    if (data is Map<String, dynamic>) {
      final token = data['token']?.toString() ?? '';
      if (token.isEmpty) return false;
      await _client.setToken(token, persist: rememberMe);
      final userJson = data['user'];
      if (userJson is Map<String, dynamic>) {
        _applyServerUser(userJson);
      }
      return true;
    }
    return false;
  }

  @override
  bool signInSync({required String username, required String password}) {
    // Async signIn should be used when backed by API.
    return false;
  }

  @override
  Future<String> requestPasswordReset({required String email}) async {
    final res = await _client.post(
      '/api/v1/auth/forgot-password',
      body: {'email': email.trim()},
    );
    return res.message.isNotEmpty
        ? res.message
        : 'Kalau email ini terdaftar, kami kirim link reset ke kotak masukmu.';
  }

  @override
  Future<bool> isUsernameTaken(String username) async {
    final encoded = Uri.encodeQueryComponent(username.trim());
    final res = await _client.get('/api/v1/profile/check-availability?username=$encoded');
    final data = res.data;
    if (data is Map<String, dynamic> && data['username_available'] is bool) {
      return !(data['username_available'] as bool);
    }
    return false;
  }

  @override
  Future<bool> isEmailTaken(String email) async {
    final encoded = Uri.encodeQueryComponent(email.trim());
    final res = await _client.get('/api/v1/profile/check-availability?email=$encoded');
    final data = res.data;
    if (data is Map<String, dynamic> && data['email_available'] is bool) {
      return !(data['email_available'] as bool);
    }
    return false;
  }

  @override
  Future<void> updateProfile({
    required String username,
    required String email,
  }) async {
    final res = await _client.patch(
      '/api/v1/profile',
      body: {
        'username': username.trim(),
        'email': email.trim(),
      },
    );
    final data = res.data;
    if (data is Map<String, dynamic>) {
      _applyServerUser(data);
    }
  }

  @override
  Future<void> uploadAvatarBytes(
    Uint8List bytes, {
    String fileName = 'avatar.jpg',
    String? localPath,
  }) async {
    final res = await _client.multipart(
      '/api/v1/profile/avatar',
      fields: const {},
      files: [
        MultipartFilePayload(
          field: 'avatar',
          fileName: fileName,
          bytes: bytes,
          contentType: _inferMime(fileName),
        ),
      ],
    );
    final data = res.data;
    if (data is Map<String, dynamic>) {
      _applyServerUser(data, localAvatarPath: localPath);
    }
  }

  @override
  Future<void> updateAvatar({
    String? avatarPath,
    String? avatarUrl,
    bool clearAvatarPath = false,
    bool clearAvatarUrl = false,
  }) async {
    if (clearAvatarPath && clearAvatarUrl) {
      final res = await _client.delete('/api/v1/profile/avatar');
      final data = res.data;
      if (data is Map<String, dynamic>) {
        _applyServerUser(data, forceClearLocalPath: true);
        return;
      }
    }

    if (_currentAccount != null) {
      _currentAccount = _currentAccount!.copyWith(
        avatarPath: avatarPath,
        avatarUrl: avatarUrl,
        clearAvatarPath: clearAvatarPath,
        clearAvatarUrl: clearAvatarUrl,
      );
      notifyListeners();
    }
  }

  @override
  Future<bool> verifyPassword(String plainPassword) async {
    try {
      final res = await _client.post(
        '/api/v1/profile/verify-password',
        body: {'password': plainPassword},
      );
      final data = res.data;
      if (data is Map<String, dynamic>) {
        return data['valid'] == true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    await _client.patch(
      '/api/v1/profile/password',
      body: {
        'old_password': oldPassword,
        'new_password': newPassword,
        'new_password_confirmation': newPassword,
      },
    );
    return true;
  }

  @override
  Future<void> updateNotificationSetting(bool enabled) async {
    _notifyNewMessage = enabled;
    notifyListeners();
    final res = await _client.patch(
      '/api/v1/profile/notifications',
      body: {'notify_new_message': enabled},
    );
    final data = res.data;
    if (data is Map<String, dynamic> && data['notify_new_message'] is bool) {
      _notifyNewMessage = data['notify_new_message'] as bool;
      notifyListeners();
    }
  }

  @override
  Future<void> signOut() async {
    try {
      if (_client.hasToken) {
        await _client.post('/api/v1/auth/logout');
      }
    } catch (_) {
      // Clear local session even if device is offline during logout.
    } finally {
      await _client.clearToken();
      _currentAccount = null;
      _notifyNewMessage = true;
      notifyListeners();
    }
  }

  void _applyServerUser(
    Map<String, dynamic> json, {
    String? localAvatarPath,
    bool forceClearLocalPath = false,
  }) {
    final avatarUrl = json['avatar_url']?.toString();
    final existingPath = forceClearLocalPath
        ? null
        : (localAvatarPath ??
            (avatarUrl != null && avatarUrl.isNotEmpty
                ? _currentAccount?.avatarPath
                : null));

    _currentAccount = AccountData(
      id: (json['id'] ?? '').toString(),
      username: (json['username'] ?? json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      passwordHash: '',
      avatarPath: existingPath,
      avatarUrl: avatarUrl != null && avatarUrl.isNotEmpty ? avatarUrl : null,
    );
    if (json['notify_new_message'] is bool) {
      _notifyNewMessage = json['notify_new_message'] as bool;
    }
    notifyListeners();
  }

  static String _inferMime(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}
