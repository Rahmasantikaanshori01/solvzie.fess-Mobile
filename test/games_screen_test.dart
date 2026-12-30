import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/services/sound_service.dart';
import 'package:mobile/features/games/play_screen.dart';
import 'package:mobile/features/games/services/word_guess_services.dart';
import 'package:mobile/features/games/truth_or_dare_screen.dart';
import 'package:mobile/features/games/word_guess_screen.dart';
import 'package:mobile/features/premium/repository/membership_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSensorSource implements WordGuessSensorSource {
  final StreamController<List<double>> _controller =
      StreamController<List<double>>.broadcast();

  @override
  Stream<List<double>> get gravityStream => _controller.stream;

  void emitTilt(double gz) {
    _controller.add(<double>[0.0, 9.8, gz]);
  }

  Future<void> close() => _controller.close();
}

class _SpyAudioController implements WordGuessAudioController {
  bool _muted = false;
  WordGuessMusicPhase _phase = WordGuessMusicPhase.idle;
  final List<WordGuessMusicPhase> phasesVisited = [];
  final List<WordGuessSfx> sfxPlayed = [];
  int stopAllCalls = 0;

  @override
  bool get isMuted => _muted;

  @override
  WordGuessMusicPhase get currentPhase => _phase;

  @override
  void setMuted(bool muted) {
    _muted = muted;
  }

  @override
  Future<void> syncPhaseForSeconds(int remainingSeconds) async {
    final WordGuessMusicPhase next;
    if (remainingSeconds <= 0) {
      next = WordGuessMusicPhase.idle;
    } else if (remainingSeconds <= 5) {
      next = WordGuessMusicPhase.climax;
    } else if (remainingSeconds <= 10) {
      next = WordGuessMusicPhase.tense;
    } else {
      next = WordGuessMusicPhase.main;
    }
    if (next == _phase) return;
    _phase = next;
    phasesVisited.add(next);
  }

  @override
  Future<void> playSfx(WordGuessSfx sfx) async {
    if (_muted) return;
    sfxPlayed.add(sfx);
  }

  @override
  Future<void> stopAll() async {
    _phase = WordGuessMusicPhase.idle;
    stopAllCalls++;
  }

  @override
  Future<void> dispose() async {
    await stopAll();
  }
}

void main() {
  group('Main Yuk & Games screens', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await SoundService.instance.setMuted(false);
    });

    testWidgets('PlayScreen renders both games and respects sizes', (
      tester,
    ) async {
      final repo = MockMembershipRepository();
      for (final size in const [
        Size(360, 640),
        Size(390, 844),
        Size(430, 932),
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            home: PlayScreen(key: ValueKey(size), membershipRepository: repo),
          ),
        );
        await tester.pump();
        expect(find.text('Truth or Dare'), findsOneWidget);
        expect(find.text('Tebak Kata'), findsOneWidget);
        expect(find.text('GAME'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'PlayScreen $size');
      }
      addTearDown(tester.view.reset);
    });

    testWidgets(
      'TruthOrDareScreen manages players, validates min 2, and navigates to decks',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(const MaterialApp(home: TruthOrDareScreen()));
        await tester.pump();

        expect(find.text('TRUTH OR DARE'), findsOneWidget);
        expect(find.text('rahma'), findsOneWidget);
        expect(find.text('jihan'), findsOneWidget);
        expect(find.text('TAMBAH PEMAIN'), findsOneWidget);

        // Add a player
        await tester.tap(find.text('TAMBAH PEMAIN'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'rahma');
        await tester.pump();
        expect(find.text('Nama ini sudah dipakai.'), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'dinda');
        await tester.pump();
        await tester.tap(find.text('Tambah'));
        await tester.pumpAndSettle();
        expect(find.text('dinda'), findsOneWidget);

        // Navigate to deck selection
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        expect(find.text('PILIH TEMA'), findsOneWidget);
        expect(find.text('Romantis'), findsOneWidget);
        expect(find.text('Lucu'), findsOneWidget);
        expect(find.text('Humor'), findsOneWidget);
        expect(find.text('Klasik'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Proceed to spinning wheel stage
        await tester.tap(find.text('Lanjut'));
        await tester.pump();
        expect(find.text('SIAPA YANG KENA?'), findsOneWidget);
        expect(find.text('SPINNING...'), findsOneWidget);
        expect(find.byTooltip('Senyapkan suara'), findsOneWidget);
        await tester.tap(find.byTooltip('Senyapkan suara'));
        await tester.pump();
        expect(tester.takeException(), isNull);

        // Complete spin + landed delay -> turn stage
        await tester.pump(const Duration(milliseconds: 2700));
        await tester.pump(const Duration(milliseconds: 1500));
        expect(find.text('GILIRAN KAMU'), findsOneWidget);
        expect(find.text('TRUTH'), findsOneWidget);
        expect(find.text('DARE'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Select TRUTH -> prompt card
        await tester.tap(find.text('TRUTH'));
        await tester.pumpAndSettle();
        expect(find.text('TRUTH'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('TruthOrDareScreen no overflow on 360x640 and 430x932', (
      tester,
    ) async {
      for (final size in const [Size(360, 640), Size(430, 932)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(
          MaterialApp(home: TruthOrDareScreen(key: ValueKey(size))),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'TOD players $size');
      }
      addTearDown(tester.view.reset);
    });

    testWidgets(
      'WordGuessScreen renders themes and opens detail without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(const MaterialApp(home: WordGuessScreen()));
        await tester.pump();
        expect(find.text('PILIH TEMA'), findsOneWidget);
        expect(find.text('Hewan'), findsOneWidget);
        expect(find.text('Brands'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Sekolah'),
          200,
          scrollable: find.byType(Scrollable),
        );
        expect(find.text('Sekolah'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Hewan'),
          -200,
          scrollable: find.byType(Scrollable),
        );

        await tester.tap(find.text('Hewan'));
        await tester.pumpAndSettle();
        expect(find.text('PLAY'), findsOneWidget);
        expect(find.text('5 kata · 60 detik'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'WordGuessTiltDetector enforces neutral arming, thresholds, and cooldown',
      () {
        final detector = WordGuessTiltDetector();
        final t0 = DateTime(2026, 12, 28, 12, 0, 0);

        // Must see neutral before arming so initial tilted state doesn't false-trigger.
        expect(detector.processSample([0, 2, 7.5], now: t0), isNull);
        expect(detector.isArmed, isFalse);

        // Arm at neutral vertical forehead pose.
        expect(
          detector.processSample([
            0,
            9.8,
            0.5,
          ], now: t0.add(const Duration(milliseconds: 50))),
          isNull,
        );
        expect(detector.isArmed, isTrue);

        // Small jitter stays null.
        expect(
          detector.processSample([
            0,
            9.2,
            3.8,
          ], now: t0.add(const Duration(milliseconds: 100))),
          isNull,
        );

        // Downward tilt -> BENAR (correct), disarms immediately.
        expect(
          detector.processSample([
            0,
            7.0,
            6.8,
          ], now: t0.add(const Duration(milliseconds: 150))),
          TiltAction.correct,
        );
        expect(detector.isArmed, isFalse);

        // Holding downward tilt never double-triggers.
        expect(
          detector.processSample([
            0,
            7.0,
            7.2,
          ], now: t0.add(const Duration(milliseconds: 1500))),
          isNull,
        );

        // Returning to neutral too early (before cooldown) does not arm yet.
        expect(
          detector.processSample([
            0,
            9.8,
            0.0,
          ], now: t0.add(const Duration(milliseconds: 400))),
          isNull,
        );
        expect(detector.isArmed, isFalse);

        // Returning to neutral after cooldown arms again.
        expect(
          detector.processSample([
            0,
            9.8,
            0.0,
          ], now: t0.add(const Duration(milliseconds: 1100))),
          isNull,
        );
        expect(detector.isArmed, isTrue);

        // Upward tilt -> LEWATI (skip).
        expect(
          detector.processSample([
            0,
            7.0,
            -6.5,
          ], now: t0.add(const Duration(milliseconds: 1200))),
          TiltAction.skip,
        );
      },
    );

    test('PlatformWordGuessAudioController switches music phase smoothly on 60/10/5/0s', () async {
      final audio = PlatformWordGuessAudioController();
      expect(audio.currentPhase, WordGuessMusicPhase.idle);

      await audio.syncPhaseForSeconds(60);
      expect(audio.currentPhase, WordGuessMusicPhase.main);

      await audio.syncPhaseForSeconds(11);
      expect(audio.currentPhase, WordGuessMusicPhase.main);

      await audio.syncPhaseForSeconds(10);
      expect(audio.currentPhase, WordGuessMusicPhase.tense);

      await audio.syncPhaseForSeconds(6);
      expect(audio.currentPhase, WordGuessMusicPhase.tense);

      await audio.syncPhaseForSeconds(5);
      expect(audio.currentPhase, WordGuessMusicPhase.climax);

      await audio.syncPhaseForSeconds(1);
      expect(audio.currentPhase, WordGuessMusicPhase.climax);

      await audio.syncPhaseForSeconds(0);
      expect(audio.currentPhase, WordGuessMusicPhase.idle);
    });

    testWidgets(
      'WordGuessScreen end-to-end tutorial -> countdown -> sensor tilt answers -> score',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final sensor = _FakeSensorSource();
        final audio = _SpyAudioController();
        addTearDown(() async {
          await sensor.close();
          await audio.dispose();
        });

        var fakeNow = DateTime(2026, 12, 28, 12, 0, 0);

        await tester.pumpWidget(
          MaterialApp(
            home: WordGuessScreen(
              sensorSource: sensor,
              audioController: audio,
              initialIntroSeen: false,
              countdownStepDuration: const Duration(milliseconds: 60),
              rotatePromptDuration: const Duration(milliseconds: 60),
              feedbackDuration: const Duration(milliseconds: 60),
              timeUpDuration: const Duration(milliseconds: 60),
              roundDuration: const Duration(seconds: 60),
              nowProvider: () => fakeNow,
            ),
          ),
        );
        await tester.pump();

        // Pick Musik theme -> detail
        await tester.tap(find.text('Musik'));
        await tester.pumpAndSettle();
        expect(find.text('PLAY'), findsOneWidget);

        // Tap PLAY -> Tutorial step 1 ("Tebakanmu benar?")
        await tester.tap(find.text('PLAY'));
        await tester.pumpAndSettle();
        expect(find.text('Tebakanmu benar?'), findsOneWidget);

        // Lanjut -> Tutorial step 2 ("Mau lewati?")
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        expect(find.text('Mau lewati?'), findsOneWidget);

        // Lanjut -> Putar HP
        await tester.tap(find.text('Lanjut'));
        await tester.pump(const Duration(milliseconds: 20));
        expect(find.text('Putar HP'), findsOneWidget);

        // Wait rotate -> countdown 3 -> 2 -> 1 -> MULAI! -> playing
        await tester.pump(const Duration(milliseconds: 70));
        expect(find.text('3'), findsOneWidget);

        // Sensor emitted during countdown MUST be ignored!
        sensor.emitTilt(0.0);
        sensor.emitTilt(7.5);
        await tester.pump();
        expect(find.text('BENAR!'), findsNothing);

        await tester.pump(const Duration(milliseconds: 65));
        expect(find.text('2'), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 65));
        expect(find.text('1'), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 65));
        expect(find.text('MULAI!'), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 65));

        // Now active play 1/5
        expect(find.text('1/5'), findsOneWidget);
        expect(audio.currentPhase, WordGuessMusicPhase.main);

        // Answer 3 correct + 2 skip via tilt sensor
        for (var i = 0; i < 5; i++) {
          final isCorrect = i < 3;
          fakeNow = fakeNow.add(const Duration(milliseconds: 1000));
          sensor.emitTilt(0.0); // neutral arm
          await tester.pump();
          fakeNow = fakeNow.add(const Duration(milliseconds: 50));
          sensor.emitTilt(isCorrect ? 7.2 : -7.2);
          await tester.pump();
          await tester.pump();
          expect(find.text(isCorrect ? 'BENAR!' : 'LEWATI'), findsOneWidget);

          // Advance past feedback
          await tester.pump(const Duration(milliseconds: 80));
        }

        // Score screen should show 3/5 and stop music
        expect(find.text('SELESAI!'), findsOneWidget);
        expect(find.text('3/5'), findsOneWidget);
        expect(audio.currentPhase, WordGuessMusicPhase.idle);
        expect(audio.stopAllCalls, greaterThanOrEqualTo(1));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'WordGuessScreen handles 10s/5s music transition and timeout with unanswered words',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final sensor = _FakeSensorSource();
        final audio = _SpyAudioController();
        addTearDown(() async {
          await sensor.close();
          await audio.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: WordGuessScreen(
              sensorSource: sensor,
              audioController: audio,
              initialIntroSeen: true,
              countdownStepDuration: const Duration(milliseconds: 20),
              rotatePromptDuration: const Duration(milliseconds: 20),
              feedbackDuration: const Duration(milliseconds: 20),
              timeUpDuration: const Duration(milliseconds: 30),
              roundDuration: const Duration(seconds: 12),
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Hewan'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('PLAY'));
        await tester.pump();

        // Advance past rotate + countdown (3, 2, 1, MULAI)
        await tester.pump(const Duration(milliseconds: 120));
        expect(find.text('1/5'), findsOneWidget);
        expect(audio.phasesVisited, contains(WordGuessMusicPhase.main));

        // Answer 1 correct, leave 4 unanswered
        sensor.emitTilt(0.0);
        await tester.pump();
        sensor.emitTilt(7.0);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 30));
        expect(find.text('2/5'), findsOneWidget);

        // Wait until time <= 10s, <= 5s, and timeout (real Stopwatch ticks)
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 2200));
        });
        await tester.pump(const Duration(milliseconds: 60));

        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 5200));
        });
        await tester.pump(const Duration(milliseconds: 60));

        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 5000));
        });
        await tester.pump(const Duration(milliseconds: 60));
        await tester.pump(const Duration(milliseconds: 50));

        expect(audio.phasesVisited, contains(WordGuessMusicPhase.tense));
        expect(audio.phasesVisited, contains(WordGuessMusicPhase.climax));
        expect(find.text('SELESAI!'), findsOneWidget);
        expect(find.text('1/5'), findsOneWidget);
        expect(audio.currentPhase, WordGuessMusicPhase.idle);

        // Sensor after game ends does nothing
        sensor.emitTilt(0.0);
        sensor.emitTilt(7.5);
        await tester.pump();
        expect(find.text('1/5'), findsOneWidget);
      },
    );
  });
}
