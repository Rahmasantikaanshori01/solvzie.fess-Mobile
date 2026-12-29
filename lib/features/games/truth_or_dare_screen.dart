import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';
import 'package:mobile/core/services/sound_service.dart';
import 'package:mobile/features/games/widgets/game_artwork.dart';
import 'package:mobile/features/premium/screens/premium_screen.dart';
import 'package:mobile/features/splash/widgets/fish_painter.dart';

class _TodPlayer {
  final int id;
  final String name;
  final int colorIndex;

  const _TodPlayer({
    required this.id,
    required this.name,
    required this.colorIndex,
  });
}

class _TodDeck {
  final String name;
  final String info;
  final TodGlyph glyph;
  final Color color;
  final int heat;
  final bool lightIcon;
  final List<String> truth;
  final List<String> dare;

  const _TodDeck({
    required this.name,
    required this.info,
    required this.glyph,
    required this.color,
    required this.heat,
    this.lightIcon = false,
    required this.truth,
    required this.dare,
  });
}

enum _TodStage { players, deck, spin, landed, turn, prompt, results }

/// Truth or Dare party game faithfully ported from
/// `DesignMobileNew/src/TruthOrDare.tsx`.
class TruthOrDareScreen extends StatefulWidget {
  const TruthOrDareScreen({super.key});

  @override
  State<TruthOrDareScreen> createState() => _TruthOrDareScreenState();
}

class _TruthOrDareScreenState extends State<TruthOrDareScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const int _maxPlayers = 6;

  static const List<_TodDeck> _decks = [
    _TodDeck(
      name: 'Romantis',
      info: 'Cocok buat couple atau date night.',
      glyph: TodGlyph.heart,
      color: Color(0xFFF9A8C4),
      heat: 2,
      truth: [
        'Hal kecil apa yang membuatmu merasa dihargai?',
        'Seperti apa jalan-jalan impianmu?',
      ],
      dare: [
        'Berikan pujian tulus kepada teman di sebelahmu.',
        'Buat bentuk hati dengan tangan dan tahan lima detik.',
      ],
    ),
    _TodDeck(
      name: 'Lucu',
      info: 'Absurd, konyol, dan nggak serius.',
      glyph: TodGlyph.laugh,
      color: Color(0xFF91E8BE),
      heat: 1,
      truth: [
        'Hal paling lucu apa yang pernah kamu alami di sekolah?',
        'Kalau tasmu bisa bicara, apa yang akan dia keluhkan?',
      ],
      dare: [
        'Tirukan gaya jalan temanmu selama 10 detik.',
        'Jelaskan cara membuat mi seperti penyiar berita.',
      ],
    ),
    _TodDeck(
      name: 'Humor',
      info: 'Pertanyaan dan tantangan bernuansa humor.',
      glyph: TodGlyph.wink,
      color: Color(0xFFFFB57D),
      heat: 1,
      truth: [
        'Apa lelucon paling receh yang selalu bikin kamu tertawa?',
        'Apa nama panggungmu kalau kamu jadi komedian?',
      ],
      dare: [
        'Buat pantun spontan tentang benda di dekatmu.',
        'Peragakan iklan lucu untuk sepasang kaus kaki.',
      ],
    ),
    _TodDeck(
      name: 'Klasik',
      info: 'Pertanyaan dan tantangan campur aduk, serba acak.',
      glyph: TodGlyph.star,
      color: Color(0xFF6433B0),
      heat: 1,
      lightIcon: true,
      truth: [
        'Kalau bisa belajar satu hobi baru besok, kamu pilih apa?',
        'Apa benda yang selalu kamu bawa saat bepergian?',
      ],
      dare: [
        'Peragakan satu hewan dan minta teman-teman menebaknya.',
        'Sebutkan tiga buah dalam lima detik dengan suara penyiar radio.',
      ],
    ),
  ];

  final List<_TodPlayer> _players = [
    const _TodPlayer(id: 1, name: 'rahma', colorIndex: 0),
    const _TodPlayer(id: 2, name: 'jihan', colorIndex: 1),
  ];
  int _nextId = 3;
  _TodStage _stage = _TodStage.players;
  int _deckIndex = 1;
  int _roundNumber = 1;
  int _winnerIndex = 0;
  bool _isTruth = true;
  final List<({int playerId, bool isTruth})> _log = [];
  final List<int> _hits = [];
  double _rotation = 0.0;
  double _startRotation = 0.0;
  double _targetRotation = 0.0;
  final SoundService _sound = SoundService.instance;
  late bool _muted = _sound.isMuted;
  Timer? _landedTimer;

  late final AnimationController _spinCtrl;
  late final Animation<double> _spinAnim;

  void _syncMutedFromService() {
    if (!mounted) return;
    setState(() => _muted = _sound.isMuted);
  }

  void _stopSpinAudio() {
    _sound.stopLoop();
  }

  void _startSpinAudio() {
    if (_muted) return;
    _sound.startLoop(SoundEffect.spinLoop);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sound.mutedListenable.addListener(_syncMutedFromService);
    _initSound();
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    _spinAnim =
        CurvedAnimation(
          parent: _spinCtrl,
          curve: const Cubic(0.12, 0.65, 0.12, 1.0),
        )..addListener(() {
          setState(() {
            _rotation =
                _startRotation +
                (_targetRotation - _startRotation) * _spinAnim.value;
          });
        });
    _spinCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _stopSpinAudio();
        _sound.play(SoundEffect.spinStop);
        setState(() {
          _hits.add(_players[_winnerIndex].id);
          _stage = _TodStage.landed;
        });
        _landedTimer?.cancel();
        _landedTimer = Timer(const Duration(milliseconds: 1400), () {
          if (mounted && _stage == _TodStage.landed) {
            setState(() => _stage = _TodStage.turn);
          }
        });
      }
    });
  }

  Future<void> _initSound() async {
    await _sound.init();
    _syncMutedFromService();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _sound.stopAll();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sound.mutedListenable.removeListener(_syncMutedFromService);
    _sound.stopAll();
    _landedTimer?.cancel();
    _spinCtrl.dispose();
    super.dispose();
  }

  void _spinWheel(int nextRound) {
    if (_players.isEmpty) return;
    _landedTimer?.cancel();
    final pool = [
      for (var i = 0; i < _players.length; i++)
        if (nextRound == 1 || i != _winnerIndex) i,
    ];
    final next = pool[math.Random().nextInt(pool.length)];
    final step = 2 * math.pi / _players.length;
    final winnerCenterAngle = (next + 0.5) * step;
    final baseTurns = (_rotation / (2 * math.pi)).ceil() * (2 * math.pi);

    setState(() {
      _winnerIndex = next;
      _roundNumber = nextRound;
      _startRotation = _rotation;
      _targetRotation =
          baseTurns + (3 * 2 * math.pi) + (2 * math.pi - winnerCenterAngle);
      _stage = _TodStage.spin;
    });
    _startSpinAudio();
    _spinCtrl.forward(from: 0.0);
  }

  void _showAddPlayerSheet() {
    final nameCtrl = TextEditingController();
    final usedColors = _players.map((p) => p.colorIndex).toSet();
    int selectedColor = -1;
    for (var i = 0; i < kTodShades.length; i++) {
      if (!usedColors.contains(i)) {
        selectedColor = i;
        break;
      }
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0xCC0B4054),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final trimmed = nameCtrl.text.trim();
          final nameTaken = _players.any(
            (p) => p.name.toLowerCase() == trimmed.toLowerCase(),
          );
          final canAdd = trimmed.isNotEmpty && !nameTaken && selectedColor >= 0;

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(sheetCtx).bottom,
            ),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    22 + MediaQuery.paddingOf(sheetCtx).bottom,
                  ),
                  decoration: const BoxDecoration(
                    color: SplashColors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    border: Border(
                      top: BorderSide(color: SplashColors.magenta, width: 3),
                      left: BorderSide(color: SplashColors.magenta, width: 3),
                      right: BorderSide(color: SplashColors.magenta, width: 3),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0xFF123F57),
                        offset: Offset(0, -4),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 6,
                          decoration: BoxDecoration(
                            color: const Color(0xFFD7BFEF),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Tambah pemain',
                              style: TextStyle(
                                fontFamily: SplashTypography.fontFredoka,
                                fontFamilyFallback:
                                    SplashTypography.fontFallbackSans,
                                fontSize: 28,
                                height: 1.1,
                                fontWeight: FontWeight.w700,
                                color: SplashColors.ink,
                              ),
                            ),
                          ),
                          GameRoundButton(
                            icon: Icons.close_rounded,
                            backgroundColor: const Color(0xFF6433B0),
                            tooltip: 'Tutup tambah pemain',
                            onTap: () => Navigator.of(sheetCtx).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Nama pemain',
                        style: TextStyle(
                          fontFamily: SplashTypography.fontInter,
                          fontFamilyFallback: SplashTypography.fontFallbackSans,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: SplashColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: nameCtrl,
                        autofocus: true,
                        maxLength: 20,
                        onChanged: (_) => setSheetState(() {}),
                        style: const TextStyle(
                          fontFamily: SplashTypography.fontFredoka,
                          fontFamilyFallback: SplashTypography.fontFallbackSans,
                          fontSize: 16,
                          color: SplashColors.ink,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Nama pemain',
                          counterText: '',
                          filled: true,
                          fillColor: const Color(0xFFFBF8FF),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: Color(0xFFD7BFEF),
                              width: 2,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: Color(0xFF7C5CFC),
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                      if (nameTaken) ...[
                        const SizedBox(height: 6),
                        const Text(
                          'Nama ini sudah dipakai.',
                          style: TextStyle(
                            fontFamily: SplashTypography.fontInter,
                            fontSize: 13,
                            color: Color(0xFF8C2457),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      const Text(
                        'Warna avatar',
                        style: TextStyle(
                          fontFamily: SplashTypography.fontInter,
                          fontFamilyFallback: SplashTypography.fontFallbackSans,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: SplashColors.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (var i = 0; i < kTodShades.length; i++)
                            Opacity(
                              opacity: usedColors.contains(i) ? 0.4 : 1.0,
                              child: GestureDetector(
                                onTap: usedColors.contains(i)
                                    ? null
                                    : () => setSheetState(
                                        () => selectedColor = i,
                                      ),
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: selectedColor == i
                                          ? const Color(0xFF6433B0)
                                          : Colors.transparent,
                                      width: 2.5,
                                    ),
                                  ),
                                  child: TodPlayerFace(colorIndex: i, size: 38),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      GameActionButton(
                        label: 'Tambah',
                        leadingIcon: Icons.add_rounded,
                        onPressed: canAdd
                            ? () {
                                _sound.play(SoundEffect.tap);
                                _sound.play(SoundEffect.pop);
                                setState(() {
                                  _players.add(
                                    _TodPlayer(
                                      id: _nextId++,
                                      name: trimmed,
                                      colorIndex: selectedColor,
                                    ),
                                  );
                                });
                                Navigator.of(sheetCtx).pop();
                              }
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _confirmFinish() {
    _sound.stopAll();
    showDialog<void>(
      context: context,
      barrierColor: const Color(0xCC0B4054),
      builder: (dialogCtx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 350),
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
                  'Selesaikan permainan?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: SplashTypography.fontFredoka,
                    fontFamilyFallback: SplashTypography.fontFallbackSans,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: SplashColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Skor dan ronde akan dihitung sampai sekarang.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: SplashTypography.fontInter,
                    fontFamilyFallback: SplashTypography.fontFallbackSans,
                    fontSize: 13.5,
                    color: Color(0xFF53436A),
                  ),
                ),
                const SizedBox(height: 18),
                GameActionButton(
                  label: 'Lanjut main',
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                ),
                const SizedBox(height: 10),
                GameActionButton(
                  label: 'Selesai',
                  variant: GameButtonVariant.outline,
                  onPressed: () {
                    Navigator.of(dialogCtx).pop();
                    _sound.stopAll();
                    _sound.play(SoundEffect.gameOver);
                    setState(() => _stage = _TodStage.results);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _replay() {
    _sound.play(SoundEffect.tap);
    setState(() {
      _stage = _TodStage.players;
      _log.clear();
      _hits.clear();
      _rotation = 0;
      _startRotation = 0;
      _targetRotation = 0;
      _winnerIndex = 0;
      _roundNumber = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compositionWidth = screenWidth > 430.0 ? 430.0 : screenWidth;
    final setup = _stage == _TodStage.players || _stage == _TodStage.deck;
    final hasFooter =
        setup || _stage == _TodStage.prompt || _stage == _TodStage.results;

    return Scaffold(
      backgroundColor: SplashColors.tealDeep,
      body: Center(
        child: SizedBox(
          width: compositionWidth,
          height: double.infinity,
          child: DecoratedBox(
            decoration: const BoxDecoration(color: Color(0xFF1B5F78)),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const Positioned.fill(
                  child: CustomPaint(painter: PremiumGridPainter()),
                ),
                SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      if (_stage != _TodStage.results)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                          child: Row(
                            children: [
                              GameRoundButton(
                                icon: setup
                                    ? Icons.arrow_back_rounded
                                    : Icons.close_rounded,
                                tooltip: setup
                                    ? 'Kembali'
                                    : 'Selesaikan permainan',
                                onTap: () {
                                  if (_stage == _TodStage.players) {
                                    _stopSpinAudio();
                                    Navigator.of(context).pop();
                                  } else if (_stage == _TodStage.deck) {
                                    setState(() => _stage = _TodStage.players);
                                  } else {
                                    _confirmFinish();
                                  }
                                },
                              ),
                              Expanded(
                                child: Center(
                                  child: GameSlantedPill(
                                    label: setup
                                        ? 'TRUTH OR DARE'
                                        : 'RONDE $_roundNumber',
                                  ),
                                ),
                              ),
                              if (!setup)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    TodSoundBars(
                                      active:
                                          _stage == _TodStage.spin && !_muted,
                                    ),
                                    if (_stage == _TodStage.spin && !_muted)
                                      const SizedBox(width: 6),
                                    GameRoundButton(
                                      icon: _muted
                                          ? Icons.volume_off_rounded
                                          : Icons.volume_up_rounded,
                                      tooltip: 'Senyapkan suara',
                                      onTap: () {
                                        final nextMuted = !_muted;
                                        setState(() => _muted = nextMuted);
                                        _sound.setMuted(nextMuted);
                                      },
                                    ),
                                  ],
                                )
                              else
                                const SizedBox(width: 44),
                            ],
                          ),
                        ),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) =>
                              SingleChildScrollView(
                                physics: const BouncingScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  16,
                                  20,
                                ),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: math.max(
                                      0,
                                      constraints.maxHeight - 32,
                                    ),
                                  ),
                                  child: _buildStageBody(),
                                ),
                              ),
                        ),
                      ),
                      if (hasFooter)
                        Container(
                          padding: EdgeInsets.fromLTRB(
                            16,
                            12,
                            16,
                            18 + MediaQuery.paddingOf(context).bottom,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF154F65),
                            border: Border(
                              top: BorderSide(
                                color: SplashColors.white.withValues(
                                  alpha: 0.25,
                                ),
                              ),
                            ),
                          ),
                          child: _buildFooter(),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    switch (_stage) {
      case _TodStage.players:
        return GameActionButton(
          label: 'Lanjut',
          trailingIcon: Icons.chevron_right_rounded,
          onPressed: _players.length >= 2
              ? () {
                  _sound.play(SoundEffect.tap);
                  setState(() => _stage = _TodStage.deck);
                }
              : null,
        );
      case _TodStage.deck:
        return GameActionButton(
          label: 'Lanjut',
          trailingIcon: Icons.chevron_right_rounded,
          onPressed: () {
            _sound.play(SoundEffect.tap);
            _spinWheel(1);
          },
        );
      case _TodStage.prompt:
        return GameActionButton(
          label: 'Lanjut',
          variant: GameButtonVariant.yellow,
          leadingIcon: Icons.check_rounded,
          onPressed: () {
            _sound.play(SoundEffect.tap);
            _log.add((playerId: _players[_winnerIndex].id, isTruth: _isTruth));
            _spinWheel(_roundNumber + 1);
          },
        );
      case _TodStage.results:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GameActionButton(
              label: 'MAIN LAGI',
              variant: GameButtonVariant.yellow,
              leadingIcon: Icons.refresh_rounded,
              onPressed: _replay,
            ),
            const SizedBox(height: 10),
            GameActionButton(
              label: 'KEMBALI KE BERANDA',
              variant: GameButtonVariant.outline,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildStageBody() {
    switch (_stage) {
      case _TodStage.players:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                const Padding(
                  padding: EdgeInsets.only(right: 34),
                  child: Game3DHeading(
                    fontSize: 42,
                    span: TextSpan(
                      children: [
                        TextSpan(text: 'SI'),
                        TextSpan(text: 'A', style: Game3DHeading.pinkSpanStyle),
                        TextSpan(text: 'PA AJA\nYANG MA'),
                        TextSpan(text: 'I', style: Game3DHeading.pinkSpanStyle),
                        TextSpan(text: 'N?'),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  right: 2,
                  bottom: 0,
                  child: Transform.rotate(
                    angle: 0.21,
                    child: const Icon(
                      Icons.star_rounded,
                      size: 32,
                      color: SplashColors.yellow,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Minimal 2 orang. Makin rame makin seru.',
              style: TextStyle(
                fontFamily: SplashTypography.fontInter,
                fontFamilyFallback: SplashTypography.fontFallbackSans,
                fontSize: 14,
                height: 1.4,
                color: SplashColors.white,
              ),
            ),
            const SizedBox(height: 18),
            if (_players.isEmpty)
              Container(
                constraints: const BoxConstraints(minHeight: 96),
                margin: const EdgeInsets.only(bottom: 12),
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
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.casino_outlined,
                      color: Color(0xFF6433B0),
                      size: 24,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Belum ada pemain.',
                      style: TextStyle(
                        fontFamily: SplashTypography.fontFredoka,
                        fontFamilyFallback: SplashTypography.fontFallbackSans,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: SplashColors.ink,
                      ),
                    ),
                  ],
                ),
              )
            else
              for (var i = 0; i < _players.length; i++) ...[
                _PlayerCard(
                  player: _players[i],
                  onDelete: () {
                    _sound.play(SoundEffect.pop);
                    setState(() => _players.removeAt(i));
                  },
                ),
                const SizedBox(height: 12),
              ],
            GameActionButton(
              label: 'TAMBAH PEMAIN',
              variant: GameButtonVariant.yellow,
              leadingIcon: Icons.add_rounded,
              onPressed: _players.length >= _maxPlayers
                  ? null
                  : () {
                      _sound.play(SoundEffect.tap);
                      _showAddPlayerSheet();
                    },
            ),
            if (_players.length >= _maxPlayers) ...[
              const SizedBox(height: 10),
              const Text(
                'Maksimal 6 pemain.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: SplashTypography.fontInter,
                  fontSize: 13.5,
                  color: SplashColors.white,
                ),
              ),
            ],
            const SizedBox(height: 30),
            Center(
              child: Transform.rotate(
                angle: -0.1,
                child: const SizedBox(
                  width: 64,
                  height: 38,
                  child: CustomPaint(painter: FishPainter()),
                ),
              ),
            ),
          ],
        );

      case _TodStage.deck:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Game3DHeading(
              fontSize: 42,
              span: TextSpan(text: 'PILIH TEMA'),
            ),
            const SizedBox(height: 12),
            const Text(
              'Mau main yang aman, atau langsung pedas?',
              style: TextStyle(
                fontFamily: SplashTypography.fontInter,
                fontFamilyFallback: SplashTypography.fontFallbackSans,
                fontSize: 14,
                color: SplashColors.white,
              ),
            ),
            const SizedBox(height: 18),
            for (var i = 0; i < _decks.length; i++) ...[
              _DeckCard(
                deck: _decks[i],
                selected: i == _deckIndex,
                onTap: () => setState(() => _deckIndex = i),
              ),
              if (i < _decks.length - 1) const SizedBox(height: 12),
            ],
            const SizedBox(height: 12),
            const Text(
              'Pratinjau ini berisi beberapa soal contoh per tema.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: SplashTypography.fontInter,
                fontSize: 13,
                color: SplashColors.white,
              ),
            ),
          ],
        );

      case _TodStage.spin:
      case _TodStage.landed:
        final winner = _players[_winnerIndex];
        final landed = _stage == _TodStage.landed;
        return IntrinsicHeight(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Game3DHeading(
                  fontSize: 38,
                  textAlign: TextAlign.center,
                  span: TextSpan(text: 'SIAPA YANG KENA?'),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: SizedBox(
                  width: 316,
                  height: 316,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Transform.rotate(
                        angle: _rotation,
                        child: CustomPaint(
                          size: const Size(304, 304),
                          painter: _WheelPainter(
                            players: _players,
                            landed: landed,
                            winnerIndex: _winnerIndex,
                          ),
                        ),
                      ),
                      const Positioned(
                        top: -2,
                        child: CustomPaint(
                          size: Size(30, 34),
                          painter: _WheelPointerPainter(),
                        ),
                      ),
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: const Color(0xFF6433B0),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: SplashColors.white,
                            width: 4,
                          ),
                        ),
                        child: const Center(
                          child: Text(
                            '?',
                            style: TextStyle(
                              fontFamily: SplashTypography.fontFredoka,
                              fontSize: 30,
                              fontWeight: FontWeight.w700,
                              color: SplashColors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF782CA2),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: SplashColors.white, width: 2),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFF482263),
                        offset: Offset(0, 3),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Color(0xFFF9A8C4),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        landed ? winner.name : 'SPINNING...',
                        style: const TextStyle(
                          fontFamily: SplashTypography.fontSpaceMono,
                          fontFamilyFallback: SplashTypography.fontFallbackMono,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: SplashColors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );

      case _TodStage.turn:
        final winner = _players[_winnerIndex];
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0x2E74E8BC),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: const Color(0x558DF0BC), blurRadius: 34),
                ],
              ),
              child: TodPlayerFace(colorIndex: winner.colorIndex, size: 106),
            ),
            const SizedBox(height: 18),
            const GameSlantedPill(label: 'GILIRAN KAMU'),
            const SizedBox(height: 12),
            Game3DHeading(
              fontSize: 40,
              textAlign: TextAlign.center,
              span: TextSpan(text: winner.name.toUpperCase()),
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: Transform.rotate(
                    angle: -0.07,
                    child: _ChoiceCard(
                      title: 'TRUTH',
                      subtitle: 'Jawab jujur',
                      color: const Color(0xFFB4EBF5),
                      glyph: TodGlyph.bulb,
                      onTap: () {
                        _sound.play(SoundEffect.cardFlip);
                        setState(() {
                          _isTruth = true;
                          _stage = _TodStage.prompt;
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Transform.rotate(
                    angle: 0.07,
                    child: _ChoiceCard(
                      title: 'DARE',
                      subtitle: 'Berani lakuin',
                      color: const Color(0xFFF9A8C4),
                      glyph: TodGlyph.fire,
                      onTap: () {
                        _sound.play(SoundEffect.cardFlip);
                        setState(() {
                          _isTruth = false;
                          _stage = _TodStage.prompt;
                        });
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            const Text(
              'Ketuk salah satu kartu buat buka.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: SplashTypography.fontInter,
                fontSize: 13.5,
                color: SplashColors.white,
              ),
            ),
          ],
        );

      case _TodStage.prompt:
        final winner = _players[_winnerIndex];
        final deck = _decks[_deckIndex];
        final pool = _isTruth ? deck.truth : deck.dare;
        final usedCount = _log.where((e) => e.isTruth == _isTruth).length;
        final promptText = pool[usedCount % pool.length];
        final cardColor = _isTruth
            ? const Color(0xFFB4EBF5)
            : const Color(0xFFF9A8C4);

        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(4, 4, 16, 4),
              decoration: BoxDecoration(
                color: SplashColors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: SplashColors.magenta, width: 2),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TodPlayerFace(colorIndex: winner.colorIndex, size: 32),
                  const SizedBox(width: 8),
                  Text(
                    winner.name,
                    style: const TextStyle(
                      fontFamily: SplashTypography.fontFredoka,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: SplashColors.ink,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: AspectRatio(
                aspectRatio: 0.96,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Transform.rotate(
                      angle: -0.085,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: SplashColors.purple,
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                    ),
                    Transform.rotate(
                      angle: 0.085,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: SplashColors.yellow,
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: SplashColors.white, width: 3),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFF123F57),
                            offset: Offset(0, 5),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              TodArtIcon(
                                glyph: _isTruth ? TodGlyph.bulb : TodGlyph.fire,
                                size: 26,
                                color: const Color(0xFF5426A1),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _isTruth ? 'TRUTH' : 'DARE',
                                style: const TextStyle(
                                  fontFamily: SplashTypography.fontFredoka,
                                  fontSize: 27,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF5426A1),
                                ),
                              ),
                            ],
                          ),
                          Expanded(
                            child: Center(
                              child: Text(
                                promptText,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontFamily: SplashTypography.fontFredoka,
                                  fontSize: 27,
                                  height: 1.22,
                                  fontWeight: FontWeight.w600,
                                  color: SplashColors.ink,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        );

      case _TodStage.results:
        final truthCount = _log.where((e) => e.isTruth).length;
        final dareCount = _log.length - truthCount;
        int dareFor(int id) =>
            _log.where((e) => e.playerId == id && !e.isTruth).length;
        int hitsFor(int id) => _hits.where((h) => h == id).length;

        final bravest = _players.reduce(
          (a, b) => dareFor(b.id) > dareFor(a.id) ? b : a,
        );
        final mostHit = _players.reduce(
          (a, b) => hitsFor(b.id) > hitsFor(a.id) ? b : a,
        );

        return Padding(
          padding: const EdgeInsets.only(top: 32),
          child: Column(
            children: [
              Text(
                '${_log.length} RONDE',
                style: const TextStyle(
                  fontFamily: SplashTypography.fontSpaceMono,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: Color(0xFFFFE2A5),
                ),
              ),
              const SizedBox(height: 10),
              const Game3DHeading(
                fontSize: 44,
                textAlign: TextAlign.center,
                span: TextSpan(text: 'GAME OVER!'),
              ),
              const SizedBox(height: 26),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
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
                    _AwardRow(
                      label: 'PALING BERANI',
                      player: bravest,
                      score: dareFor(bravest.id),
                      suffix: ' DARE',
                    ),
                    const Divider(height: 1, color: Color(0xFFEADFF5)),
                    _AwardRow(
                      label: 'PALING SERING KENA',
                      player: mostHit,
                      score: hitsFor(mostHit.id),
                      suffix: 'X',
                    ),
                    const Divider(height: 1, color: Color(0xFFEADFF5)),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Truth $truthCount',
                                style: const TextStyle(
                                  fontFamily: SplashTypography.fontInter,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF185676),
                                ),
                              ),
                              Text(
                                'Dare $dareCount',
                                style: const TextStyle(
                                  fontFamily: SplashTypography.fontInter,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF8C2457),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              height: 12,
                              color: const Color(0xFFE9E0F6),
                              child: _log.isNotEmpty
                                  ? Row(
                                      children: [
                                        if (truthCount > 0)
                                          Expanded(
                                            flex: truthCount,
                                            child: const ColoredBox(
                                              color: Color(0xFF8ADCF1),
                                            ),
                                          ),
                                        if (dareCount > 0)
                                          Expanded(
                                            flex: dareCount,
                                            child: const ColoredBox(
                                              color: Color(0xFFF9A8C4),
                                            ),
                                          ),
                                      ],
                                    )
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
    }
  }
}

class _PlayerCard extends StatelessWidget {
  final _TodPlayer player;
  final VoidCallback onDelete;

  const _PlayerCard({required this.player, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 68),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
      child: Row(
        children: [
          TodPlayerFace(colorIndex: player.colorIndex, size: 48),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              player.name,
              style: const TextStyle(
                fontFamily: SplashTypography.fontFredoka,
                fontFamilyFallback: SplashTypography.fontFallbackSans,
                fontSize: 23,
                height: 1.1,
                fontWeight: FontWeight.w700,
                color: SplashColors.ink,
              ),
            ),
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFEFE5FC),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFDBC9F5)),
            ),
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onDelete,
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xFF5426A1),
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeckCard extends StatelessWidget {
  final _TodDeck deck;
  final bool selected;
  final VoidCallback onTap;

  const _DeckCard({
    required this.deck,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: SplashColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: selected ? const Color(0xFF7C5CFC) : SplashColors.magenta,
          width: 3,
        ),
        boxShadow: [
          if (selected)
            const BoxShadow(
              color: Color(0xFFDBC7FF),
              spreadRadius: 2,
              blurRadius: 0,
            ),
          const BoxShadow(
            color: Color(0xFF123F57),
            offset: Offset(0, 5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(21),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(21),
          child: Container(
            constraints: const BoxConstraints(minHeight: 92),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: deck.color,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 4,
                          child: ColoredBox(color: Color(0x33422952)),
                        ),
                        TodArtIcon(
                          glyph: deck.glyph,
                          size: 30,
                          color: deck.lightIcon
                              ? Colors.white
                              : SplashColors.ink,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        deck.name,
                        style: const TextStyle(
                          fontFamily: SplashTypography.fontFredoka,
                          fontSize: 21,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          color: SplashColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        deck.info,
                        style: const TextStyle(
                          fontFamily: SplashTypography.fontInter,
                          fontSize: 13.5,
                          height: 1.3,
                          color: Color(0xFF53436A),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFE5FC),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              '400 soal',
                              style: TextStyle(
                                fontFamily: SplashTypography.fontSpaceMono,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: SplashColors.ink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          for (var h = 0; h < deck.heat; h++)
                            const Padding(
                              padding: EdgeInsets.only(right: 2),
                              child: TodArtIcon(
                                glyph: TodGlyph.fire,
                                size: 13,
                                color: Color(0xFF923564),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected
                        ? const Color(0xFF6433B0)
                        : Colors.transparent,
                    border: Border.all(
                      color: selected
                          ? const Color(0xFF6433B0)
                          : const Color(0xFFA88EC4),
                      width: 2,
                    ),
                  ),
                  child: selected
                      ? const Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: Colors.white,
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AwardRow extends StatelessWidget {
  final String label;
  final _TodPlayer player;
  final int score;
  final String suffix;

  const _AwardRow({
    required this.label,
    required this.player,
    required this.score,
    required this.suffix,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          TodPlayerFace(colorIndex: player.colorIndex, size: 44),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontFamily: SplashTypography.fontSpaceMono,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF5426A1),
                  ),
                ),
                Text(
                  score > 0 ? player.name : 'Belum ada',
                  style: const TextStyle(
                    fontFamily: SplashTypography.fontFredoka,
                    fontSize: 21,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                    color: SplashColors.ink,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '$score$suffix',
            style: const TextStyle(
              fontFamily: SplashTypography.fontFredoka,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF8C2457),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color color;
  final TodGlyph glyph;
  final VoidCallback onTap;

  const _ChoiceCard({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.glyph,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 182),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SplashColors.white, width: 3),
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
        borderRadius: BorderRadius.circular(21),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(21),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 18),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.65),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: TodArtIcon(
                      glyph: glyph,
                      size: 27,
                      color: const Color(0xFF5426A1),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: SplashTypography.fontFredoka,
                    fontSize: 28,
                    height: 1.0,
                    fontWeight: FontWeight.w700,
                    color: SplashColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontFamily: SplashTypography.fontInter,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: SplashColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WheelPointerPainter extends CustomPainter {
  const _WheelPointerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF6433B0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _WheelPointerPainter oldDelegate) => false;
}

class _WheelPainter extends CustomPainter {
  final List<_TodPlayer> players;
  final bool landed;
  final int winnerIndex;

  const _WheelPainter({
    required this.players,
    required this.landed,
    required this.winnerIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = size.width / 2;
    final innerR = outerR * 0.84;
    final rect = Rect.fromCircle(center: center, radius: innerR);
    final step = 2 * math.pi / players.length;

    // Outer gold bevel rim
    canvas.drawCircle(center, outerR, Paint()..color = const Color(0xFFD78C25));
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..color = const Color(0xFFFFF3B2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );
    canvas.drawCircle(
      center,
      outerR * 0.96,
      Paint()..color = const Color(0xFFFFD166),
    );

    // 24 rim lights
    for (var i = 0; i < 24; i++) {
      final a = i * (2 * math.pi / 24) - math.pi / 2;
      final p = Offset(
        center.dx + math.cos(a) * (outerR * 0.91),
        center.dy + math.sin(a) * (outerR * 0.91),
      );
      canvas.drawCircle(
        p,
        4,
        Paint()
          ..color = i.isOdd ? const Color(0xFFFFF7DA) : const Color(0xFFDE963D),
      );
    }

    // Player segments with TodPlayerFace inside each
    for (var i = 0; i < players.length; i++) {
      final start = -math.pi / 2 + i * step;
      canvas.drawArc(
        rect,
        start,
        step,
        true,
        Paint()..color = kTodShades[players[i].colorIndex % kTodShades.length],
      );
      canvas.drawArc(
        rect,
        start,
        step,
        true,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = landed && i == winnerIndex ? 4 : 2,
      );

      final midAngle = start + step / 2;
      final faceCenter = Offset(
        center.dx + math.cos(midAngle) * (innerR * 0.65),
        center.dy + math.sin(midAngle) * (innerR * 0.65),
      );
      canvas.save();
      canvas.translate(faceCenter.dx, faceCenter.dy);
      canvas.scale(0.76, 0.76);
      canvas.translate(-30, -30);
      TodPlayerFacePainter.paintAtOrigin(canvas, players[i].colorIndex);
      canvas.restore();

      if (landed && i != winnerIndex) {
        canvas.drawArc(
          rect,
          start,
          step,
          true,
          Paint()..color = const Color(0xFF1E1B3A).withValues(alpha: 0.54),
        );
      }
    }

    canvas.drawCircle(
      center,
      innerR,
      Paint()
        ..color = const Color(0xFFFFF3B2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant _WheelPainter oldDelegate) =>
      oldDelegate.players != players ||
      oldDelegate.landed != landed ||
      oldDelegate.winnerIndex != winnerIndex;
}
