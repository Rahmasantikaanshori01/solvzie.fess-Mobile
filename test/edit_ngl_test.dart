import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/inbox/repository/message_repository.dart';
import 'package:mobile/features/links/screens/links_screen.dart';
import 'package:mobile/features/ngl_create/models/ngl_draft.dart';
import 'package:mobile/features/ngl_create/repository/ngl_repository.dart';
import 'package:mobile/features/ngl_create/screens/buat_ngl_screen.dart';
import 'package:mobile/features/ngl_create/screens/tema_screen.dart';
import 'package:mobile/features/ngl_create/widgets/template_grid.dart';
import 'package:mobile/features/shell/main_shell.dart';

void main() {
  group('Edit desain & Edit link flows on LinksScreen', () {
    late MockNglRepository nglRepo;
    late MockMessageRepository msgRepo;

    setUp(() {
      nglRepo = MockNglRepository.instance;
      nglRepo.resetToDefaults();
      msgRepo = nglRepo.defaultMessageRepository;
    });

    testWidgets(
        'Edit desain: pre-populates, warns on back if changed, saves same NGL and shows toast',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final initialCount = nglRepo.ngls.length;
      final target = nglRepo.ngls.firstWhere((n) => n.id == 'mock-1');
      expect(target.gradientKey, GradientPreset.candySunset);
      expect(target.bubblePosition, BubblePosition.tengah);

      await tester.pumpWidget(
        MaterialApp(
          home: MainShell(
            username: 'solvera',
            repository: nglRepo,
            messageRepository: msgRepo,
            initialTab: 1,
          ),
        ),
      );
      await tester.pump();

      // Open three-dot menu on first NGL card
      await tester.tap(find.bySemanticsLabel('Opsi ${target.name}'));
      await tester.pumpAndSettle();

      expect(find.text('Edit desain'), findsOneWidget);
      await tester.tap(find.text('Edit desain'));
      await tester.pumpAndSettle();

      expect(find.byType(TemaScreen), findsOneWidget);
      expect(find.text('Simpan perubahan'), findsOneWidget);

      // Change gradient to Purple pop and position to Bawah
      await tester.ensureVisible(find.text('Purple pop'));
      await tester.tap(find.text('Purple pop'));
      await tester.pump();

      await tester.ensureVisible(find.text('Bawah'));
      await tester.tap(find.text('Bawah'));
      await tester.pump();

      // Back without saving -> shows "Buang perubahan?"
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Buang perubahan?'), findsOneWidget);

      // Cancel discard -> stay on TemaScreen
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.byType(TemaScreen), findsOneWidget);

      // Save changes
      await tester.ensureVisible(find.text('Simpan perubahan'));
      await tester.tap(find.text('Simpan perubahan'));
      await tester.pumpAndSettle();

      expect(find.byType(LinksScreen), findsOneWidget);
      expect(find.text('Desain diperbarui'), findsOneWidget);
      expect(nglRepo.ngls.length, initialCount);

      final updated = nglRepo.ngls.firstWhere((n) => n.id == 'mock-1');
      expect(updated.gradientKey, GradientPreset.purplePop);
      expect(updated.bubblePosition, BubblePosition.bawah);
    });

    testWidgets(
        'Edit link: unchanged slug saves without conflict; changed slug confirms & preserves messages',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final initialCount = nglRepo.ngls.length;
      final target = nglRepo.ngls.firstWhere((n) => n.id == 'mock-1');
      final initialMsgCount = msgRepo.messageCountForNgl('mock-1');
      expect(initialMsgCount, greaterThan(0));

      await tester.pumpWidget(
        MaterialApp(
          home: MainShell(
            username: 'solvera',
            repository: nglRepo,
            messageRepository: msgRepo,
            initialTab: 1,
          ),
        ),
      );
      await tester.pump();

      // 1) Edit link without changing slug (only rename) -> no conflict, no slug dialog
      await tester.tap(find.bySemanticsLabel('Opsi ${target.name}'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit link'));
      await tester.pumpAndSettle();

      expect(find.byType(BuatNglScreen), findsOneWidget);
      expect(find.text('EDIT LINK'), findsOneWidget);
      expect(find.byType(TemplateGrid), findsNothing);
      expect(find.text('Satu NGL untuk semua: menfess + songfess.'), findsNothing);
      expect(find.text('✓ Link tersedia'), findsOneWidget);
      expect(find.text('Simpan'), findsOneWidget);

      final nameField = find.byType(TextField).at(0);
      await tester.enterText(nameField, 'fess kelas 12 ipa');
      await tester.pump(const Duration(milliseconds: 450));

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.byType(LinksScreen), findsOneWidget);
      expect(find.text('Link diperbarui'), findsOneWidget);
      expect(find.text('fess kelas 12 ipa'), findsOneWidget);
      expect(nglRepo.ngls.length, initialCount);

      // 2) Edit link with changed slug -> shows confirmation dialog, preserves messages
      await tester.tap(find.bySemanticsLabel('Opsi fess kelas 12 ipa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit link'));
      await tester.pumpAndSettle();

      final slugField = find.byType(TextField).at(1);
      await tester.enterText(slugField, 'fess-12-ipa-baru');
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('✓ Link tersedia'), findsOneWidget);

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Link lama tidak akan bisa dipakai lagi. Yang sudah membagikan link lama harus diberi link baru.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Ubah link'));
      await tester.pumpAndSettle();

      expect(find.byType(LinksScreen), findsOneWidget);
      expect(find.text('Link diperbarui'), findsOneWidget);
      expect(find.text('solvzie.fess/@fess-12-ipa-baru'), findsOneWidget);
      expect(nglRepo.ngls.length, initialCount);
      expect(msgRepo.messageCountForNgl('mock-1'), initialMsgCount);
    });
  });
}
