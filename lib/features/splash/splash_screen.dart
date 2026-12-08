import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';
import 'widgets/desk_scene.dart';
import 'widgets/fish_progress_bar.dart';
import 'widgets/laptop_widget.dart';
import 'widgets/logo_compact.dart';
import 'widgets/stickers_widget.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onFinished;

  const SplashScreen({
    super.key,
    required this.onFinished,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _mainController;
  late final AnimationController _swingController;

  Timer? _readyTimer;
  Timer? _doneTimer;

  bool _isReady = false;
  bool _finished = false;
  bool _initialized = false;
  final Stopwatch _diagStopwatch = Stopwatch();
  int _lastLoggedBucket = -1;

  static const int _totalDurationMs = 3000;
  static const int _readyTimeMs = 2600;

  // Animations driven by _mainController (3000ms total)
  late final Animation<double> _screenFlash;
  late final List<Animation<double>> _letterPops;
  late final Animation<double> _pillsLeftSlide;
  late final Animation<double> _pillsRightSlide;
  late final Animation<double> _starPop;
  late final Animation<double> _fishProgress;

  // Sticky note swing animation (-2deg to 9deg)
  late final Animation<double> _stickySwing;

  @override
  void initState() {
    super.initState();
    _diagStopwatch.start();
    debugPrint('[SplashDiag] t=0ms initState()');

    // 1. Swing controller (2.6s infinite alternate)
    _swingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    _stickySwing = Tween<double>(
      begin: -2.0 * math.pi / 180.0,
      end: 9.0 * math.pi / 180.0,
    ).animate(
      CurvedAnimation(
        parent: _swingController,
        curve: Curves.easeInOut,
      ),
    );

    // 2. Main timeline controller (3000ms total)
    _mainController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _totalDurationMs),
    );

    // Screen flash: 0ms - 450ms
    _screenFlash = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.0),
        weight: 45.0,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.3),
        weight: 15.0,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.3, end: 0.0),
        weight: 40.0,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.0, 450.0 / _totalDurationMs, curve: Curves.easeOut),
      ),
    );

    // ── Letter pop animations ──────────────────────────────────────────────
    // 12 elements total (left → right, top row then bottom row):
    //   SOLVZIE = indices 0-6  (7 letters)
    //   .FESS   = indices 7-11 (dot + 4 letters)
    //
    // Letters pop in one by one left-to-right starting at 250ms,
    // staggered 70ms apart (~350ms each), completing around 1370ms.
    const letterPopCurve = Cubic(0.2, 1.6, 0.5, 1.0);
    _letterPops = List.generate(12, (i) {
      final double startMs = 250.0 + (i * 70.0);
      final double endMs =
          (startMs + 350.0).clamp(0.0, _totalDurationMs.toDouble());

      return Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _mainController,
          curve: Interval(
            startMs / _totalDurationMs,
            endMs / _totalDurationMs,
            curve: letterPopCurve,
          ),
        ),
      );
    });

    // Pills slide in: 1100ms - 1560ms
    _pillsLeftSlide = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(
          1100.0 / _totalDurationMs,
          1500.0 / _totalDurationMs,
          curve: Curves.easeOutBack,
        ),
      ),
    );
    _pillsRightSlide = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(
          1160.0 / _totalDurationMs,
          1560.0 / _totalDurationMs,
          curve: Curves.easeOutBack,
        ),
      ),
    );

    // Selected star pop: 1350ms - 1750ms
    _starPop = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(
          1350.0 / _totalDurationMs,
          1750.0 / _totalDurationMs,
          curve: letterPopCurve,
        ),
      ),
    );

    // Fish progress linear: starts empty at 0ms, reaches 1.0 at 2600ms
    _fishProgress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(
          0.0,
          _readyTimeMs / _totalDurationMs,
          curve: Curves.linear,
        ),
      ),
    );

    _mainController.addListener(_logControllerProgress);
    debugPrint(
      '[SplashDiag] t=${_diagStopwatch.elapsedMilliseconds}ms '
      'initState() done: main=${_mainController.value.toStringAsFixed(3)}, '
      'fish=${_fishProgress.value.toStringAsFixed(3)}',
    );
  }

  void _logControllerProgress() {
    final double v = _mainController.value;
    final int bucket = v >= 1.0 ? 5 : (v * 5).floor();
    if (bucket != _lastLoggedBucket) {
      _lastLoggedBucket = bucket;
      debugPrint(
        '[SplashDiag] t=${_diagStopwatch.elapsedMilliseconds}ms '
        'progress: main=${v.toStringAsFixed(3)}, '
        'fish=${_fishProgress.value.toStringAsFixed(3)}',
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    debugPrint(
      '[SplashDiag] t=${_diagStopwatch.elapsedMilliseconds}ms '
      'didChangeDependencies() initialized=$_initialized',
    );

    if (!_initialized) {
      _initialized = true;
      _startAnimations();
    }
  }

  void _startAnimations() {
    final bool disableAnimations =
        MediaQuery.of(context).disableAnimations;
    debugPrint(
      '[SplashDiag] t=${_diagStopwatch.elapsedMilliseconds}ms '
      '_startAnimations() disableAnimations=$disableAnimations, '
      'initialMain=${_mainController.value.toStringAsFixed(3)}, '
      'initialFish=${_fishProgress.value.toStringAsFixed(3)}',
    );

    if (disableAnimations) {
      // Tampilkan kondisi akhir tanpa menjalankan animasi.
      _isReady = true;
      _mainController.value = 1.0;
      _swingController.value = 1.0;

      // Splash selesai setelah 2 detik.
      _doneTimer = Timer(const Duration(seconds: 2), () {
        _finishOnce();
      });

      return;
    }

    // Perilaku normal: animasi berjalan selama 3,0 detik.
    _swingController.repeat(reverse: true);
    _mainController.forward();

    // Status becomes "Siap!" at 2.6 seconds
    _readyTimer = Timer(const Duration(milliseconds: _readyTimeMs), () {
      debugPrint(
        '[SplashDiag] t=${_diagStopwatch.elapsedMilliseconds}ms '
        '_readyTimer fired (Siap!) main=${_mainController.value.toStringAsFixed(3)}, '
        'fish=${_fishProgress.value.toStringAsFixed(3)}',
      );
      if (mounted) {
        setState(() {
          _isReady = true;
        });
      }
    });

    // onFinished called at 3.0 seconds
    _doneTimer = Timer(const Duration(milliseconds: _totalDurationMs), () {
      debugPrint(
        '[SplashDiag] t=${_diagStopwatch.elapsedMilliseconds}ms '
        '_doneTimer fired',
      );
      _finishOnce();
    });
  }

  void _finishOnce() {
    debugPrint(
      '[SplashDiag] t=${_diagStopwatch.elapsedMilliseconds}ms '
      '_finishOnce() finished=$_finished mounted=$mounted',
    );
    if (!_finished && mounted) {
      _finished = true;
      widget.onFinished();
    }
  }

  @override
  void dispose() {
    _mainController.removeListener(_logControllerProgress);
    _diagStopwatch.stop();
    _readyTimer?.cancel();
    _doneTimer?.cancel();
    _mainController.dispose();
    _swingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final double screenWidth = size.width;
    final double screenHeight = size.height;

    // Tablet/desktop responsive design:
    // When width > 430px (tablet/desktop), cap composition width at 430px and center it,
    // keeping the portrait phone aspect ratio intact without stretching into landscape.
    final double compositionWidth = screenWidth > 430.0 ? 430.0 : screenWidth;
    final bool isSmallHeight = screenHeight < 700;

    // Responsive scale based on 390px design width, safely clamped
    final double scale = (compositionWidth / 390.0).clamp(0.80, 1.10);
    // Laptop width: 74% on small height, 88% on normal height
    final double laptopWidth = compositionWidth * (isSmallHeight ? 0.74 : 0.88);

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF0E4659),
        body: Center(
          child: SizedBox(
            width: compositionWidth,
            height: screenHeight,
            child: Container(
              clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment(-0.8, -0.9),
                  end: Alignment(0.8, 0.9),
                  colors: [
                    SplashColors.tealGradientStart,
                    SplashColors.teal,
                    SplashColors.purpleGradientEnd,
                  ],
                  stops: [0.0, 0.52, 1.0],
                ),
                boxShadow: screenWidth > 430.0
                    ? [
                        BoxShadow(
                          color: const Color(0xFF082D3D).withValues(alpha: 0.60),
                          blurRadius: 50,
                          spreadRadius: 5,
                        ),
                      ]
                    : null,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // 1. Desk background
                  ExcludeSemantics(
                    child: AnimatedBuilder(
                      animation: _swingController,
                      builder: (context, child) {
                        return DeskScene(
                          scale: scale,
                          isSmallHeight: isSmallHeight,
                          swingAngle: _stickySwing.value,
                        );
                      },
                    ),
                  ),

                  // 2. Desk stickers
                  ExcludeSemantics(
                    child: StickersWidget(
                      scale: scale,
                      isSmallHeight: isSmallHeight,
                    ),
                  ),

                  // 3. Foreground content
                  SafeArea(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20.0 * scale),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Top spacing
                          SizedBox(
                            height: (isSmallHeight ? 24.0 : 48.0) * scale,
                          ),

                          // Laptop
                          ExcludeSemantics(
                            child: RepaintBoundary(
                              child: AnimatedBuilder(
                                animation: _mainController,
                                builder: (context, child) {
                                  return SizedBox(
                                    width: laptopWidth,
                                    child: LaptopWidget(
                                      scale: scale,
                                      isSmallHeight: isSmallHeight,
                                      letterPopValues: _letterPops
                                          .map((a) => a.value)
                                          .toList(),
                                      pillsLeftSlide: _pillsLeftSlide.value,
                                      pillsRightSlide: _pillsRightSlide.value,
                                      starPopValue: _starPop.value,
                                      screenFlashOpacity: _screenFlash.value,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),

                          // Spacer
                          const Spacer(),

                          // Bottom section
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Compact Logo
                              ExcludeSemantics(
                                child: LogoCompact(scale: scale),
                              ),
                              SizedBox(height: 6.0 * scale),

                              // Subtitle tagline
                              Text(
                                'kirim dan terima pesan anonim',
                                style: SplashTypography.subtitle(
                                  fontSize:
                                      (isSmallHeight ? 11.5 : 13.0) * scale,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(
                                height: (isSmallHeight ? 8.0 : 12.0) * scale,
                              ),

                              // Fish Progress Bar
                              ExcludeSemantics(
                                child: RepaintBoundary(
                                  child: AnimatedBuilder(
                                    animation: _mainController,
                                    builder: (context, child) {
                                      return FishProgressBar(
                                        scale: scale,
                                        progress: _fishProgress.value,
                                      );
                                    },
                                  ),
                                ),
                              ),
                              SizedBox(
                                height: (isSmallHeight ? 6.0 : 8.0) * scale,
                              ),

                              // Status text
                              Semantics(
                                liveRegion: true,
                                label: _isReady ? 'Siap!' : 'Memuat...',
                                child: Text(
                                  _isReady ? 'Siap!' : 'Memuat...',
                                  style: SplashTypography.statusText(
                                    fontSize:
                                        (isSmallHeight ? 11.0 : 12.0) * scale,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          // Bottom padding
                          SizedBox(
                            height: (isSmallHeight ? 8.0 : 16.0) * scale,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}