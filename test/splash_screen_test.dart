import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/splash/splash_screen.dart';
import 'package:mobile/features/splash/widgets/fish_progress_bar.dart';
import 'package:mobile/features/splash/widgets/laptop_widget.dart';
import 'package:mobile/features/splash/widgets/wordmark_widget.dart';

void main() {
  group('SplashScreen Tests', () {
    testWidgets('1. onFinished is called exactly once after 3.0 seconds',
        (WidgetTester tester) async {
      int finishCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: SplashScreen(
            onFinished: () => finishCount++,
          ),
        ),
      );

      // Initial state
      expect(finishCount, 0);

      // Advance to 2.5s: not finished yet
      await tester.pump(const Duration(milliseconds: 2500));
      expect(finishCount, 0);

      // Advance past 3.0s (total 3.1s): should finish exactly once
      await tester.pump(const Duration(milliseconds: 600));
      expect(finishCount, 1);

      // Advance further: should not call onFinished again
      await tester.pump(const Duration(seconds: 2));
      expect(finishCount, 1);
    });

    testWidgets('2. Tapping the screen before 3.0 seconds does NOT call onFinished',
        (WidgetTester tester) async {
      int finishCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: SplashScreen(
            onFinished: () => finishCount++,
          ),
        ),
      );

      // Tap on the splash screen multiple times
      await tester.tap(find.byType(SplashScreen));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byType(SplashScreen));
      await tester.pump(const Duration(milliseconds: 1500));

      // At 2.0s: still not finished
      expect(finishCount, 0);
    });

    testWidgets('3. Status changes from "Memuat..." to "Siap!" at 2.6 seconds',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SplashScreen(
            onFinished: () {},
          ),
        ),
      );

      // At 1.5s: status is "Memuat..."
      await tester.pump(const Duration(milliseconds: 1500));
      expect(find.text('Memuat...'), findsOneWidget);
      expect(find.text('Siap!'), findsNothing);

      // At 2.65s: status becomes "Siap!"
      await tester.pump(const Duration(milliseconds: 1150));
      expect(find.text('Siap!'), findsOneWidget);
      expect(find.text('Memuat...'), findsNothing);

      // Complete the splash timer to clean up
      await tester.pump(const Duration(milliseconds: 500));
    });

    testWidgets('4. With disableAnimations active, onFinished is called after 2 seconds',
        (WidgetTester tester) async {
      int finishCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: SplashScreen(
              onFinished: () => finishCount++,
            ),
          ),
        ),
      );

      // Initial state with disableAnimations
      expect(finishCount, 0);
      expect(find.text('Siap!'), findsOneWidget);

      // At 1.5s: not yet finished
      await tester.pump(const Duration(milliseconds: 1500));
      expect(finishCount, 0);

      // At 2.1s: finished
      await tester.pump(const Duration(milliseconds: 600));
      expect(finishCount, 1);
    });

    testWidgets('5. No timers remaining after dispose',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SplashScreen(
            onFinished: () {},
          ),
        ),
      );

      // Let it run for 1 second
      await tester.pump(const Duration(milliseconds: 1000));

      // Replace with another widget (disposing SplashScreen before timers finish)
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Text('Disposed')),
        ),
      );

      // Advance time to verify no pending timers crash
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('Disposed'), findsOneWidget);
    });

    testWidgets('6. Layout on mobile 390x844 viewport: no overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          home: SplashScreen(
            onFinished: () {},
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);

      // Complete splash
      await tester.pump(const Duration(seconds: 6));
    });

    testWidgets('7. Layout on mobile 360x640 viewport: no overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          home: SplashScreen(
            onFinished: () {},
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);

      // Complete splash
      await tester.pump(const Duration(seconds: 6));
    });

    testWidgets('8. Layout on tablet 800x1280 (portrait) viewport: no overflow, centered portrait',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1280);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          home: SplashScreen(
            onFinished: () {},
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);

      // Complete splash
      await tester.pump(const Duration(seconds: 6));
    });

    testWidgets('9. Layout on tablet 1024x768 (landscape) viewport: no overflow, centered portrait',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          home: SplashScreen(
            onFinished: () {},
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);

      // Complete splash
      await tester.pump(const Duration(seconds: 6));
    });

    testWidgets('10. Wordmark stays centered inside laptop screen bounds without overlapping keyboard',
        (WidgetTester tester) async {
      final viewports = <Size>[
        const Size(360, 640),
        const Size(390, 844),
        const Size(430, 932),
        const Size(800, 1280),
      ];

      for (final viewport in viewports) {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            home: SplashScreen(
              onFinished: () {},
            ),
          ),
        );

        // Advance past letter pop animations so full wordmark is visible.
        await tester.pump(const Duration(milliseconds: 3000));
        expect(tester.takeException(), isNull);

        final laptopFinder = find.byType(LaptopWidget);
        final wordmarkFinder = find.byType(WordmarkWidget);
        expect(laptopFinder, findsOneWidget);
        expect(wordmarkFinder, findsOneWidget);

        final laptopWidget = tester.widget<LaptopWidget>(laptopFinder);
        final laptopRect = tester.getRect(laptopFinder);
        final wordmarkRect = tester.getRect(wordmarkFinder);

        final double scale = laptopWidget.scale;
        final double screenHeight =
            (laptopWidget.isSmallHeight ? 155.0 : 210.0) * scale;
        final Rect innerScreenRect = Rect.fromLTRB(
          laptopRect.left + 12.0 * scale,
          laptopRect.top + 12.0 * scale,
          laptopRect.right - 12.0 * scale,
          laptopRect.top + screenHeight - 17.0 * scale,
        );

        expect(
          wordmarkRect.left,
          greaterThan(innerScreenRect.left),
          reason: 'Wordmark left should be inside bezel on $viewport',
        );
        expect(
          wordmarkRect.right,
          lessThan(innerScreenRect.right),
          reason: 'Wordmark right should be inside bezel on $viewport',
        );
        expect(
          wordmarkRect.top,
          greaterThan(innerScreenRect.top),
          reason: 'Wordmark top should be inside bezel on $viewport',
        );
        expect(
          wordmarkRect.bottom,
          lessThan(innerScreenRect.bottom),
          reason: 'Wordmark bottom must stay above bottom bezel/keyboard on $viewport',
        );
        expect(
          wordmarkRect.height,
          greaterThanOrEqualTo(innerScreenRect.height * 0.55),
          reason: 'Wordmark should occupy a dominant portion of laptop screen height on $viewport',
        );
        expect(
          wordmarkRect.width,
          greaterThanOrEqualTo(innerScreenRect.width * 0.85),
          reason: 'Wordmark should dominantly fill laptop screen width on $viewport',
        );

        // Finish splash timers cleanly before next iteration.
        await tester.pump(const Duration(seconds: 3));
      }

      tester.view.resetPhysicalSize();
    });

    testWidgets('11. FishProgressBar starts at 0.0 and fills smoothly to 1.0 within 3 seconds',
        (WidgetTester tester) async {
      int finishCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: SplashScreen(
            onFinished: () => finishCount++,
          ),
        ),
      );

      // At t = 0: progress bar starts empty (0.0) and shows "Memuat..."
      final initialBar =
          tester.widget<FishProgressBar>(find.byType(FishProgressBar));
      expect(initialBar.progress, 0.0);
      expect(find.text('Memuat...'), findsOneWidget);

      // At t = 1.3s (midpoint of 0..2.6s): progress is ~0.5
      await tester.pump(const Duration(milliseconds: 1300));
      final midBar =
          tester.widget<FishProgressBar>(find.byType(FishProgressBar));
      expect(midBar.progress, greaterThan(0.4));
      expect(midBar.progress, lessThan(0.6));
      expect(finishCount, 0);

      // At t = 2.65s: progress is 1.0 and status is "Siap!"
      await tester.pump(const Duration(milliseconds: 1350));
      final doneBar =
          tester.widget<FishProgressBar>(find.byType(FishProgressBar));
      expect(doneBar.progress, 1.0);
      expect(find.text('Siap!'), findsOneWidget);
      expect(finishCount, 0);

      // At t = 3.05s: onFinished called once
      await tester.pump(const Duration(milliseconds: 400));
      expect(finishCount, 1);
    });
  });
}
