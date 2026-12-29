import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile/features/moment/models/moment_models.dart';
import 'package:mobile/features/moment/moment_create_screen.dart';
import 'package:mobile/features/moment/screens/text_area_editor_screen.dart';
import 'package:mobile/features/moment/widgets/moment_card_canvas.dart';
import 'package:mobile/features/ngl_create/services/image_picker_service.dart';

class _FakeImagePickerService implements ImagePickerService {
  final PickedTemplateImage? nextImage;
  _FakeImagePickerService({this.nextImage});

  @override
  Future<PickedTemplateImage?> pickTemplateImage() async => nextImage;

  @override
  Future<PickedTemplateImage?> pickMomentTemplateImage({
    BuildContext? context,
  }) async => nextImage;

  @override
  Future<PickedTemplateImage?> pickProfileImage({
    required ImageSource source,
    BuildContext? context,
  }) async => null;
}

void main() {
  group('FitText & TextAreaEditor math', () {
    test(
      'MomentWishTextLayout scales short wishes larger than 200-char wishes',
      () {
        const box = Size(204, 222);
        final shortLayout = MomentWishTextLayout.compute(
          wishText: 'Bahagia selalu!',
          senderText: 'Dari: Dinda',
          boxSize: box,
          textAlign: TextAlign.center,
          scale: 1.0,
        );
        final longWish = 'a' * 195;
        final longLayout = MomentWishTextLayout.compute(
          wishText: longWish,
          senderText: 'Dari: Dinda',
          boxSize: box,
          textAlign: TextAlign.center,
          scale: 1.0,
        );

        expect(shortLayout.wishFontSize, greaterThan(longLayout.wishFontSize));
        expect(longLayout.wishFontSize, greaterThanOrEqualTo(11.0));
        expect(
          shortLayout.senderFontSize,
          closeTo(shortLayout.wishFontSize * 0.6, 1.0),
        );
      },
    );

    test('adjustRelativeBox clamps movement and corner resizing inside safe bounds', () {
      final movedFarTopLeft = TextAreaEditorScreen.adjustRelativeBox(
        MomentTextSettings.defaultBox,
        dxFrac: -2.0,
        dyFrac: -2.0,
        handle: 'move',
      );
      expect(movedFarTopLeft.left, closeTo(MomentTextSettings.minLeft, 1e-6));
      expect(movedFarTopLeft.top, closeTo(MomentTextSettings.minTop, 1e-6));

      final shrunkTiny = TextAreaEditorScreen.adjustRelativeBox(
        MomentTextSettings.defaultBox,
        dxFrac: 2.0,
        dyFrac: 2.0,
        handle: 'nw',
      );
      expect(
        shrunkTiny.width,
        greaterThanOrEqualTo(MomentTextSettings.minWidth - 1e-6),
      );
      expect(
        shrunkTiny.height,
        greaterThanOrEqualTo(MomentTextSettings.minHeight - 1e-6),
      );
    });
  });

  group('MomentCreateScreen', () {
    testWidgets('choose step renders all 5 occasions and navigates to form', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: MomentCreateScreen()));
      await tester.pump();

      expect(find.text('PILIH MOMEN'), findsOneWidget);
      expect(find.text('Momen apa yang mau kamu rayakan?'), findsOneWidget);
      expect(find.text('Ulang tahun'), findsOneWidget);
      expect(find.text('Kelulusan'), findsOneWidget);
      expect(find.text('Semangat ujian'), findsOneWidget);
      expect(find.text('Anniversary'), findsOneWidget);
      expect(find.text('Lebaran'), findsOneWidget);

      await tester.tap(find.text('Kelulusan'));
      await tester.pump();
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      expect(find.text('BUAT'), findsOneWidget);
      expect(find.text('KELULUSAN'), findsOneWidget);
      expect(find.text('Untuk siapa?'), findsOneWidget);
      expect(find.text('Judul kartu'), findsOneWidget);
      expect(find.text('Link kartu'), findsOneWidget);
      expect(find.text('Template saya'), findsOneWidget);
      expect(find.text('0/5'), findsOneWidget);
      expect(find.text('Bawaan Kelulusan'), findsOneWidget);
      expect(find.text('Gradasi acak'), findsOneWidget);
      expect(find.text('Tambah gambar'), findsOneWidget);
      expect(find.text('Hapus gambar'), findsNothing);
    });

    testWidgets(
      'form validates slug, navigates to preview with plain FitText card',
      (tester) async {
        await tester.pumpWidget(const MaterialApp(home: MomentCreateScreen()));
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        expect(
          find.text('Gunakan minimal 3 huruf atau angka.'),
          findsOneWidget,
        );

        await tester.enterText(find.byType(TextField).first, 'Raka');
        await tester.pump();
        expect(find.text('✓ Link tersedia'), findsOneWidget);

        await tester.ensureVisible(find.text('Gradasi acak'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Gradasi acak'));
        await tester.pump();

        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        expect(find.text('PRATINJAU'), findsOneWidget);
        expect(find.byType(MomentCardPreviewCanvas), findsOneWidget);
        expect(find.text('Selamat ulang tahun, Raka!'), findsOneWidget);
        expect(find.text('Dari: Anonim'), findsOneWidget);
        expect(find.text('solvzie.fess'), findsOneWidget);
        expect(find.text('Simpan Kartu'), findsOneWidget);
      },
    );

    testWidgets(
      'upload photo opens TextAreaEditor, saves textSettings, and delete removes it',
      (tester) async {
        final pngBytes = Uint8List.fromList([
          0x89,
          0x50,
          0x4E,
          0x47,
          0x0D,
          0x0A,
          0x1A,
          0x0A,
          0x00,
          0x00,
          0x00,
          0x0D,
          0x49,
          0x48,
          0x44,
          0x52,
          0x00,
          0x00,
          0x00,
          0x01,
          0x00,
          0x00,
          0x00,
          0x01,
          0x08,
          0x06,
          0x00,
          0x00,
          0x00,
          0x1F,
          0x15,
          0xC4,
          0x89,
          0x00,
          0x00,
          0x00,
          0x0A,
          0x49,
          0x44,
          0x41,
          0x54,
          0x78,
          0x9C,
          0x63,
          0x00,
          0x01,
          0x00,
          0x00,
          0x05,
          0x00,
          0x01,
          0x0D,
          0x0A,
          0x2D,
          0xB4,
          0x00,
          0x00,
          0x00,
          0x00,
          0x49,
          0x45,
          0x4E,
          0x44,
          0xAE,
          0x42,
          0x60,
          0x82,
        ]);
        final fakePicker = _FakeImagePickerService(
          nextImage: PickedTemplateImage(
            id: 't1',
            bytes: pngBytes,
            name: 'test.png',
          ),
        );

        await tester.pumpWidget(
          MaterialApp(home: MomentCreateScreen(imagePickerService: fakePicker)),
        );
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Tambah gambar'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tambah gambar'));
        await tester.pumpAndSettle();

        // TextAreaEditor screen opens for the picked image
        expect(find.byType(TextAreaEditorScreen), findsOneWidget);
        expect(find.text('ATUR'), findsOneWidget);
        expect(find.text('AREA TEKS'), findsOneWidget);
        expect(find.text('Area teks'), findsOneWidget);

        await tester.ensureVisible(find.text('Terang'));
        await tester.tap(find.text('Terang'));
        await tester.ensureVisible(find.text('Kiri'));
        await tester.tap(find.text('Kiri'));
        await tester.tap(find.text('Simpan template'));
        await tester.pumpAndSettle();

        expect(find.text('1/5'), findsOneWidget);
        expect(find.text('Atur area teks'), findsOneWidget);

        await tester.ensureVisible(find.text('Hapus gambar'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hapus gambar'));
        await tester.pumpAndSettle();
        expect(find.text('Hapus foto ini dari template?'), findsOneWidget);

        await tester.tap(find.text('Hapus'));
        await tester.pumpAndSettle();
        expect(find.text('0/5'), findsOneWidget);
      },
    );

    testWidgets('no overflow on 360x640, 390x844, 430x932 across all steps', (
      tester,
    ) async {
      for (final size in const [
        Size(360, 640),
        Size(390, 844),
        Size(430, 932),
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(home: MomentCreateScreen(key: ValueKey(size))),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'choose step $size');

        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'form step $size');

        await tester.enterText(find.byType(TextField).first, 'Raka');
        await tester.pump();
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'preview step $size');
      }

      addTearDown(tester.view.reset);
    });
  });
}
