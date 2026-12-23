import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/premium/screens/premium_flow_screens.dart';
import 'package:mobile/features/premium/screens/premium_screen.dart';
import 'package:mobile/features/premium/state/premium_controller.dart';
import 'package:mobile/features/premium/widgets/premium_artwork.dart';

void main() {
  group('PremiumScreen', () {
    setUp(() {
      PremiumController.instance.resetForTest();
    });

    testWidgets('renders all Figma copy, artwork, and 5 benefits',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: PremiumScreen(controller: PremiumController.instance),
        ),
      );
      await tester.pump();

      expect(find.text('PREMIUM'), findsOneWidget);
      expect(find.text('PAKET'), findsOneWidget);
      expect(find.text('FITUR SERU'), findsOneWidget);
      expect(find.text('Buka fitur seru!'), findsOneWidget);
      expect(find.text('Lebih dari sekadar menfess.'), findsOneWidget);
      expect(find.text('Fitur Premium'), findsOneWidget);
      expect(find.text('Template Eksklusif'), findsOneWidget);
      expect(find.text('Truth or Dare'), findsOneWidget);
      expect(find.text('Kartu Momen'), findsOneWidget);
      expect(find.text('Tebak Kata'), findsOneWidget);
      expect(find.text('Request Lagu'), findsOneWidget);
      expect(find.text('Pilih paketmu'), findsOneWidget);
      expect(find.text('Mingguan'), findsOneWidget);
      expect(find.text('Bulanan'), findsOneWidget);
      expect(find.text('Tahunan'), findsOneWidget);
      expect(find.text('PALING HEMAT'), findsOneWidget);
      expect(find.text('Lanjutkan'), findsOneWidget);
      expect(find.byType(PremiumHeroArt), findsOneWidget);
    });

    testWidgets('allows switching selected plan', (tester) async {
      final ctrl = PremiumController.instance;
      expect(ctrl.selectedPlan, PremiumPlan.bulanan);

      await tester.pumpWidget(
        MaterialApp(
          home: PremiumScreen(controller: ctrl),
        ),
      );
      await tester.pump();

      await tester.ensureVisible(find.text('Mingguan'));
      await tester.tap(find.text('Mingguan'));
      await tester.pump();
      expect(ctrl.selectedPlan, PremiumPlan.mingguan);

      await tester.tap(find.text('Tahunan'));
      await tester.pump();
      expect(ctrl.selectedPlan, PremiumPlan.tahunan);
    });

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
            home: PremiumScreen(controller: PremiumController.instance),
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

  group('PremiumCheckoutScreen', () {
    setUp(() {
      PremiumController.instance.resetForTest();
    });

    testWidgets('renders Figma crown, dashed upload box, and payment switcher',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: PremiumCheckoutScreen(controller: PremiumController.instance),
        ),
      );
      await tester.pump();

      expect(find.text('ORDER\nPREMIUM'), findsOneWidget);
      expect(find.text('Paket Bulanan'), findsOneWidget);
      expect(find.text('PALING HEMAT'), findsOneWidget);
      expect(find.byType(PremiumCrown), findsOneWidget);
      expect(find.byType(DashedRRectBox), findsOneWidget);
      expect(find.byType(PremiumUploadIcon), findsOneWidget);
      expect(find.text('Nomor rekening belum tersedia.'), findsOneWidget);

      await tester.tap(find.text('QRIS'));
      await tester.pump();
      expect(find.text('Kode QR pembayaran belum tersedia.'), findsOneWidget);
    });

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
            home: PremiumCheckoutScreen(controller: PremiumController.instance),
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
}
