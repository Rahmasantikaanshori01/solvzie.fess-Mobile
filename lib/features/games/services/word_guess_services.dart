import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum TiltAction { correct, skip }

/// Reads smoothed 3-axis gravity `[gx, gy, gz]` (m/s^2).
abstract class WordGuessSensorSource {
  Stream<List<double>> get gravityStream;
}

/// Platform implementation wired to Android's native `SensorManager`
/// (`TYPE_GRAVITY` with low-pass `TYPE_ACCELEROMETER` fallback).
class PlatformWordGuessSensorSource implements WordGuessSensorSource {
  static const EventChannel _channel = EventChannel(
    'com.solvzie.fess/game_sensor',
  );

  @override
  Stream<List<double>> get gravityStream {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const Stream<List<double>>.empty();
    }
    return _channel
        .receiveBroadcastStream()
        .map((dynamic event) {
          if (event is List && event.length >= 3) {
            return <double>[
              (event[0] as num).toDouble(),
              (event[1] as num).toDouble(),
              (event[2] as num).toDouble(),
            ];
          }
          return const <double>[0.0, 9.8, 0.0];
        })
        .handleError((Object _) {
          // Ignore platform errors safely so UI remains responsive.
        });
  }
}

/// Stable tilt detector for forehead gameplay.
///
/// Because `+Z` points directly out of the screen toward the clue-givers,
/// tilting the phone downward ("Miringkan HP ke bawah = BENAR") drives `gz`
/// strongly positive (`>= +tiltThreshold`), while tilting upward ("Miringkan
/// HP ke atas = LEWATI") drives `gz` strongly negative (`<= -tiltThreshold`).
/// This works consistently in both portrait and landscape orientations.
///
/// Hysteresis & anti-double-trigger safeguards:
/// 1. Starts disarmed or waits for neutral zone (`|gz| <= neutralThreshold`)
///    before arming the next gesture.
/// 2. Enforces a minimum [cooldown] after every accepted detection.
/// 3. Disarms immediately after emitting an action until the player returns
///    the phone back to upright neutral position (`|gz| <= neutralThreshold`).
class WordGuessTiltDetector {
  /// ~37° tilt threshold from vertical forehead plane (9.81 * sin(37°) ≈ 5.9).
  static const double defaultTiltThreshold = 5.8;

  /// Upright neutral return band (~18°).
  static const double defaultNeutralThreshold = 3.1;

  /// Minimum cooldown between consecutive detections.
  static const Duration defaultCooldown = Duration(milliseconds: 850);

  final double tiltThreshold;
  final double neutralThreshold;
  final Duration cooldown;

  bool _armed = false;
  DateTime? _lastTriggerAt;

  WordGuessTiltDetector({
    this.tiltThreshold = defaultTiltThreshold,
    this.neutralThreshold = defaultNeutralThreshold,
    this.cooldown = defaultCooldown,
  });

  bool get isArmed => _armed;

  void reset() {
    _armed = false;
    _lastTriggerAt = null;
  }

  TiltAction? processSample(List<double> gravity, {DateTime? now}) {
    if (gravity.length < 3) return null;
    final gz = gravity[2];
    final currentTime = now ?? DateTime.now();

    if (!_armed) {
      if (gz.abs() <= neutralThreshold &&
          (_lastTriggerAt == null ||
              currentTime.difference(_lastTriggerAt!) >= cooldown)) {
        _armed = true;
      }
      return null;
    }

    if (_lastTriggerAt != null &&
        currentTime.difference(_lastTriggerAt!) < cooldown) {
      return null;
    }

    if (gz >= tiltThreshold) {
      _armed = false;
      _lastTriggerAt = currentTime;
      return TiltAction.correct;
    }

    if (gz <= -tiltThreshold) {
      _armed = false;
      _lastTriggerAt = currentTime;
      return TiltAction.skip;
    }

    return null;
  }
}

enum WordGuessMusicPhase { idle, main, tense, climax }

enum WordGuessSfx { countdown, go, correct, skip, timeout, urgentTick }

/// Manages adaptive background music (phases 60-11s, 10-6s, 5-1s) and SFX
/// cleanly with strict single-instance lifecycle and mute control.
abstract class WordGuessAudioController {
  bool get isMuted;
  WordGuessMusicPhase get currentPhase;

  void setMuted(bool muted);
  Future<void> syncPhaseForSeconds(int remainingSeconds);
  Future<void> playSfx(WordGuessSfx sfx);
  Future<void> stopAll();
  Future<void> dispose();
}

class PlatformWordGuessAudioController implements WordGuessAudioController {
  static const MethodChannel _channel = MethodChannel(
    'com.solvzie.fess/game_audio',
  );

  bool _muted = false;
  bool _disposed = false;
  WordGuessMusicPhase _phase = WordGuessMusicPhase.idle;

  @override
  bool get isMuted => _muted;

  @override
  WordGuessMusicPhase get currentPhase => _phase;

  bool get _hasNativeAudio =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  int _phaseCode(WordGuessMusicPhase p) => switch (p) {
    WordGuessMusicPhase.idle => 0,
    WordGuessMusicPhase.main => 1,
    WordGuessMusicPhase.tense => 2,
    WordGuessMusicPhase.climax => 3,
  };

  @override
  void setMuted(bool muted) {
    _muted = muted;
    if (muted) {
      _stopNativeMusic();
    } else if (_phase != WordGuessMusicPhase.idle) {
      _startOrUpdateNativeMusic(_phase);
    }
  }

  @override
  Future<void> syncPhaseForSeconds(int remainingSeconds) async {
    if (_disposed) return;
    final WordGuessMusicPhase nextPhase;
    if (remainingSeconds <= 0) {
      nextPhase = WordGuessMusicPhase.idle;
    } else if (remainingSeconds <= 5) {
      nextPhase = WordGuessMusicPhase.climax;
    } else if (remainingSeconds <= 10) {
      nextPhase = WordGuessMusicPhase.tense;
    } else {
      nextPhase = WordGuessMusicPhase.main;
    }

    if (nextPhase == _phase) return;
    final previous = _phase;
    _phase = nextPhase;

    if (nextPhase == WordGuessMusicPhase.idle) {
      await _stopNativeMusic();
      return;
    }
    if (_muted) return;

    if (previous == WordGuessMusicPhase.idle) {
      await _startOrUpdateNativeMusic(nextPhase);
    } else {
      await _setNativePhase(nextPhase);
    }
  }

  @override
  Future<void> playSfx(WordGuessSfx sfx) async {
    if (_muted || _disposed) return;
    if (_hasNativeAudio) {
      try {
        await _channel.invokeMethod<void>('playSfx', <String, dynamic>{
          'type': sfx.name,
        });
        return;
      } catch (_) {}
    }
    try {
      await SystemSound.play(SystemSoundType.click);
    } catch (_) {}
  }

  Future<void> _startOrUpdateNativeMusic(WordGuessMusicPhase phase) async {
    if (!_hasNativeAudio || _disposed) return;
    try {
      await _channel.invokeMethod<void>('startMusic', <String, dynamic>{
        'phase': _phaseCode(phase),
      });
    } catch (_) {}
  }

  Future<void> _setNativePhase(WordGuessMusicPhase phase) async {
    if (!_hasNativeAudio || _disposed) return;
    try {
      await _channel.invokeMethod<void>('setMusicPhase', <String, dynamic>{
        'phase': _phaseCode(phase),
      });
    } catch (_) {}
  }

  Future<void> _stopNativeMusic() async {
    if (!_hasNativeAudio) return;
    try {
      await _channel.invokeMethod<void>('stopMusic');
    } catch (_) {}
  }

  @override
  Future<void> stopAll() async {
    _phase = WordGuessMusicPhase.idle;
    await _stopNativeMusic();
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await stopAll();
  }
}
