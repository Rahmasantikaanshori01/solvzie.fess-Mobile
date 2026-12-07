import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/features/inbox/repository/api_message_repository.dart';
import 'package:mobile/features/ngl_create/models/ngl_draft.dart';
import 'package:mobile/features/ngl_create/repository/api_ngl_repository.dart';
import 'package:mobile/features/profile/repository/api_account_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemoryTokenStorage implements TokenStorage {
  String? value;

  @override
  Future<String?> readToken() async => value;

  @override
  Future<void> writeToken(String token) async {
    value = token;
  }

  @override
  Future<void> deleteToken() async {
    value = null;
  }
}

class _FakeApiTransport implements ApiTransport {
  final List<({String method, String url, Map<String, String> headers, Map<String, dynamic>? body})> jsonCalls = [];
  final List<({String method, String url, Map<String, String> headers, Map<String, String> fields, List<MultipartFilePayload> files})> multipartCalls = [];

  final Map<String, ApiResponse Function()> _handlers = {};
  Uint8List? fakeDownloadedBytes;

  void stub(String methodAndPathSuffix, ApiResponse Function() handler) {
    _handlers[methodAndPathSuffix] = handler;
  }

  @override
  Future<ApiResponse> sendJson({
    required String method,
    required String url,
    required Map<String, String> headers,
    Map<String, dynamic>? body,
  }) async {
    jsonCalls.add((method: method, url: url, headers: headers, body: body));
    for (final entry in _handlers.entries) {
      if (entry.key.contains(' ')) {
        final parts = entry.key.split(' ');
        final keyMethod = parts.first;
        final pathPart = parts.sublist(1).join(' ');
        if (method == keyMethod && url.endsWith(pathPart)) {
          return entry.value();
        }
      } else if (url.endsWith(entry.key) || url.contains(entry.key)) {
        return entry.value();
      }
    }
    return const ApiResponse(statusCode: 404, body: {'message': 'Not mocked'});
  }

  @override
  Future<ApiResponse> sendMultipart({
    required String method,
    required String url,
    required Map<String, String> headers,
    required Map<String, String> fields,
    required List<MultipartFilePayload> files,
  }) async {
    multipartCalls.add((
      method: method,
      url: url,
      headers: headers,
      fields: fields,
      files: files,
    ));
    for (final entry in _handlers.entries) {
      if (entry.key.contains(' ')) {
        final parts = entry.key.split(' ');
        if (method == parts[0] && url.endsWith(parts[1])) {
          return entry.value();
        }
      }
    }
    return const ApiResponse(statusCode: 404, body: {'message': 'Not mocked'});
  }

  @override
  Future<Uint8List?> downloadBytes(String url) async => fakeDownloadedBytes;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('ApiAccountRepository registers, persists token, restores session, and logs out cleanly', () async {
    final transport = _FakeApiTransport();
    final prefs = await SharedPreferences.getInstance();
    final tokenStorage = _InMemoryTokenStorage();
    final client = ApiClient(
      baseUrl: 'http://localhost:8000',
      transport: transport,
      tokenStorage: tokenStorage,
      preferences: prefs,
    );
    final repo = ApiAccountRepository(client: client, preferences: prefs);

    transport.stub('POST /api/v1/auth/register', () {
      return const ApiResponse(
        statusCode: 201,
        body: {
          'message': 'Akun berhasil dibuat.',
          'data': {
            'token': 'token-device-a',
            'user': {
              'id': 1,
              'username': 'kelas12',
              'email': 'kelas12@solvzie.fess',
              'avatar_url': null,
              'notify_new_message': true,
            },
          },
        },
      );
    });

    await repo.register(
      username: 'kelas12',
      email: 'kelas12@solvzie.fess',
      password: 'password123',
      passwordConfirmation: 'password123',
    );

    expect(repo.isSignedIn, isTrue);
    expect(repo.account.username, 'kelas12');
    expect(tokenStorage.value, 'token-device-a');

    // Simulate app restart with fresh ApiClient/ApiAccountRepository reading secure storage
    final transport2 = _FakeApiTransport();
    transport2.stub('GET /api/v1/auth/me', () {
      return const ApiResponse(
        statusCode: 200,
        body: {
          'data': {
            'id': 1,
            'username': 'kelas12',
            'email': 'kelas12@solvzie.fess',
            'avatar_url': 'http://localhost:8000/storage/avatars/a.jpg',
            'notify_new_message': false,
          },
        },
      );
    });
    final client2 = ApiClient(
      baseUrl: 'http://localhost:8000',
      transport: transport2,
      tokenStorage: tokenStorage,
      preferences: prefs,
    );
    final repo2 = ApiAccountRepository(client: client2, preferences: prefs);

    final restored = await repo2.restoreSession();
    expect(restored, isTrue);
    expect(repo2.account.username, 'kelas12');
    expect(repo2.account.avatarUrl, 'http://localhost:8000/storage/avatars/a.jpg');
    expect(repo2.notifyNewMessage, isFalse);
    expect(
      transport2.jsonCalls.first.headers['Authorization'],
      'Bearer token-device-a',
    );

    // Logout clears token locally
    transport2.stub('POST /api/v1/auth/logout', () {
      return const ApiResponse(statusCode: 200, body: {'message': 'Logout berhasil.'});
    });
    await repo2.signOut();
    expect(repo2.isSignedIn, isFalse);
    expect(tokenStorage.value, isNull);
  });

  test('ApiAccountRepository keeps session alive offline using cached profile when token exists', () async {
    final prefs = await SharedPreferences.getInstance();
    final tokenStorage = _InMemoryTokenStorage()..value = 'persisted-token';

    // First session online caches user info.
    final onlineTransport = _FakeApiTransport();
    onlineTransport.stub('GET /api/v1/auth/me', () {
      return const ApiResponse(
        statusCode: 200,
        body: {
          'data': {
            'id': 7,
            'username': 'budi',
            'email': 'budi@solvzie.fess',
            'notify_new_message': true,
          },
        },
      );
    });
    final onlineRepo = ApiAccountRepository(
      client: ApiClient(
        baseUrl: 'http://localhost:8000',
        transport: onlineTransport,
        tokenStorage: tokenStorage,
        preferences: prefs,
      ),
      preferences: prefs,
    );
    expect(await onlineRepo.restoreSession(), isTrue);

    // Second launch when server returns 503 (offline/server down) still restores session.
    final offlineTransport = _FakeApiTransport();
    offlineTransport.stub('GET /api/v1/auth/me', () {
      return const ApiResponse(statusCode: 503, body: {'message': 'Service unavailable'});
    });
    final offlineRepo = ApiAccountRepository(
      client: ApiClient(
        baseUrl: 'http://localhost:8000',
        transport: offlineTransport,
        tokenStorage: tokenStorage,
        preferences: prefs,
      ),
      preferences: prefs,
    );
    expect(await offlineRepo.restoreSession(), isTrue);
    expect(offlineRepo.isSignedIn, isTrue);
    expect(offlineRepo.account.username, 'budi');
    expect(tokenStorage.value, 'persisted-token');
  });

  test('ApiNglRepository & ApiMessageRepository sync NGL creation, messages, story publish, and archive', () async {
    final transport = _FakeApiTransport()
      ..fakeDownloadedBytes = Uint8List.fromList([1, 2, 3]);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kAuthTokenPrefKey, 'valid-token');
    final client = ApiClient(
      baseUrl: 'http://localhost:8000',
      transport: transport,
      preferences: prefs,
    );

    final msgRepo = ApiMessageRepository(client: client);
    final nglRepo = ApiNglRepository(client: client, messageRepository: msgRepo);

    transport.stub('GET /api/v1/messages', () {
      return ApiResponse(
        statusCode: 200,
        body: {
          'data': [
            {
              'id': 50,
              'ngl_id': 10,
              'ngl_name': 'fess kelas 12',
              'text': 'Semangat ujiannya!',
              'is_read': false,
              'is_archived': false,
              'story_published': false,
              'story_published_at': null,
              'story_shared_count': 0,
              'created_at': DateTime.now().toIso8601String(),
            },
          ],
        },
      );
    });

    await msgRepo.refresh();
    expect(msgRepo.inboxMessageCount, 1);
    expect(msgRepo.unreadCount, 1);

    transport.stub('PATCH /api/v1/messages/50/read', () {
      return ApiResponse(
        statusCode: 200,
        body: {
          'data': {
            'id': 50,
            'ngl_id': 10,
            'ngl_name': 'fess kelas 12',
            'text': 'Semangat ujiannya!',
            'is_read': true,
            'is_archived': false,
            'created_at': DateTime.now().toIso8601String(),
          },
        },
      );
    });
    await msgRepo.markRead('50');
    expect(msgRepo.unreadCount, 0);

    transport.stub('POST /api/v1/messages/50/story-published', () {
      return ApiResponse(
        statusCode: 200,
        body: {
          'data': {
            'id': 50,
            'ngl_id': 10,
            'ngl_name': 'fess kelas 12',
            'text': 'Semangat ujiannya!',
            'is_read': true,
            'is_archived': true,
            'story_published': true,
            'story_published_at': DateTime.now().toIso8601String(),
            'story_shared_count': 1,
            'created_at': DateTime.now().toIso8601String(),
          },
        },
      );
    });
    await msgRepo.markStoryPublished('50', archive: true);
    expect(msgRepo.archivedMessages.length, 1);
    expect(msgRepo.archivedMessages.first.isStoryPublished, isTrue);

    transport.stub('POST /api/v1/ngls', () {
      return const ApiResponse(
        statusCode: 201,
        body: {
          'data': {
            'id': 11,
            'name': 'Curhat IPA',
            'slug': 'curhat-ipa',
            'link': 'https://solvzie.fess/@curhat-ipa',
            'type_label': 'Menfess',
            'background_type': 'photo',
            'gradient_key': 'candySunset',
            'design_image_url': 'http://localhost:8000/storage/ngl-designs/pic.jpg',
            'bubble_position': 'tengah',
            'active': true,
            'deleted': false,
            'message_count': 0,
            'new_message_count': 0,
          },
        },
      );
    });

    await nglRepo.addNgl(
      NglItem(
        id: 'temp',
        name: 'Curhat IPA',
        slug: 'curhat-ipa',
        link: 'https://solvzie.fess/@curhat-ipa',
        backgroundType: BackgroundType.photo,
        photoBytes: Uint8List.fromList([10, 20, 30]),
      ),
    );

    expect(nglRepo.ngls.length, 1);
    expect(nglRepo.ngls.first.id, '11');
    expect(transport.multipartCalls.length, 1);
    expect(transport.multipartCalls.first.files.first.field, 'design_image');

    nglRepo.dispose();
    msgRepo.dispose();
  });
}
