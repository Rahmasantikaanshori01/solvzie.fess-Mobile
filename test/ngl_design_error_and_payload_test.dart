import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/features/inbox/repository/api_message_repository.dart';
import 'package:mobile/features/links/screens/links_screen.dart';
import 'package:mobile/features/ngl_create/models/ngl_draft.dart';
import 'package:mobile/features/ngl_create/models/pattern_templates.dart';
import 'package:mobile/features/ngl_create/repository/api_ngl_repository.dart';
import 'package:mobile/features/ngl_create/screens/tema_screen.dart';
import 'package:mobile/features/ngl_create/services/image_picker_service.dart';
import 'package:mobile/features/ngl_create/services/ngl_error_formatter.dart';
import 'package:mobile/features/ngl_create/state/ngl_create_controller.dart';
import 'package:mobile/features/premium/models/membership_models.dart';
import 'package:mobile/features/premium/repository/membership_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemTokenStorage implements TokenStorage {
  String? token;

  _MemTokenStorage(this.token);

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> writeToken(String value) async {
    token = value;
  }

  @override
  Future<void> deleteToken() async {
    token = null;
  }
}

class _MockDesignTransport implements ApiTransport {
  final List<({String method, String url, Map<String, dynamic>? body})>
  jsonCalls = [];
  final List<
    ({
      String method,
      String url,
      Map<String, String> fields,
      List<MultipartFilePayload> files,
    })
  >
  multipartCalls = [];

  final Map<String, ApiResponse Function()> _handlers = {};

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
    jsonCalls.add((method: method, url: url, body: body));
    for (final entry in _handlers.entries) {
      if (entry.key.contains(' ')) {
        final parts = entry.key.split(' ');
        if (method == parts.first && url.endsWith(parts.sublist(1).join(' '))) {
          return entry.value();
        }
      }
    }
    return const ApiResponse(statusCode: 200, body: {'data': []});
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
      fields: fields,
      files: files,
    ));
    for (final entry in _handlers.entries) {
      if (entry.key.contains(' ')) {
        final parts = entry.key.split(' ');
        if (method == parts.first && url.endsWith(parts.sublist(1).join(' '))) {
          return entry.value();
        }
      }
    }
    return const ApiResponse(statusCode: 404, body: {'message': 'Not stubbed'});
  }

  @override
  Future<Uint8List?> downloadBytes(String url) async => null;
}

void main() {
  test(
    'friendlyNglErrorMessage maps raw backend errors to clear Indonesian text',
    () {
      expect(
        friendlyNglErrorMessage(
          const ApiException(
            statusCode: 422,
            message: 'The selected background type is invalid.',
          ),
        ),
        'Tipe background yang dipilih tidak valid.',
      );

      expect(
        friendlyNglErrorMessage(
          const ApiException(
            statusCode: 503,
            message: 'Layanan unggah gambar belum siap. Coba lagi nanti.',
          ),
        ),
        'Layanan unggah gambar belum siap. Coba lagi nanti.',
      );

      expect(
        friendlyNglErrorMessage(
          const ApiException(statusCode: 401, message: 'Unauthenticated.'),
        ),
        'Sesi kamu sudah berakhir. Silakan masuk ulang.',
      );

      expect(
        friendlyNglErrorMessage(Exception('SocketException')),
        'Gagal menyimpan desain. Coba lagi sebentar.',
      );
    },
  );

  test('ApiNglRepository sends pattern_template and preserves prior state when save fails', () async {
    SharedPreferences.setMockInitialValues({});
    final transport = _MockDesignTransport();
    final client = ApiClient(
      tokenStorage: _MemTokenStorage('token-123'),
      transport: transport,
      baseUrl: 'http://localhost:8000',
    );
    final msgRepo = ApiMessageRepository(client: client);
    final nglRepo = ApiNglRepository(
      client: client,
      messageRepository: msgRepo,
    );

    transport.stub('GET /api/v1/ngls', () {
      return const ApiResponse(
        statusCode: 200,
        body: {
          'data': [
            {
              'id': 1,
              'name': 'Fess Utama',
              'slug': 'fess-utama',
              'link': 'https://solvzie.fess/@fess-utama',
              'type_label': 'Menfess',
              'background_type': 'gradient',
              'gradient_key': 'candySunset',
              'pattern_template': null,
              'design_image_url': null,
              'bubble_position': 'tengah',
              'active': true,
              'deleted': false,
              'message_count': 0,
              'new_message_count': 0,
            },
          ],
        },
      );
    });
    transport.stub('GET /api/v1/messages', () {
      return const ApiResponse(statusCode: 200, body: {'data': []});
    });

    await nglRepo.getNgls();

    // 1. Failing photo upload (503) leaves existing gradient item unchanged
    transport.stub('POST /api/v1/ngls/1/design', () {
      return const ApiResponse(
        statusCode: 503,
        body: {'message': 'Layanan unggah gambar belum siap. Coba lagi nanti.'},
      );
    });

    await expectLater(
      () => nglRepo.updateNgl(
        NglItem(
          id: '1',
          name: 'Fess Utama',
          slug: 'fess-utama',
          link: 'https://solvzie.fess/@fess-utama',
          backgroundType: BackgroundType.photo,
          photoBytes: Uint8List.fromList([1, 2, 3]),
        ),
      ),
      throwsA(isA<ApiException>()),
    );
    expect(nglRepo.ngls.first.backgroundType, BackgroundType.gradient);
    expect(transport.multipartCalls.last.fields['background_type'], 'photo');
    expect(
      transport.multipartCalls.last.fields.containsKey('pattern_template'),
      isFalse,
    );

    // 2. Saving exclusive pattern succeeds & parses pattern_template cleanly
    transport.stub('POST /api/v1/ngls/1/design', () {
      return const ApiResponse(
        statusCode: 200,
        body: {
          'data': {
            'id': 1,
            'name': 'Fess Utama',
            'slug': 'fess-utama',
            'link': 'https://solvzie.fess/@fess-utama',
            'type_label': 'Menfess',
            'background_type': 'pattern',
            'gradient_key': 'candySunset',
            'pattern_template': 'pastelRainbow',
            'design_image_url': null,
            'bubble_position': 'atas',
            'active': true,
            'deleted': false,
            'message_count': 0,
            'new_message_count': 0,
          },
        },
      );
    });

    await nglRepo.updateNgl(
      const NglItem(
        id: '1',
        name: 'Fess Utama',
        slug: 'fess-utama',
        link: 'https://solvzie.fess/@fess-utama',
        backgroundType: BackgroundType.pattern,
        patternTemplate: PatternTemplate.pastelRainbow,
        bubblePosition: BubblePosition.atas,
      ),
    );

    final lastDesignJson = transport.jsonCalls.lastWhere(
      (call) => call.method == 'POST' && call.url.endsWith('/design'),
    );
    expect(lastDesignJson.body?['background_type'], 'pattern');
    expect(lastDesignJson.body?['pattern_template'], 'pastelRainbow');
    expect(nglRepo.ngls.first.backgroundType, BackgroundType.pattern);
    expect(nglRepo.ngls.first.patternTemplate, PatternTemplate.pastelRainbow);
    expect(nglRepo.ngls.first.bubblePosition, BubblePosition.atas);

    nglRepo.dispose();
    msgRepo.dispose();
  });

  testWidgets(
    'TemaScreen shows Indonesian error SnackBar and retains draft selection when save fails',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final transport = _MockDesignTransport();
      final client = ApiClient(
        tokenStorage: _MemTokenStorage('token-123'),
        transport: transport,
        baseUrl: 'http://localhost:8000',
      );
      final msgRepo = ApiMessageRepository(client: client);
      final nglRepo = ApiNglRepository(
        client: client,
        messageRepository: msgRepo,
      );
      transport.stub('GET /api/v1/ngls', () {
        return const ApiResponse(
          statusCode: 200,
          body: {
            'data': [
              {
                'id': 7,
                'name': 'Fess Widget',
                'slug': 'fess-widget',
                'link': 'https://solvzie.fess/@fess-widget',
                'type_label': 'Menfess',
                'background_type': 'gradient',
                'gradient_key': 'candySunset',
                'bubble_position': 'tengah',
                'active': true,
                'deleted': false,
                'message_count': 0,
                'new_message_count': 0,
              },
            ],
          },
        );
      });
      transport.stub('GET /api/v1/messages', () {
        return const ApiResponse(statusCode: 200, body: {'data': []});
      });
      await nglRepo.getNgls();

      transport.stub('POST /api/v1/ngls/7/design', () {
        return const ApiResponse(
          statusCode: 422,
          body: {'message': 'The selected background type is invalid.'},
        );
      });

      final membershipRepo = MockMembershipRepository(
        initialMembership: MembershipStatusModel(
          planCode: 'MONTH',
          planName: 'Month',
          isPremium: true,
          isExpired: false,
          expiresAt: DateTime.now().add(const Duration(days: 30)),
          remainingDays: 30,
        ),
      );

      final controller = NglCreateController(
        repository: nglRepo,
        imagePickerService: FakeImagePickerService(),
        membershipRepository: membershipRepo,
        username: 'jibril',
        mode: NglFormMode.editDesign,
        editingNgl: nglRepo.ngls.first,
      );

      await tester.pumpWidget(
        MaterialApp(home: TemaScreen(controller: controller)),
      );
      await tester.pump();

      final ginghamFinder = find.byKey(const ValueKey('pattern-tile-gingham'));
      await tester.ensureVisible(ginghamFinder);
      await tester.tap(ginghamFinder);
      await tester.pump();

      final saveFinder = find.text('Simpan perubahan');
      await tester.ensureVisible(saveFinder);
      await tester.tap(saveFinder);
      await tester.pumpAndSettle();

      expect(
        find.text('Tipe background yang dipilih tidak valid.'),
        findsOneWidget,
      );
      expect(controller.patternTemplate, PatternTemplate.gingham);
      expect(controller.isSaved, isFalse);

      controller.dispose();
      membershipRepo.dispose();
      nglRepo.dispose();
      msgRepo.dispose();
    },
  );

  testWidgets(
    'Active NGL -> Edit desain -> pilih Template Eksklusif -> Simpan perubahan completes without red screen',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final transport = _MockDesignTransport();
      final client = ApiClient(
        tokenStorage: _MemTokenStorage('token-123'),
        transport: transport,
        baseUrl: 'http://localhost:8000',
      );
      final msgRepo = ApiMessageRepository(client: client);
      final nglRepo = ApiNglRepository(
        client: client,
        messageRepository: msgRepo,
      );
      transport.stub('GET /api/v1/ngls', () {
        return const ApiResponse(
          statusCode: 200,
          body: {
            'data': [
              {
                'id': 9,
                'name': 'Fess Aktif',
                'slug': 'fess-aktif',
                'link': 'https://solvzie.fess/@fess-aktif',
                'type_label': 'Menfess',
                'background_type': 'gradient',
                'gradient_key': 'candySunset',
                'bubble_position': 'tengah',
                'active': true,
                'deleted': false,
                'message_count': 0,
                'new_message_count': 0,
              },
            ],
          },
        );
      });
      transport.stub('GET /api/v1/messages', () {
        return const ApiResponse(statusCode: 200, body: {'data': []});
      });
      transport.stub('POST /api/v1/ngls/9/design', () {
        return const ApiResponse(
          statusCode: 200,
          body: {
            'data': {
              'id': 9,
              'name': 'Fess Aktif',
              'slug': 'fess-aktif',
              'link': 'https://solvzie.fess/@fess-aktif',
              'type_label': 'Menfess',
              'background_type': 'pattern',
              'gradient_key': 'candySunset',
              'pattern_template': 'confetti',
              'design_image_url': null,
              'bubble_position': 'tengah',
              'active': true,
              'deleted': false,
              'message_count': 0,
              'new_message_count': 0,
            },
          },
        );
      });
      await nglRepo.getNgls();

      final membershipRepo = MockMembershipRepository(
        initialMembership: MembershipStatusModel(
          planCode: 'MONTH',
          planName: 'Month',
          isPremium: true,
          isExpired: false,
          expiresAt: DateTime.now().add(const Duration(days: 30)),
          remainingDays: 30,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LinksScreen(
              repository: nglRepo,
              messageRepository: msgRepo,
              membershipRepository: membershipRepo,
              username: 'jibril',
              onCreateNgl: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.bySemanticsLabel('Opsi Fess Aktif'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit desain'));
      await tester.pumpAndSettle();

      expect(find.byType(TemaScreen), findsOneWidget);

      final confettiTile = find.byKey(const ValueKey('pattern-tile-confetti'));
      await tester.ensureVisible(confettiTile);
      await tester.tap(confettiTile);
      await tester.pump();

      final saveButton = find.text('Simpan perubahan');
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(find.byType(LinksScreen), findsOneWidget);
      expect(find.text('Desain diperbarui'), findsOneWidget);
      expect(nglRepo.ngls.first.backgroundType, BackgroundType.pattern);
      expect(nglRepo.ngls.first.patternTemplate, PatternTemplate.confetti);

      membershipRepo.dispose();
      nglRepo.dispose();
      msgRepo.dispose();
    },
  );
}
