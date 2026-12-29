import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';
import 'package:mobile/core/services/sound_service.dart';
import 'package:mobile/features/games/services/word_guess_services.dart';
import 'package:mobile/features/games/widgets/game_artwork.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _WordTheme {
  final String name;
  final Color color;
  final Color? detailColor;
  final String subject;
  final bool dark;
  final List<String> wordPool;

  const _WordTheme({
    required this.name,
    required this.color,
    this.detailColor,
    required this.subject,
    required this.wordPool,
    this.dark = false,
  });
}

enum _WordView {
  themes,
  detail,
  guideCorrect,
  guideSkip,
  rotate,
  countdown,
  playing,
  feedbackCorrect,
  feedbackSkip,
  timeUp,
  score,
}

/// "Tebak Kata" full party game ported from `DesignMobileNew/src/WordGuess.tsx`,
/// enhanced with hardware tilt sensor detection, adaptive 3-phase countdown
/// music, smooth animations, and accurate wall-clock 60s scoring.
class WordGuessScreen extends StatefulWidget {
  final WordGuessSensorSource? sensorSource;
  final WordGuessAudioController? audioController;
  final Duration countdownStepDuration;
  final Duration rotatePromptDuration;
  final Duration feedbackDuration;
  final Duration timeUpDuration;
  final Duration roundDuration;
  final bool? initialIntroSeen;
  final math.Random? random;
  final DateTime Function()? nowProvider;

  const WordGuessScreen({
    super.key,
    this.sensorSource,
    this.audioController,
    this.countdownStepDuration = const Duration(milliseconds: 900),
    this.rotatePromptDuration = const Duration(milliseconds: 1900),
    this.feedbackDuration = const Duration(milliseconds: 800),
    this.timeUpDuration = const Duration(milliseconds: 1250),
    this.roundDuration = const Duration(seconds: 60),
    this.initialIntroSeen,
    this.random,
    this.nowProvider,
  });

  @override
  State<WordGuessScreen> createState() => _WordGuessScreenState();
}

class _WordGuessScreenState extends State<WordGuessScreen>
    with WidgetsBindingObserver {
  static const String _seenPrefKey = 'solvzie-tebak-kata-petunjuk';
  static const int _wordsPerRound = 5;

  static const List<_WordTheme> _themes = [
    _WordTheme(
      name: 'Hewan',
      color: Color(0xFFFFB57D),
      detailColor: Color(0xFF91E8BE),
      subject: 'hewan',
      wordPool: [
        'Kucing',
        'Gajah',
        'Jerapah',
        'Kupu-kupu',
        'Penguin',
        'Lumba-lumba',
        'Koala',
        'Harimau',
        'Flamingo',
        'Kura-kura',
      ],
    ),
    _WordTheme(
      name: 'Brands',
      color: Color(0xFF91BAFF),
      subject: 'nama merek',
      wordPool: [
        'Indomie',
        'Gojek',
        'Tokopedia',
        'Shopee',
        'Traveloka',
        'Sinar',
        'Aqua',
        'Teh Botol',
        'SilverQueen',
        'Bintang',
      ],
    ),
    _WordTheme(
      name: 'Musim',
      color: Color(0xFF91E8BE),
      subject: 'kata seputar musim',
      wordPool: [
        'Hujan',
        'Kemarau',
        'Pelangi',
        'Payung',
        'Mendung',
        'Gerimis',
        'Salju',
        'Angin',
        'Petir',
        'Matahari',
      ],
    ),
    _WordTheme(
      name: 'Musik',
      color: Color(0xFFCCB6FF),
      subject: 'kata seputar musik',
      wordPool: [
        'Gitar',
        'Piano',
        'Drum',
        'Suling',
        'Reff',
        'Konser',
        'Mikrofon',
        'Biola',
        'Harmoni',
        'Lirik',
      ],
    ),
    _WordTheme(
      name: 'Sports',
      color: Color(0xFFF6A0D4),
      subject: 'nama olahraga',
      wordPool: [
        'Renang',
        'Basket',
        'Voli',
        'Tenis',
        'Lari',
        'Bulutangkis',
        'Sepakbola',
        'Panahan',
        'Bersepeda',
        'Gym',
      ],
    ),
    _WordTheme(
      name: 'Makanan',
      color: Color(0xFFFFD166),
      subject: 'nama makanan',
      wordPool: [
        'Bakso',
        'Sate',
        'Rendang',
        'Donat',
        'Pempek',
        'Martabak',
        'Seblak',
        'Nasi Goreng',
        'Soto',
        'Klepon',
      ],
    ),
    _WordTheme(
      name: 'Film',
      color: Color(0xFF573395),
      subject: 'kata seputar film',
      dark: true,
      wordPool: [
        'Kamera',
        'Aktor',
        'Sutradara',
        'Kostum',
        'Takarir',
        'Bioskop',
        'Popcorn',
        'Trailer',
        'Skenario',
        'Kredit',
      ],
    ),
    _WordTheme(
      name: 'Tempat',
      color: Color(0xFF9DDBFA),
      subject: 'nama tempat',
      wordPool: [
        'Pantai',
        'Terminal',
        'Pasar',
        'Museum',
        'Bandara',
        'Perpustakaan',
        'Stasiun',
        'Kafe',
        'Kebun Raya',
        'Gunung',
      ],
    ),
    _WordTheme(
      name: 'Profesi',
      color: Color(0xFF75D8A3),
      subject: 'nama profesi',
      wordPool: [
        'Guru',
        'Dokter',
        'Nelayan',
        'Koki',
        'Pilot',
        'Arsitek',
        'Fotografer',
        'Barista',
        'Astronot',
        'Pemadam',
      ],
    ),
    _WordTheme(
      name: 'Sekolah',
      color: Color(0xFFF9BFD1),
      subject: 'kata seputar sekolah',
      wordPool: [
        'Papan tulis',
        'Penggaris',
        'Pensil',
        'Perpustakaan',
        'Seragam',
        'Kantin',
        'Upacara',
        'Rapor',
        'Prakarya',
        'Jadwal',
      ],
    ),
  ];

  late final WordGuessSensorSource _sensorSource =
      widget.sensorSource ?? PlatformWordGuessSensorSource();
  late final WordGuessAudioController _audio =
      widget.audioController ?? PlatformWordGuessAudioController();
  late final bool _ownsAudioController = widget.audioController == null;
  final SoundService _sound = SoundService.instance;
  final WordGuessTiltDetector _tiltDetector = WordGuessTiltDetector();

  _WordView _view = _WordView.themes;
  late _WordTheme _selectedTheme = _themes[0];
  List<String> _roundWords = const [];
  final List<TiltAction> _answers = [];

  bool _introSeen = false;
  bool _tutorialOnly = false;
  bool _exitDialogOpen = false;

  // Countdown: 3, 2, 1, 0 ("MULAI!")
  int _countdownStep = 3;

  // Accurate wall-clock 60s round tracking
  final Stopwatch _clock = Stopwatch();
  Duration _remainingDuration = const Duration(seconds: 60);
  int _lastTickSecond = -1;
  int _lastFastTickBucket = -1;

  Timer? _phaseTimer;
  Timer? _roundTickTimer;
  StreamSubscription<List<double>>? _sensorSub;
  bool _answerLocked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sound.mutedListenable.addListener(_syncMutedFromService);
    _audio.setMuted(_sound.isMuted);
    _initSound();
    _remainingDuration = widget.roundDuration;
    if (widget.initialIntroSeen != null) {
      _introSeen = widget.initialIntroSeen!;
    } else {
      _loadIntroSeen();
    }
  }

  Future<void> _initSound() async {
    await _sound.init();
    _syncMutedFromService();
  }

  void _syncMutedFromService() {
    _audio.setMuted(_sound.isMuted);
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadIntroSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      if (widget.initialIntroSeen == null) {
        setState(() => _introSeen = prefs.getBool(_seenPrefKey) ?? false);
      }
    } catch (_) {}
  }

  Future<void> _markIntroSeen() async {
    _introSeen = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_seenPrefKey, true);
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _clock.stop();
      _stopSensorListening();
      _audio.stopAll();
      _sound.stopAll();
    } else if (state == AppLifecycleState.resumed &&
        _view == _WordView.playing &&
        !_exitDialogOpen) {
      _clock.start();
      _startSensorListening();
      final secs = (_remainingDuration.inMilliseconds / 1000).ceil();
      _audio.syncPhaseForSeconds(secs);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sound.mutedListenable.removeListener(_syncMutedFromService);
    _phaseTimer?.cancel();
    _roundTickTimer?.cancel();
    _stopSensorListening();
    _clock.stop();
    _sound.stopAll();
    if (_ownsAudioController) {
      _audio.dispose();
    } else {
      _audio.stopAll();
    }
    super.dispose();
  }

  List<String> _buildShuffledWords(_WordTheme theme) {
    final copy = List<String>.from(theme.wordPool);
    copy.shuffle(widget.random);
    return copy.take(_wordsPerRound).toList(growable: false);
  }

  void _startRoundFlow() {
    _phaseTimer?.cancel();
    _roundTickTimer?.cancel();
    _stopSensorListening();
    _clock.reset();
    _clock.stop();
    _answers.clear();
    _answerLocked = true;
    _lastTickSecond = -1;
    _lastFastTickBucket = -1;
    _remainingDuration = widget.roundDuration;
    _roundWords = _buildShuffledWords(_selectedTheme);
    _countdownStep = 3;
    setState(() => _view = _WordView.countdown);
    _sound.play(SoundEffect.countdownBeep);
    _audio.playSfx(WordGuessSfx.countdown);
    _scheduleCountdownStep();
  }

  void _scheduleCountdownStep() {
    _phaseTimer?.cancel();
    _phaseTimer = Timer(widget.countdownStepDuration, () {
      if (!mounted || _view != _WordView.countdown) return;
      if (_countdownStep > 1) {
        setState(() => _countdownStep--);
        _sound.play(SoundEffect.countdownBeep);
        _audio.playSfx(WordGuessSfx.countdown);
        _scheduleCountdownStep();
      } else if (_countdownStep == 1) {
        setState(() => _countdownStep = 0); // "MULAI!"
        _sound.play(SoundEffect.countdownGo);
        _audio.playSfx(WordGuessSfx.go);
        _scheduleCountdownStep();
      } else {
        _beginActivePlay();
      }
    });
  }

  void _beginActivePlay() {
    if (!mounted) return;
    _answerLocked = false;
    _clock.reset();
    _clock.start();
    setState(() => _view = _WordView.playing);
    _startRoundTickLoop();
    _startSensorListening();
    final secs = (_remainingDuration.inMilliseconds / 1000).ceil();
    _audio.syncPhaseForSeconds(secs);
  }

  void _startRoundTickLoop() {
    _roundTickTimer?.cancel();
    _roundTickTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!mounted || _view != _WordView.playing || _exitDialogOpen) return;
      final remainingMs =
          (widget.roundDuration.inMilliseconds - _clock.elapsedMilliseconds)
              .clamp(0, widget.roundDuration.inMilliseconds);
      final nextRemaining = Duration(milliseconds: remainingMs);
      final secs = (remainingMs / 1000).ceil();

      if (remainingMs == 0) {
        _finishByTimeout();
        return;
      }

      if (secs <= 10 && secs > 5 && secs != _lastTickSecond) {
        _lastTickSecond = secs;
        _sound.play(SoundEffect.tick);
      } else if (secs <= 5 && remainingMs > 0) {
        final fastBucket = (remainingMs - 1) ~/ 500;
        if (fastBucket != _lastFastTickBucket) {
          _lastFastTickBucket = fastBucket;
          _sound.play(SoundEffect.tickFast);
          _audio.playSfx(WordGuessSfx.urgentTick);
        }
      }
      _audio.syncPhaseForSeconds(secs);

      if (mounted) {
        setState(() => _remainingDuration = nextRemaining);
      }
    });
  }

  void _startSensorListening() {
    _stopSensorListening();
    _tiltDetector.reset();
    _sensorSub = _sensorSource.gravityStream.listen((sample) {
      if (!mounted ||
          _view != _WordView.playing ||
          _answerLocked ||
          _exitDialogOpen) {
        return;
      }
      final action = _tiltDetector.processSample(
        sample,
        now: widget.nowProvider?.call(),
      );
      if (action != null) {
        _handleAnswer(action);
      }
    });
  }

  void _stopSensorListening() {
    _sensorSub?.cancel();
    _sensorSub = null;
  }

  void _handleAnswer(TiltAction action) {
    if (_view != _WordView.playing || _answerLocked || _exitDialogOpen) return;
    _answerLocked = true;
    _stopSensorListening();
    _clock.stop();

    if (action == TiltAction.correct) {
      _sound.play(SoundEffect.correct);
      if (!_sound.isMuted) {
        HapticFeedback.lightImpact();
      }
      _audio.playSfx(WordGuessSfx.correct);
    } else {
      _sound.play(SoundEffect.skip);
      if (!_sound.isMuted) {
        HapticFeedback.selectionClick();
      }
      _audio.playSfx(WordGuessSfx.skip);
    }

    setState(() {
      _answers.add(action);
      _view = action == TiltAction.correct
          ? _WordView.feedbackCorrect
          : _WordView.feedbackSkip;
    });

    _phaseTimer?.cancel();
    _phaseTimer = Timer(widget.feedbackDuration, () {
      if (!mounted) return;
      if (_answers.length >= _roundWords.length ||
          _remainingDuration <= Duration.zero) {
        _finishToScore(skipTimeUpBanner: _answers.length >= _roundWords.length);
      } else {
        _answerLocked = false;
        _clock.start();
        setState(() => _view = _WordView.playing);
        _startSensorListening();
      }
    });
  }

  void _finishByTimeout() {
    if (_answerLocked && _view != _WordView.playing) return;
    _answerLocked = true;
    _roundTickTimer?.cancel();
    _stopSensorListening();
    _clock.stop();
    _audio.stopAll();
    _sound.stopAll();
    _sound.play(SoundEffect.timeUp);
    if (!_sound.isMuted) {
      HapticFeedback.heavyImpact();
    }
    _audio.playSfx(WordGuessSfx.timeout);

    setState(() {
      _remainingDuration = Duration.zero;
      _view = _WordView.timeUp;
    });

    _phaseTimer?.cancel();
    _phaseTimer = Timer(widget.timeUpDuration, () {
      if (!mounted) return;
      _sound.play(SoundEffect.score);
      setState(() => _view = _WordView.score);
    });
  }

  void _finishToScore({bool skipTimeUpBanner = false}) {
    _roundTickTimer?.cancel();
    _stopSensorListening();
    _clock.stop();
    _audio.stopAll();
    _sound.stopAll();

    if (skipTimeUpBanner) {
      _sound.play(SoundEffect.score);
      setState(() => _view = _WordView.score);
    } else {
      _finishByTimeout();
    }
  }

  void _onPlayPressed() {
    _tutorialOnly = false;
    if (_introSeen) {
      _enterRotateStep();
    } else {
      setState(() => _view = _WordView.guideCorrect);
    }
  }

  void _enterRotateStep() {
    _phaseTimer?.cancel();
    setState(() => _view = _WordView.rotate);
    _phaseTimer = Timer(widget.rotatePromptDuration, () {
      if (!mounted || _view != _WordView.rotate) return;
      _startRoundFlow();
    });
  }

  void _finishTutorial() {
    if (_tutorialOnly) {
      setState(() => _view = _WordView.detail);
      return;
    }
    _markIntroSeen();
    _enterRotateStep();
  }

  void _handleBack() {
    _phaseTimer?.cancel();
    _roundTickTimer?.cancel();
    _stopSensorListening();
    _clock.stop();
    _audio.stopAll();
    _sound.stopAll();

    switch (_view) {
      case _WordView.themes:
        Navigator.of(context).pop();
      case _WordView.detail:
        setState(() => _view = _WordView.themes);
      case _WordView.guideSkip:
        setState(() => _view = _WordView.guideCorrect);
      case _WordView.guideCorrect:
      case _WordView.rotate:
      case _WordView.countdown:
      case _WordView.playing:
      case _WordView.feedbackCorrect:
      case _WordView.feedbackSkip:
      case _WordView.timeUp:
      case _WordView.score:
        setState(() => _view = _WordView.detail);
    }
  }

  Future<void> _confirmExitRound() async {
    if (_exitDialogOpen) return;
    _exitDialogOpen = true;
    _clock.stop();
    _stopSensorListening();
    await _audio.stopAll();
    await _sound.stopAll();
    if (!mounted) return;

    final shouldExit = await showDialog<bool>(
      context: context,
      barrierColor: const Color(0xD90B4054),
      builder: (dialogCtx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: SplashColors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: SplashColors.magenta, width: 3),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xFF123F57),
                  offset: Offset(0, 5),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Keluar dari permainan?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: SplashTypography.fontFredoka,
                    fontFamilyFallback: SplashTypography.fontFallbackSans,
                    fontSize: 27,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                    color: SplashColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Skor ronde ini tidak akan disimpan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: SplashTypography.fontInter,
                    fontFamilyFallback: SplashTypography.fontFallbackSans,
                    fontSize: 14,
                    color: Color(0xFF53436A),
                  ),
                ),
                const SizedBox(height: 18),
                GameActionButton(
                  label: 'Lanjut main',
                  onPressed: () => Navigator.of(dialogCtx).pop(false),
                ),
                const SizedBox(height: 10),
                GameActionButton(
                  label: 'Keluar',
                  variant: GameButtonVariant.outline,
                  onPressed: () => Navigator.of(dialogCtx).pop(true),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    _exitDialogOpen = false;
    if (!mounted) return;
    if (shouldExit == true) {
      _phaseTimer?.cancel();
      _roundTickTimer?.cancel();
      setState(() => _view = _WordView.themes);
    } else if (_view == _WordView.playing) {
      _clock.start();
      _startSensorListening();
      final secs = (_remainingDuration.inMilliseconds / 1000).ceil();
      await _audio.syncPhaseForSeconds(secs);
    }
  }

  void _toggleMute() {
    final nextMuted = !_sound.isMuted;
    _sound.setMuted(nextMuted);
    _audio.setMuted(nextMuted);
    setState(() {});
  }

  String _formatSeconds(int seconds) {
    final safe = seconds.clamp(0, 3599);
    final mins = safe ~/ 60;
    final rem = safe % 60;
    return '$mins:${rem.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compositionWidth = screenWidth > 430.0 ? 430.0 : screenWidth;

    final bool isGuide =
        _view == _WordView.guideCorrect || _view == _WordView.guideSkip;
    final bool isDetail = _view == _WordView.detail;

    Color bgColor = const Color(0xFF1B5F78);
    Color gridLineColor = const Color(0x24B3D8EE);

    if (_view == _WordView.feedbackCorrect) {
      bgColor = const Color(0xFF91E8BE);
    } else if (_view == _WordView.feedbackSkip) {
      bgColor = const Color(0xFFFFB57D);
    } else if (_view == _WordView.timeUp || isGuide) {
      bgColor = const Color(0xFF332356);
    } else if (isDetail) {
      bgColor = _selectedTheme.detailColor ?? _selectedTheme.color;
      final isDarkDetail =
          _selectedTheme.dark && _selectedTheme.detailColor == null;
      gridLineColor = isDarkDetail
          ? const Color(0x24B3D8EE)
          : const Color(0x1830234C);
    }

    final bool showGrid =
        _view != _WordView.feedbackCorrect &&
        _view != _WordView.feedbackSkip &&
        _view != _WordView.timeUp;

    return PopScope(
      canPop: _view == _WordView.themes,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_view == _WordView.playing) {
          _confirmExitRound();
        } else {
          _handleBack();
        }
      },
      child: Scaffold(
        backgroundColor: SplashColors.tealDeep,
        body: Center(
          child: SizedBox(
            width: compositionWidth,
            height: double.infinity,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              color: bgColor,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (showGrid)
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _WordGridPainter(lineColor: gridLineColor),
                      ),
                    ),
                  SafeArea(bottom: false, child: _buildCurrentView()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentView() {
    switch (_view) {
      case _WordView.themes:
        return _buildThemesView();
      case _WordView.detail:
        return _buildDetailView();
      case _WordView.guideCorrect:
      case _WordView.guideSkip:
        return _buildGuideView(skip: _view == _WordView.guideSkip);
      case _WordView.rotate:
        return _buildRotateView();
      case _WordView.countdown:
        return _buildCountdownView();
      case _WordView.playing:
        return _buildPlayingView();
      case _WordView.feedbackCorrect:
        return _buildFeedbackBanner(
          fg: const Color(0xFF124935),
          icon: Icons.check_rounded,
          label: 'BENAR!',
          withConfetti: true,
        );
      case _WordView.feedbackSkip:
        return _buildFeedbackBanner(
          fg: const Color(0xFF5D3017),
          icon: Icons.arrow_upward_rounded,
          label: 'LEWATI',
          withConfetti: false,
        );
      case _WordView.timeUp:
        return _buildFeedbackBanner(
          fg: Colors.white,
          icon: Icons.schedule_rounded,
          label: 'WAKTU HABIS!',
          mintTitle: true,
          withConfetti: false,
        );
      case _WordView.score:
        return _buildScoreView();
    }
  }

  Widget _buildThemesView() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              GameRoundButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Kembali',
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Stack(
            clipBehavior: Clip.none,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Game3DHeading(
                    fontSize: 44,
                    angle: -0.035,
                    span: TextSpan(
                      children: [
                        TextSpan(text: 'T'),
                        TextSpan(text: 'E', style: Game3DHeading.pinkSpanStyle),
                        TextSpan(text: 'BAK K'),
                        TextSpan(text: 'A', style: Game3DHeading.pinkSpanStyle),
                        TextSpan(text: 'TA'),
                      ],
                    ),
                  ),
                  SizedBox(height: 12),
                  GameSlantedPill(
                    label: 'PILIH TEMA',
                    backgroundColor: Color(0xFF8C24A0),
                  ),
                ],
              ),
              Positioned(
                right: 12,
                bottom: 2,
                child: Transform.rotate(
                  angle: 0.21,
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    size: 28,
                    color: Color(0xFFFFD166),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: GridView.builder(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.only(
                bottom: 12 + MediaQuery.paddingOf(context).bottom,
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 16,
                crossAxisSpacing: 12,
                childAspectRatio: 1.22,
              ),
              itemCount: _themes.length,
              itemBuilder: (_, i) {
                final t = _themes[i];
                final fg = t.dark
                    ? SplashColors.white
                    : const Color(0xFF30234C);
                return Container(
                  decoration: BoxDecoration(
                    color: t.color,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: SplashColors.white, width: 4),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFF123F57),
                        offset: Offset(0, 5),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      onTap: () => setState(() {
                        _selectedTheme = t;
                        _view = _WordView.detail;
                      }),
                      borderRadius: BorderRadius.circular(20),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          WordThemeArt(
                            themeName: t.name,
                            dark: t.dark,
                            width: 56,
                            height: 64,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            t.name,
                            style: TextStyle(
                              fontFamily: SplashTypography.fontFredoka,
                              fontSize: 22,
                              height: 1.05,
                              fontWeight: FontWeight.w700,
                              color: fg,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailView() {
    final dark = _selectedTheme.dark && _selectedTheme.detailColor == null;
    final fg = dark ? Colors.white : const Color(0xFF30234C);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        12 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GameRoundButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Kembali',
                onTap: _handleBack,
              ),
              GameRoundButton(
                icon: _sound.isMuted
                    ? Icons.volume_off_rounded
                    : Icons.volume_up_rounded,
                tooltip: 'Senyapkan suara',
                onTap: _toggleMute,
              ),
            ],
          ),
          const Spacer(),
          Center(
            child: Container(
              width: 158,
              height: 158,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(40),
                border: Border.all(color: Colors.white, width: 4),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x3330234C),
                    offset: Offset(0, 7),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Center(
                child: WordThemeArt(
                  themeName: _selectedTheme.name,
                  dark: dark,
                  width: 100,
                  height: 112,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            _selectedTheme.name,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: SplashTypography.fontFredoka,
              fontSize: 48,
              height: 1.0,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Bisakah kamu menebak ${_selectedTheme.subject} di kartu? Teman memberi petunjuk, kamu menebak!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: SplashTypography.fontInter,
                fontSize: 15.5,
                height: 1.45,
                fontWeight: FontWeight.w500,
                color: fg,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Center(
            child: GameSlantedPill(
              label: '5 kata · 60 detik',
              backgroundColor: Color(0xFF8C24A0),
            ),
          ),
          const Spacer(),
          GameActionButton(
            label: 'PLAY',
            trailingIcon: Icons.chevron_right_rounded,
            onPressed: _onPlayPressed,
          ),
          const SizedBox(height: 4),
          Center(
            child: TextButton(
              onPressed: () {
                _tutorialOnly = true;
                setState(() => _view = _WordView.guideCorrect);
              },
              child: Text(
                'Lihat cara main',
                style: TextStyle(
                  fontFamily: SplashTypography.fontInter,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: fg,
                  decoration: TextDecoration.underline,
                  decorationColor: fg,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuideView({required bool skip}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        12 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: GameRoundButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Kembali',
              onTap: _handleBack,
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Game3DHeading(
                    fontSize: 38,
                    angle: 0,
                    textAlign: TextAlign.center,
                    span: TextSpan(
                      text: skip ? 'Mau lewati?' : 'Tebakanmu benar?',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      skip
                          ? 'Miringkan HP ke atas untuk melewati kata.'
                          : 'Miringkan HP ke bawah untuk menjawab benar.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: SplashTypography.fontInter,
                        fontSize: 15.5,
                        height: 1.45,
                        color: SplashColors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  WordGuessMascot(skip: skip, size: 255),
                  const Text(
                    'Miringkan HP di atas kepala saat bermain',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: SplashTypography.fontSpaceMono,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF91E8BE),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          GameActionButton(
            label: 'Lanjut',
            trailingIcon: Icons.chevron_right_rounded,
            onPressed: () {
              if (!skip) {
                setState(() => _view = _WordView.guideSkip);
              } else {
                _finishTutorial();
              }
            },
          ),
          const SizedBox(height: 4),
          Center(
            child: TextButton(
              onPressed: () {
                _markIntroSeen();
                _enterRotateStep();
              },
              child: const Text(
                'Lewati petunjuk',
                style: TextStyle(
                  fontFamily: SplashTypography.fontInter,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: SplashColors.white,
                  decoration: TextDecoration.underline,
                  decorationColor: SplashColors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRotateView() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: GameRoundButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Kembali',
              onTap: _handleBack,
            ),
          ),
          const Spacer(),
          const Center(child: WordGuessRotatePhoneArt(width: 130)),
          const SizedBox(height: 22),
          const Game3DHeading(
            fontSize: 44,
            angle: 0,
            textAlign: TextAlign.center,
            span: TextSpan(text: 'Putar HP'),
          ),
          const SizedBox(height: 10),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              'Posisikan HP mendatar sebelum mulai.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: SplashTypography.fontInter,
                fontSize: 15.5,
                height: 1.45,
                color: SplashColors.white,
              ),
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildCountdownView() {
    final label = _countdownStep > 0 ? '$_countdownStep' : 'MULAI!';
    final size = _countdownStep > 0 ? 150.0 : 62.0;

    return Center(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 240),
        transitionBuilder: (child, anim) => ScaleTransition(
          scale: Tween<double>(begin: 0.72, end: 1.0).animate(anim),
          child: FadeTransition(opacity: anim, child: child),
        ),
        child: Column(
          key: ValueKey(_countdownStep),
          mainAxisSize: MainAxisSize.min,
          children: [
            Game3DHeading(
              fontSize: size,
              angle: 0,
              textAlign: TextAlign.center,
              span: TextSpan(text: label),
            ),
            const SizedBox(height: 12),
            const Text(
              'Bersiap...',
              style: TextStyle(
                fontFamily: SplashTypography.fontSpaceMono,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: SplashColors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayingView() {
    final word = _roundWords[_answers.length];
    final secs = (_remainingDuration.inMilliseconds / 1000).ceil();
    final progress =
        (_remainingDuration.inMilliseconds /
                widget.roundDuration.inMilliseconds)
            .clamp(0.0, 1.0);

    final Color barColor;
    if (secs <= 5) {
      barColor = const Color(0xFFFF6B8B);
    } else if (secs <= 10) {
      barColor = const Color(0xFFFFB57D);
    } else {
      barColor = const Color(0xFF91E8BE);
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // Subtle top/bottom fallback tap zones (mirrors WordGuess.tsx)
        Positioned.fill(
          child: Column(
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => _handleAnswer(TiltAction.skip),
                  child: const SizedBox.expand(),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => _handleAnswer(TiltAction.correct),
                  child: const SizedBox.expand(),
                ),
              ),
            ],
          ),
        ),

        // Foreground HUD + Active Word
        IgnorePointer(
          ignoring: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              14,
              12,
              14,
              18 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top HUD
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        GameRoundButton(
                          icon: Icons.close_rounded,
                          tooltip: 'Keluar dari permainan',
                          onTap: _confirmExitRound,
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 78,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF154F65),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: secs <= 5 ? barColor : Colors.white,
                              width: 2,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _formatSeconds(secs),
                                style: TextStyle(
                                  fontFamily: SplashTypography.fontSpaceMono,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: secs <= 5
                                      ? barColor
                                      : SplashColors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: SizedBox(
                                  height: 4,
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    backgroundColor: Colors.white.withValues(
                                      alpha: 0.3,
                                    ),
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      barColor,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF154F65),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: Text(
                            '${_answers.length + 1}/${_roundWords.length}',
                            style: const TextStyle(
                              fontFamily: SplashTypography.fontSpaceMono,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: SplashColors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TodSoundBars(active: !_sound.isMuted),
                        if (!_sound.isMuted) const SizedBox(width: 4),
                        GameRoundButton(
                          icon: _sound.isMuted
                              ? Icons.volume_off_rounded
                              : Icons.volume_up_rounded,
                          tooltip: 'Senyapkan suara',
                          onTap: _toggleMute,
                        ),
                      ],
                    ),
                  ],
                ),

                const Spacer(),

                // LEWATI indicator
                IgnorePointer(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.arrow_upward_rounded,
                        size: 30,
                        color: Color(0xFFFFB57D),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'LEWATI',
                        style: TextStyle(
                          fontFamily: SplashTypography.fontSpaceMono,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFFFB57D),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Word card / 3D Display Text
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            word.toUpperCase(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: SplashTypography.fontFredoka,
                              fontSize: 56,
                              height: 1.0,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              shadows: [
                                Shadow(
                                  offset: Offset(0, 3),
                                  color: Color(0xFFC7EBF4),
                                ),
                                Shadow(
                                  offset: Offset(0, 6),
                                  color: Color(0xFF367D96),
                                ),
                                Shadow(
                                  offset: Offset(0, 10),
                                  color: Color(0xFF123F57),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // BENAR indicator
                      const Icon(
                        Icons.arrow_downward_rounded,
                        size: 30,
                        color: Color(0xFF91E8BE),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'BENAR',
                        style: TextStyle(
                          fontFamily: SplashTypography.fontSpaceMono,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF91E8BE),
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                IgnorePointer(
                  child: Text(
                    'Tema: ${_selectedTheme.name}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: SplashTypography.fontSpaceMono,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white.withValues(alpha: 0.72),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeedbackBanner({
    required Color fg,
    required IconData icon,
    required String label,
    bool mintTitle = false,
    required bool withConfetti,
  }) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (withConfetti) const WordGuessConfetti(),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                  border: Border.all(color: fg, width: 4),
                ),
                child: Icon(icon, size: 52, color: fg),
              ),
              const SizedBox(height: 16),
              if (mintTitle)
                Game3DHeading(
                  fontSize: 48,
                  angle: 0,
                  textAlign: TextAlign.center,
                  span: TextSpan(text: label),
                )
              else
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: SplashTypography.fontFredoka,
                    fontSize: 54,
                    height: 1.0,
                    fontWeight: FontWeight.w700,
                    color: fg,
                    shadows: [
                      Shadow(
                        offset: const Offset(0, 4),
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildScoreView() {
    final correctCount = _answers.where((a) => a == TiltAction.correct).length;
    final elapsedSeconds =
        ((widget.roundDuration.inMilliseconds -
                    _remainingDuration.inMilliseconds) /
                1000)
            .round()
            .clamp(0, widget.roundDuration.inSeconds);

    return Stack(
      fit: StackFit.expand,
      children: [
        const WordGuessConfetti(),
        SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            16,
            24,
            16,
            24 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Game3DHeading(
                fontSize: 56,
                angle: -0.052,
                textAlign: TextAlign.center,
                span: TextSpan(text: 'SELESAI!'),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                decoration: BoxDecoration(
                  color: SplashColors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: SplashColors.magenta, width: 3),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0xFF123F57),
                      offset: Offset(0, 5),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      '$correctCount/${_roundWords.length}',
                      style: const TextStyle(
                        fontFamily: SplashTypography.fontFredoka,
                        fontSize: 68,
                        height: 1.0,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF6433B0),
                        shadows: [
                          Shadow(
                            offset: Offset(0, 4),
                            color: Color(0xFFE9DFFF),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tema: ${_selectedTheme.name} · ${_formatSeconds(elapsedSeconds)}',
                      style: const TextStyle(
                        fontFamily: SplashTypography.fontSpaceMono,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF30234C),
                      ),
                    ),
                    const Divider(height: 24, color: Color(0xFFE8D9F4)),
                    for (var i = 0; i < _roundWords.length; i++) ...[
                      _ScoreWordRow(
                        word: _roundWords[i],
                        action: i < _answers.length ? _answers[i] : null,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              GameActionButton(
                label: 'PLAY AGAIN',
                variant: GameButtonVariant.yellow,
                leadingIcon: Icons.refresh_rounded,
                onPressed: () => setState(() => _view = _WordView.themes),
              ),
              const SizedBox(height: 10),
              GameActionButton(
                label: 'Kembali ke beranda',
                variant: GameButtonVariant.outline,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ScoreWordRow extends StatelessWidget {
  final String word;
  final TiltAction? action;

  const _ScoreWordRow({required this.word, required this.action});

  @override
  Widget build(BuildContext context) {
    final Color badgeBg;
    final Color badgeFg;
    final IconData icon;

    switch (action) {
      case TiltAction.correct:
        badgeBg = const Color(0xFFD3F7E6);
        badgeFg = const Color(0xFF136047);
        icon = Icons.check_rounded;
      case TiltAction.skip:
        badgeBg = const Color(0xFFFFE5CB);
        badgeFg = const Color(0xFF873F15);
        icon = Icons.arrow_upward_rounded;
      case null:
        badgeBg = const Color(0xFFEEE8F6);
        badgeFg = const Color(0xFF53436A);
        icon = Icons.schedule_rounded;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 6),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: badgeBg, shape: BoxShape.circle),
            child: Icon(icon, size: 18, color: badgeFg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              word,
              style: TextStyle(
                fontFamily: SplashTypography.fontFredoka,
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF30234C),
                decoration: action == TiltAction.skip
                    ? TextDecoration.lineThrough
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WordGridPainter extends CustomPainter {
  final Color lineColor;

  const _WordGridPainter({required this.lineColor});

  @override
  void paint(Canvas canvas, Size size) {
    const double cellSize = 24.0;
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.0;

    for (double x = 0; x <= size.width; x += cellSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += cellSize) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WordGridPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor;
}
