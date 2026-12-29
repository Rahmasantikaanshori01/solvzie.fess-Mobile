import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sound effects bundled under `assets/sounds/`.
///
/// Any WAV file can be swapped with a custom recording as long as the
/// filename in `assets/sounds/` remains identical.
enum SoundEffect {
  tap('sounds/tap.wav'),
  pop('sounds/pop.wav'),
  spinTick('sounds/spin_tick.wav'),
  spinLoop('sounds/spin_loop.wav', isLong: true),
  spinStop('sounds/spin_stop.wav'),
  cardFlip('sounds/card_flip.wav'),
  gameOver('sounds/game_over.wav', isLong: true),
  countdownBeep('sounds/countdown_beep.wav'),
  countdownGo('sounds/countdown_go.wav'),
  correct('sounds/correct.wav'),
  skip('sounds/skip.wav'),
  tick('sounds/tick.wav'),
  tickFast('sounds/tick_fast.wav'),
  timeUp('sounds/time_up.wav', isLong: true),
  score('sounds/score.wav', isLong: true);

  final String assetPath;
  final bool isLong;

  const SoundEffect(this.assetPath, {this.isLong = false});
}

/// Shared singleton audio service for Truth or Dare and Tebak Kata.
///
/// Uses a pool of `AudioPlayer`s in `PlayerMode.lowLatency` for short SFX so
/// rapid sounds do not cut each other off, configures `mixWithOthers` audio focus
/// so background music in other apps is not stopped, and persists the mute state
/// in `SharedPreferences`. All operations are guarded against platform/asset
/// failures so playback never throws or shows UI errors.
class SoundService {
  static final SoundService instance = SoundService._internal();
  factory SoundService() => instance;

  SoundService._internal();

  static const String _mutedPrefKey = 'solvzie_sound_muted';
  static const double _defaultVolume = 0.8;
  static const int _poolSize = 5;

  final List<AudioPlayer> _sfxPool = [];
  AudioPlayer? _longPlayer;
  AudioPlayer? _loopPlayer;
  int _poolIndex = 0;

  bool _initialized = false;
  Future<void>? _initFuture;
  bool _muted = false;
  final ValueNotifier<bool> _mutedNotifier = ValueNotifier<bool>(false);

  bool get isMuted => _muted;
  ValueListenable<bool> get mutedListenable => _mutedNotifier;

  AudioContext _buildAudioContext() {
    return AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
        .build();
  }

  /// Preloads sound assets and restores persisted mute preference.
  Future<void> init() {
    if (_initialized) return Future<void>.value();
    return _initFuture ??= _doInit();
  }

  Future<void> _doInit() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _muted = prefs.getBool(_mutedPrefKey) ?? false;
      _mutedNotifier.value = _muted;
    } catch (_) {}

    try {
      await AudioPlayer.global.setAudioContext(_buildAudioContext());
    } catch (_) {}

    try {
      if (_sfxPool.isEmpty) {
        for (var i = 0; i < _poolSize; i++) {
          final player = AudioPlayer(playerId: 'sfx_pool_$i');
          await player.setPlayerMode(PlayerMode.lowLatency);
          await player.setReleaseMode(ReleaseMode.stop);
          await player.setVolume(_defaultVolume);
          _sfxPool.add(player);
        }
      }
      if (_longPlayer == null) {
        final longPlayer = AudioPlayer(playerId: 'sfx_long');
        await longPlayer.setPlayerMode(PlayerMode.mediaPlayer);
        await longPlayer.setReleaseMode(ReleaseMode.stop);
        await longPlayer.setVolume(_defaultVolume);
        _longPlayer = longPlayer;
      }
      if (_loopPlayer == null) {
        final loopPlayer = AudioPlayer(playerId: 'sfx_loop');
        await loopPlayer.setPlayerMode(PlayerMode.mediaPlayer);
        await loopPlayer.setVolume(_defaultVolume);
        _loopPlayer = loopPlayer;
      }
    } catch (_) {}

    try {
      await AudioCache.instance.loadAll([
        for (final effect in SoundEffect.values) effect.assetPath,
      ]);
    } catch (_) {}

    _initialized = true;
    _initFuture = null;
  }

  /// Plays [effect] safely without interrupting currently playing SFX.
  Future<void> play(SoundEffect effect) async {
    if (_muted) return;
    if (!_initialized) {
      await init();
      if (_muted) return;
    }

    try {
      if (effect.isLong && _longPlayer != null) {
        await _longPlayer!.stop();
        await _longPlayer!.setVolume(_defaultVolume);
        await _longPlayer!.play(AssetSource(effect.assetPath));
        return;
      }

      if (_sfxPool.isEmpty) return;
      final player = _sfxPool[_poolIndex % _sfxPool.length];
      _poolIndex = (_poolIndex + 1) % _sfxPool.length;
      await player.stop();
      await player.setVolume(_defaultVolume);
      await player.play(AssetSource(effect.assetPath));
    } catch (_) {}
  }

  /// Starts playback on the dedicated wheel/loop player so [stopLoop] halts it
  /// cleanly. `spinLoop` plays its ~2.75s slowing sequence once without repeating.
  Future<void> startLoop(SoundEffect effect) async {
    if (_muted) return;
    if (!_initialized) {
      await init();
      if (_muted) return;
    }

    try {
      final loop = _loopPlayer;
      if (loop == null) return;
      await loop.stop();
      await loop.setReleaseMode(
        effect == SoundEffect.spinLoop ? ReleaseMode.stop : ReleaseMode.loop,
      );
      await loop.setVolume(_defaultVolume);
      await loop.play(AssetSource(effect.assetPath));
    } catch (_) {}
  }

  /// Stops the active wheel/loop sound immediately.
  Future<void> stopLoop() async {
    try {
      await _loopPlayer?.stop();
    } catch (_) {}
  }

  /// Stops all active sounds (loop, long fanfare/buzzer, and pooled SFX).
  Future<void> stopAll() async {
    await stopLoop();
    try {
      await _longPlayer?.stop();
    } catch (_) {}
    for (final player in _sfxPool) {
      try {
        await player.stop();
      } catch (_) {}
    }
  }

  /// Updates mute status immediately, stops running sounds when muted, and
  /// persists the preference across games.
  Future<void> setMuted(bool muted) async {
    _muted = muted;
    _mutedNotifier.value = muted;
    if (muted) {
      await stopAll();
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_mutedPrefKey, muted);
    } catch (_) {}
  }

  /// Releases all `AudioPlayer` resources cleanly.
  Future<void> dispose() async {
    await stopAll();
    for (final player in _sfxPool) {
      try {
        await player.dispose();
      } catch (_) {}
    }
    _sfxPool.clear();
    try {
      await _longPlayer?.dispose();
    } catch (_) {}
    _longPlayer = null;
    try {
      await _loopPlayer?.dispose();
    } catch (_) {}
    _loopPlayer = null;
    _initialized = false;
    _initFuture = null;
  }
}
