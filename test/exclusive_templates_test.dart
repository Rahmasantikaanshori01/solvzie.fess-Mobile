import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/inbox/widgets/story_export_canvas.dart';
import 'package:mobile/features/inbox/widgets/story_message_bubble.dart';
import 'package:mobile/features/ngl_create/models/ngl_draft.dart';
import 'package:mobile/features/ngl_create/models/pattern_templates.dart';
import 'package:mobile/features/ngl_create/repository/ngl_repository.dart';
import 'package:mobile/features/ngl_create/screens/tema_screen.dart';
import 'package:mobile/features/ngl_create/services/image_picker_service.dart';
import 'package:mobile/features/ngl_create/state/ngl_create_controller.dart';
import 'package:mobile/features/ngl_create/widgets/exclusive_templates_card.dart';
import 'package:mobile/features/ngl_create/widgets/pattern_background.dart';
import 'package:mobile/features/ngl_create/widgets/phone_preview.dart';
import 'package:mobile/features/premium/models/membership_models.dart';
import 'package:mobile/features/premium/repository/membership_repository.dart';

void main() {
  late MockNglRepository nglRepo;
  late FakeImagePickerService fakePicker;

  setUp(() {
    nglRepo = MockNglRepository.empty();
    fakePicker = FakeImagePickerService();
  });

  MembershipStatusModel activePremium() => MembershipStatusModel(
        planCode: 'MONTH',
        planName: 'Month',
        isPremium: true,
        isExpired: false,
        expiresAt: DateTime.now().add(const Duration(days: 30)),
        remainingDays: 30,
      );

  group('Exclusive Pattern Templates', () {
    test('Metadata defines exactly 9 templates: 3 free and 6 premium', () {
      expect(kPatternTemplates.length, 9);
      expect(kPatternTemplates.where((m) => !m.isPremium).length, 3);
      expect(kPatternTemplates.where((m) => m.isPremium).length, 6);
      expect(
        kPatternTemplates.take(3).map((m) => m.name).toList(),
        ['Polkadot', 'Garis-garis', 'Awan'],
      );
      expect(
        patternTemplateFromApi('pastelRainbow'),
        PatternTemplate.pastelRainbow,
      );
      expect(patternTemplateFromApi('unknown'), isNull);
    });

    testWidgets(
      'Non-premium user can select free patterns and sees locked dialog for premium patterns',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final membershipRepo = MockMembershipRepository(
          initialMembership: const MembershipStatusModel.free(),
        );
        final controller = NglCreateController(
          repository: nglRepo,
          imagePickerService: fakePicker,
          membershipRepository: membershipRepo,
          username: 'solvera',
        );

        await tester.pumpWidget(
          MaterialApp(home: TemaScreen(controller: controller)),
        );
        await tester.pump();

        expect(find.byType(ExclusiveTemplatesCard), findsOneWidget);
        expect(find.text('Template Eksklusif'), findsOneWidget);
        expect(find.text('PREMIUM'), findsOneWidget);
        expect(
          find.text('Buka semua template dengan Premium.'),
          findsOneWidget,
        );

        // Select free template: Polkadot
        final polkadotFinder =
            find.byKey(const ValueKey('pattern-tile-polkadot'));
        await tester.ensureVisible(polkadotFinder);
        await tester.tap(polkadotFinder);
        await tester.pump();

        expect(controller.draftBackgroundType, BackgroundType.pattern);
        expect(controller.patternTemplate, PatternTemplate.polkadot);

        // PhonePreview now renders PatternBackground with polkadot
        final previewPattern = tester.widget<PatternBackground>(
          find.descendant(
            of: find.byType(PhonePreview),
            matching: find.byType(PatternBackground),
          ),
        );
        expect(previewPattern.template, PatternTemplate.polkadot);

        // Tapping a locked premium template opens dialog without changing selection
        final starsFinder = find.byKey(const ValueKey('pattern-tile-stars'));
        await tester.ensureVisible(starsFinder);
        await tester.tap(starsFinder);
        await tester.pumpAndSettle();

        expect(find.text('Fitur premium'), findsOneWidget);
        expect(controller.patternTemplate, PatternTemplate.polkadot);

        // Dismiss dialog
        await tester.tap(find.text('Nanti saja'));
        await tester.pumpAndSettle();

        // Tapping "Gradasi acak" switches back cleanly
        await tester.ensureVisible(find.text('Gradasi acak'));
        await tester.tap(find.text('Gradasi acak'));
        await tester.pump();

        expect(controller.draftBackgroundType, BackgroundType.gradient);
        expect(controller.patternTemplate, isNull);
        controller.dispose();
        membershipRepo.dispose();
      },
    );

    testWidgets(
      'Premium user can select all 9 templates and sees green check instead of PREMIUM badge',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final membershipRepo = MockMembershipRepository(
          initialMembership: activePremium(),
        );
        final controller = NglCreateController(
          repository: nglRepo,
          imagePickerService: fakePicker,
          membershipRepository: membershipRepo,
          username: 'solvera',
        );

        await tester.pumpWidget(
          MaterialApp(home: TemaScreen(controller: controller)),
        );
        await tester.pump();

        expect(find.text('PREMIUM'), findsNothing);
        expect(
          find.text('Buka semua template dengan Premium.'),
          findsNothing,
        );

        // Verify all 9 templates can be selected without locked dialog
        for (final meta in kPatternTemplates) {
          final tile = find.byKey(ValueKey('pattern-tile-${meta.apiKey}'));
          await tester.ensureVisible(tile);
          await tester.tap(tile);
          await tester.pump();
          expect(controller.draftBackgroundType, BackgroundType.pattern);
          expect(controller.patternTemplate, meta.template);
          expect(find.text('Fitur premium'), findsNothing);
        }

        controller.dispose();
        membershipRepo.dispose();
      },
    );

    testWidgets(
      'Expired user editing NGL with saved premium pattern keeps it active and cannot pick a new locked pattern',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        const existing = NglItem(
          id: 'ngl-pattern-1',
          name: 'fess bintang',
          slug: 'fess-bintang',
          link: 'https://solvzie.fess/@fess-bintang',
          backgroundType: BackgroundType.pattern,
          patternTemplate: PatternTemplate.stars,
          bubblePosition: BubblePosition.tengah,
        );
        await nglRepo.addNgl(existing);

        final membershipRepo = MockMembershipRepository(
          initialMembership: const MembershipStatusModel.free(),
        );
        final controller = NglCreateController(
          repository: nglRepo,
          imagePickerService: fakePicker,
          membershipRepository: membershipRepo,
          username: 'solvera',
          mode: NglFormMode.editDesign,
          editingNgl: existing,
        );

        expect(controller.draftBackgroundType, BackgroundType.pattern);
        expect(controller.patternTemplate, PatternTemplate.stars);

        await tester.pumpWidget(
          MaterialApp(home: TemaScreen(controller: controller)),
        );
        await tester.pump();

        // PhonePreview keeps stars pattern
        final previewPattern = tester.widget<PatternBackground>(
          find.descendant(
            of: find.byType(PhonePreview),
            matching: find.byType(PatternBackground),
          ),
        );
        expect(previewPattern.template, PatternTemplate.stars);

        // Cannot switch to a different locked pattern (e.g. waves)
        final wavesTile = find.byKey(const ValueKey('pattern-tile-waves'));
        await tester.ensureVisible(wavesTile);
        await tester.tap(wavesTile);
        await tester.pumpAndSettle();

        expect(find.text('Fitur premium'), findsOneWidget);
        expect(controller.patternTemplate, PatternTemplate.stars);
        controller.dispose();
        membershipRepo.dispose();
      },
    );

    testWidgets(
      'StoryExportCanvas renders PatternBackground cleanly for all 9 templates',
      (tester) async {
        for (final meta in kPatternTemplates) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: StoryExportCanvas(
                    backgroundType: BackgroundType.pattern,
                    gradientKey: GradientPreset.candySunset,
                    patternTemplate: meta.template,
                    bubblePosition: BubblePosition.tengah,
                    child: const StoryMessageBubble(
                      username: 'solvera',
                      messageText: 'Halo!',
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull, reason: 'Template ${meta.name}');
          expect(find.byType(PatternBackground), findsOneWidget);
        }
      },
    );
  });
}
