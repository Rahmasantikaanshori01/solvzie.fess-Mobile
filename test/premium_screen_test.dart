import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/features/premium/models/membership_models.dart';
import 'package:mobile/features/premium/repository/api_membership_repository.dart';
import 'package:mobile/features/premium/repository/membership_repository.dart';
import 'package:mobile/features/premium/screens/premium_flow_screens.dart';
import 'package:mobile/features/premium/screens/premium_screen.dart';
import 'package:mobile/features/premium/widgets/premium_artwork.dart';

class _FakeMembershipTransport implements ApiTransport {
  final List<({String method, String url})> jsonCalls = [];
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

  void stub(String key, ApiResponse Function() handler) {
    _handlers[key] = handler;
  }

  @override
  Future<ApiResponse> sendJson({
    required String method,
    required String url,
    required Map<String, String> headers,
    Map<String, dynamic>? body,
  }) async {
    jsonCalls.add((method: method, url: url));
    final key = '$method ${Uri.parse(url).path}';
    final handler = _handlers[key];
    if (handler != null) return handler();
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
      fields: fields,
      files: files,
    ));
    final key = '$method ${Uri.parse(url).path}';
    final handler = _handlers[key];
    if (handler != null) return handler();
    return const ApiResponse(statusCode: 404, body: {'message': 'Not mocked'});
  }

  @override
  Future<Uint8List?> downloadBytes(String url) async => null;
}

class _MemoryTokenStorage implements TokenStorage {
  String? token;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> writeToken(String t) async => token = t;

  @override
  Future<void> deleteToken() async => token = null;
}

void main() {
  group('PremiumScreen', () {
    late MockMembershipRepository repo;

    setUp(() {
      repo = MockMembershipRepository()..resetForTest();
    });

    testWidgets(
      'renders exactly 3 pricing cards (FREE, WEEK, MONTH) with real prices',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(home: PremiumScreen(membershipRepository: repo)),
        );
        await tester.pump();

        expect(find.text('PREMIUM'), findsOneWidget);
        expect(find.text('PAKET'), findsOneWidget);
        expect(find.text('FREE'), findsOneWidget);
        expect(find.text('Rp 0'), findsOneWidget);
        expect(find.text('Sedang Digunakan'), findsOneWidget);

        expect(find.text('WEEK'), findsOneWidget);
        expect(find.text('Rp 10.000'), findsOneWidget);
        expect(find.text('7 hari'), findsOneWidget);

        expect(find.text('MONTH'), findsOneWidget);
        expect(find.text('Rp 35.000'), findsOneWidget);
        expect(find.text('30 hari'), findsOneWidget);
        expect(find.text('PALING HEMAT'), findsOneWidget);

        expect(find.text('Lanjutkan'), findsOneWidget);
        expect(find.byType(PremiumHeroArt), findsOneWidget);
      },
    );

    testWidgets(
      'FREE card is non-clickable while WEEK/MONTH navigate to order',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(home: PremiumScreen(membershipRepository: repo)),
        );
        await tester.pump();

        await tester.ensureVisible(find.text('FREE'));
        await tester.tap(find.text('FREE'));
        await tester.pump();
        expect(find.byType(PremiumCheckoutScreen), findsNothing);

        // Select WEEK and tap Lanjutkan -> opens PremiumCheckoutScreen for WEEK
        await tester.tap(find.text('WEEK'));
        await tester.pump();
        await tester.tap(find.text('Lanjutkan'));
        await tester.pumpAndSettle();

        expect(find.byType(PremiumCheckoutScreen), findsOneWidget);
        expect(find.text('Paket WEEK (7 hari)'), findsOneWidget);
        expect(find.text('Rp 10.000'), findsOneWidget);
      },
    );

    testWidgets('no overflow on 360x640, 390x844, 430x932', (tester) async {
      for (final size in const [
        Size(360, 640),
        Size(390, 844),
        Size(430, 932),
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(home: PremiumScreen(membershipRepository: repo)),
        );
        await tester.pump();

        expect(
          tester.takeException(),
          isNull,
          reason: 'Overflow on viewport $size',
        );
      }

      addTearDown(tester.view.reset);
    });
  });

  group('PremiumCheckoutScreen', () {
    late MockMembershipRepository repo;

    setUp(() {
      repo = MockMembershipRepository()..resetForTest();
    });

    testWidgets(
      'renders Figma crown, dashed upload box, and payment switcher',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: PremiumCheckoutScreen(
              repository: repo,
              plan: kDefaultMembershipPlans[2],
            ),
          ),
        );
        await tester.pump();

        expect(find.text('ORDER\nPREMIUM'), findsOneWidget);
        expect(find.text('Paket MONTH (30 hari)'), findsOneWidget);
        expect(find.text('Rp 35.000'), findsOneWidget);
        expect(find.text('PALING HEMAT'), findsOneWidget);
        expect(find.text('PNG atau JPG, maks. 5 MB'), findsOneWidget);
        expect(find.byType(PremiumCrown), findsOneWidget);
        expect(find.byType(DashedRRectBox), findsOneWidget);
        expect(find.byType(PremiumUploadIcon), findsOneWidget);
        expect(find.text('Nomor rekening belum tersedia.'), findsOneWidget);

        await tester.tap(find.text('QRIS'));
        await tester.pump();
        expect(find.text('Kode QR pembayaran belum tersedia.'), findsOneWidget);

        // Submitting without payment proof shows validation error
        await tester.ensureVisible(find.text('Kirim Pesanan'));
        await tester.tap(find.text('Kirim Pesanan'));
        await tester.pump();
        expect(
          find.text('Pilih gambar bukti pembayaran terlebih dahulu.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('no overflow on 360x640, 390x844, 430x932', (tester) async {
      for (final size in const [
        Size(360, 640),
        Size(390, 844),
        Size(430, 932),
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            home: PremiumCheckoutScreen(
              repository: repo,
              plan: kDefaultMembershipPlans[2],
            ),
          ),
        );
        await tester.pump();

        expect(
          tester.takeException(),
          isNull,
          reason: 'Overflow on viewport $size',
        );
      }

      addTearDown(tester.view.reset);
    });
  });

  group('PremiumStatusScreen (no admin simulation)', () {
    testWidgets(
      'pending order shows Menunggu Persetujuan with zero simulation',
      (tester) async {
        final repo = MockMembershipRepository(
          initialOrders: [
            PremiumOrderModel(
              id: '10',
              orderCode: 'ORD-010',
              planCode: 'WEEK',
              amount: 10000,
              durationDays: 7,
              paymentMethod: OrderPaymentMethod.bank,
              hasPaymentProof: true,
              status: PremiumOrderState.pending,
              createdAt: DateTime(2026, 12, 28),
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: PremiumStatusScreen(repository: repo, orderId: '10'),
          ),
        );
        await tester.pump();

        expect(find.text('Menunggu Persetujuan'), findsOneWidget);
        expect(find.text('Rp 10.000'), findsOneWidget);
        expect(find.text('Simulasikan Persetujuan Admin'), findsNothing);
        expect(find.text('Khusus simulasi'), findsNothing);

        // Open detail dialog and confirm no simulation button exists there either
        await tester.ensureVisible(find.text('Lihat Detail'));
        await tester.tap(find.text('Lihat Detail'));
        await tester.pumpAndSettle();
        expect(find.text('ORD-010'), findsOneWidget);
        expect(find.text('Simulasikan Persetujuan Admin'), findsNothing);
      },
    );

    testWidgets('approved order shows Lihat Premium Aktif', (tester) async {
      final repo = MockMembershipRepository(
        initialMembership: MembershipStatusModel(
          planCode: 'MONTH',
          planName: 'Month',
          isPremium: true,
          startedAt: DateTime(2026, 12, 28),
          expiresAt: DateTime(2027, 1, 27),
          remainingDays: 30,
        ),
        initialOrders: [
          PremiumOrderModel(
            id: '11',
            orderCode: 'ORD-011',
            planCode: 'MONTH',
            amount: 35000,
            durationDays: 30,
            paymentMethod: OrderPaymentMethod.qris,
            hasPaymentProof: true,
            status: PremiumOrderState.approved,
            createdAt: DateTime(2026, 12, 28),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: PremiumStatusScreen(repository: repo, orderId: '11'),
        ),
      );
      await tester.pump();

      expect(find.text('Pesanan Disetujui'), findsOneWidget);
      expect(find.text('Lihat Premium Aktif'), findsOneWidget);
    });

    testWidgets('rejected order displays rejection reason and no re-upload', (
      tester,
    ) async {
      final repo = MockMembershipRepository(
        initialOrders: [
          PremiumOrderModel(
            id: '12',
            orderCode: 'ORD-012',
            planCode: 'WEEK',
            amount: 10000,
            durationDays: 7,
            paymentMethod: OrderPaymentMethod.bank,
            hasPaymentProof: true,
            status: PremiumOrderState.rejected,
            rejectionReason: 'Nominal transfer tidak sesuai.',
            createdAt: DateTime(2026, 12, 28),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: PremiumStatusScreen(repository: repo, orderId: '12'),
        ),
      );
      await tester.pump();

      expect(find.text('Pesanan Ditolak'), findsOneWidget);
      expect(
        find.text('Alasan penolakan: Nominal transfer tidak sesuai.'),
        findsOneWidget,
      );
      expect(find.text('Buat Pesanan Baru'), findsOneWidget);
      expect(find.text('Upload Bukti Pembayaran'), findsNothing);
    });
  });

  group('ApiMembershipRepository', () {
    test('fetches plans, creates multipart order, and isolates on clearSessionCache', () async {
      final transport = _FakeMembershipTransport();
      final tokens = _MemoryTokenStorage()..token = 'user-a-token';
      final client = ApiClient(
        baseUrl: 'http://localhost:8000',
        transport: transport,
        tokenStorage: tokens,
      );
      final repo = ApiMembershipRepository(client: client);

      transport.stub('GET /api/v1/membership/plans', () {
        return const ApiResponse(
          statusCode: 200,
          body: {
            'data': [
              {
                'code': 'FREE',
                'name': 'Free',
                'price': 0,
                'duration_days': null,
                'purchasable': false,
              },
              {
                'code': 'WEEK',
                'name': 'Week',
                'price': 10000,
                'duration_days': 7,
                'purchasable': true,
              },
              {
                'code': 'MONTH',
                'name': 'Month',
                'price': 35000,
                'duration_days': 30,
                'purchasable': true,
              },
            ],
          },
        );
      });

      transport.stub('GET /api/v1/membership', () {
        return const ApiResponse(
          statusCode: 200,
          body: {
            'data': {
              'plan_code': 'MONTH',
              'plan_name': 'Month',
              'is_premium': true,
              'is_expired': false,
              'remaining_days': 30,
            },
          },
        );
      });

      transport.stub('POST /api/v1/premium-orders', () {
        return const ApiResponse(
          statusCode: 201,
          body: {
            'data': {
              'id': 99,
              'order_code': 'ORD-099',
              'plan_code': 'WEEK',
              'amount': 10000,
              'duration_days': 7,
              'payment_method': 'qris',
              'has_payment_proof': true,
              'status': 'pending',
            },
          },
        );
      });

      final plans = await repo.fetchPlans();
      expect(plans.length, 3);
      expect(plans[0].isPurchasable, isFalse);
      expect(plans[1].formattedPrice, 'Rp 10.000');
      expect(plans[2].formattedPrice, 'Rp 35.000');

      await repo.refreshMembership();
      expect(repo.isPremium, isTrue);

      final created = await repo.createOrder(
        planCode: 'WEEK',
        paymentMethod: OrderPaymentMethod.qris,
        proofBytes: Uint8List.fromList([1, 2, 3, 4]),
        proofFileName: 'bukti.png',
      );
      expect(created.status, PremiumOrderState.pending);
      expect(transport.multipartCalls.single.fields['plan_code'], 'WEEK');
      expect(transport.multipartCalls.single.fields['payment_method'], 'qris');

      // Clearing cache resets membership to FREE and clears orders
      repo.clearSessionCache();
      expect(repo.isPremium, isFalse);
      expect(repo.membership.planCode, 'FREE');
      expect(repo.orders, isEmpty);
    });
  });
}
