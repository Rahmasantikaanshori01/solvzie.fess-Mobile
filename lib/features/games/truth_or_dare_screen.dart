import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';
import 'package:mobile/features/premium/screens/premium_screen.dart';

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
  final IconData icon;
  final Color color;
  final List<String> truth;
  final List<String> dare;

  const _TodDeck({
    required this.name,
    required this.info,
    required this.icon,
    required this.color,
    required this.truth,
    required this.dare,
  });
}

enum _TodStage { players, deck, spin, turn, prompt, results }

/// Truth or Dare party game from DesignMobileNew/src/TruthOrDare.tsx.
class TruthOrDareScreen extends StatefulWidget {
  const TruthOrDareScreen({super.key});

  @override
  State<TruthOrDareScreen> createState() => _TruthOrDareScreenState();
}

class _TruthOrDareScreenState extends State<TruthOrDareScreen>
    with SingleTickerProviderStateMixin {
  static const List<Color> _shades = [
    Color(0xFFF9A8C4),
    Color(0xFF9DDBFA),
    Color(0xFFFFD166),
    Color(0xFF91E8BE),
    Color(0xFFCCB6FF),
    Color(0xFFFFB57D),
  ];

  static const List<_TodDeck> _decks = [
    _TodDeck(
      name: 'Romantis',
      info: 'Cocok buat couple atau date night.',
      icon: Icons.favorite_rounded,
      color: Color(0xFFF9A8C4),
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
      icon: Icons.sentiment_very_satisfied_rounded,
      color: Color(0xFF91E8BE),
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
      icon: Icons.mood_rounded,
      color: Color(0xFFFFB57D),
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
      icon: Icons.star_rounded,
      color: Color(0xFF6433B0),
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
  int _deckIndex = 0;
  int _winnerIndex = 0;
  int _roundsPlayed = 0;
  bool _isTruth = true;
  String _currentPrompt = '';
  bool _spinning = false;
  double _rotation = 0.0;
  double _startRotation = 0.0;
  double _targetRotation = 0.0;

  late final AnimationController _spinCtrl;
  late final Animation<double> _spinAnim;

  @override
  void initState() {
    super.initState();
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _spinAnim = CurvedAnimation(
      parent: _spinCtrl,
      curve: Curves.easeOutCubic,
    )..addListener(() {
        setState(() {
          _rotation = _startRotation +
              (_targetRotation - _startRotation) * _spinAnim.value;
        });
      });
    _spinCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() {
          _spinning = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    super.dispose();
  }

  void _showAddPlayerSheet() {
    final nameCtrl = TextEditingController();
    int selectedColor = _players.length % _shades.length;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetCtx).bottom,
          ),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                decoration: const BoxDecoration(
                  color: SplashColors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                  border: Border(
                    top: BorderSide(color: SplashColors.magenta, width: 3),
                    left: BorderSide(color: SplashColors.magenta, width: 3),
                    right: BorderSide(color: SplashColors.magenta, width: 3),
                  ),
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
                    const Text(
                      'Tambah pemain',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: SplashTypography.fontFredoka,
                        fontFamilyFallback: SplashTypography.fontFallbackSans,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: SplashColors.ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameCtrl,
                      maxLength: 20,
                      decoration: InputDecoration(
                        hintText: 'Nama panggilan',
                        filled: true,
                        fillColor: const Color(0xFFFBF8FF),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide:
                              const BorderSide(color: Color(0xFFDED0F0)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        for (int i = 0; i < _shades.length; i++)
                          GestureDetector(
                            onTap: () =>
                                setSheetState(() => selectedColor = i),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: _shades[i],
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: selectedColor == i
                                      ? SplashColors.ink
                                      : SplashColors.white,
                                  width: selectedColor == i ? 3 : 2,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    PremiumPrimaryButton(
                      label: 'Tambahkan',
                      onPressed: () {
                        final name = nameCtrl.text.trim();
                        if (name.isEmpty) return;
                        setState(() {
                          _players.add(
                            _TodPlayer(
                              id: _nextId++,
                              name: name,
                              colorIndex: selectedColor,
                            ),
                          );
                        });
                        Navigator.of(sheetCtx).pop();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _spinWheel() {
    if (_spinning || _players.isEmpty) return;
    final rng = math.Random();
    final winner = rng.nextInt(_players.length);
    final step = 2 * math.pi / _players.length;
    final winnerCenterAngle = (winner + 0.5) * step;
    final fullSpins = 4 * 2 * math.pi;

    setState(() {
      _spinning = true;
      _winnerIndex = winner;
      _startRotation = _rotation;
      final baseTarget = _rotation - (_rotation % (2 * math.pi));
      _targetRotation = baseTarget + fullSpins + (2 * math.pi - winnerCenterAngle);
    });
    _spinCtrl.forward(from: 0.0);
  }

  void _pickChoice(bool isTruth) {
    final deck = _decks[_deckIndex];
    final pool = isTruth ? deck.truth : deck.dare;
    final prompt = pool[math.Random().nextInt(pool.length)];
    setState(() {
      _isTruth = isTruth;
      _currentPrompt = prompt;
      _roundsPlayed++;
      _stage = _TodStage.prompt;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compositionWidth = screenWidth > 430.0 ? 430.0 : screenWidth;

    return Scaffold(
      backgroundColor: SplashColors.tealDeep,
      body: Center(
        child: SizedBox(
          width: compositionWidth,
          child: DecoratedBox(
            decoration: const BoxDecoration(color: SplashColors.teal),
            child: Stack(
              children: [
                const Positioned.fill(
                  child: CustomPaint(painter: PremiumGridPainter()),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                    child: _buildStageContent(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(String title, VoidCallback onBack) {
    return Row(
      children: [
        InkWell(
          onTap: onBack,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF154F65),
              shape: BoxShape.circle,
              border: Border.all(
                color: SplashColors.white.withValues(alpha: 0.8),
                width: 2,
              ),
            ),
            child: const Icon(
              Icons.arrow_back_rounded,
              color: SplashColors.white,
              size: 22,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: SplashTypography.fontFredoka,
              fontFamilyFallback: SplashTypography.fontFallbackSans,
              fontSize: 30,
              height: 1.0,
              fontWeight: FontWeight.w700,
              color: Color(0xFF8DF0BC),
              shadows: [
                Shadow(offset: Offset(0, 2), color: Color(0xFF4CC38A)),
                Shadow(offset: Offset(0, 4), color: Color(0xFF21765F)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStageContent() {
    switch (_stage) {
      case _TodStage.players:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader('TRUTH OR DARE', () => Navigator.of(context).pop()),
            const SizedBox(height: 14),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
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
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Pemain',
                      style: TextStyle(
                        fontFamily: SplashTypography.fontFredoka,
                        fontFamilyFallback: SplashTypography.fontFallbackSans,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: SplashColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Minimal 2 pemain untuk mulai memutar roda.',
                      style: TextStyle(
                        fontFamily: SplashTypography.fontInter,
                        fontFamilyFallback: SplashTypography.fontFallbackSans,
                        fontSize: 13,
                        color: Color(0xFF53436A),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView.separated(
                        itemCount: _players.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final p = _players[i];
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFBF8FF),
                              borderRadius: BorderRadius.circular(16),
                              border:
                                  Border.all(color: const Color(0xFFE5DAF8)),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: _shades[p.colorIndex],
                                  child: Text(
                                    p.name.substring(0, 1).toUpperCase(),
                                    style: const TextStyle(
                                      fontFamily: SplashTypography.fontFredoka,
                                      fontWeight: FontWeight.w700,
                                      color: SplashColors.ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    p.name,
                                    style: const TextStyle(
                                      fontFamily: SplashTypography.fontFredoka,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                      color: SplashColors.ink,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    color: Color(0xFF7B6C94),
                                  ),
                                  onPressed: () =>
                                      setState(() => _players.removeAt(i)),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _showAddPlayerSheet,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Tambah Pemain'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF482263),
                        backgroundColor: const Color(0xFFE9DFFF),
                        side: const BorderSide(
                          color: SplashColors.white,
                          width: 2,
                        ),
                        minimumSize: const Size.fromHeight(46),
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            PremiumPrimaryButton(
              label: 'Pilih Kategori',
              trailingIcon: Icons.arrow_forward_rounded,
              onPressed: _players.length >= 2
                  ? () => setState(() => _stage = _TodStage.deck)
                  : null,
            ),
          ],
        );

      case _TodStage.deck:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(
              'PILIH DECK',
              () => setState(() => _stage = _TodStage.players),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: ListView.separated(
                itemCount: _decks.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final d = _decks[i];
                  final selected = i == _deckIndex;
                  return InkWell(
                    onTap: () => setState(() => _deckIndex = i),
                    borderRadius: BorderRadius.circular(22),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color:
                            selected ? const Color(0xFFF3ECFF) : SplashColors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: selected
                              ? const Color(0xFF7C5CFC)
                              : SplashColors.magenta,
                          width: 3,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFF123F57),
                            offset: Offset(0, 4),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: d.color,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(d.icon, color: SplashColors.white),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  d.name,
                                  style: const TextStyle(
                                    fontFamily: SplashTypography.fontFredoka,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w700,
                                    color: SplashColors.ink,
                                  ),
                                ),
                                Text(
                                  d.info,
                                  style: const TextStyle(
                                    fontFamily: SplashTypography.fontInter,
                                    fontSize: 12.5,
                                    color: Color(0xFF53436A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (selected)
                            const Icon(
                              Icons.check_circle_rounded,
                              color: Color(0xFF6433B0),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            PremiumPrimaryButton(
              label: 'Putar Roda!',
              onPressed: () {
                setState(() => _stage = _TodStage.spin);
                _spinWheel();
              },
            ),
          ],
        );

      case _TodStage.spin:
        final winner = _players[_winnerIndex];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(
              'PUTAR RODA',
              () => setState(() => _stage = _TodStage.deck),
            ),
            const Spacer(),
            Center(
              child: SizedBox(
                width: 280,
                height: 280,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Transform.rotate(
                      angle: _rotation,
                      child: CustomPaint(
                        size: const Size(268, 268),
                        painter: _WheelPainter(
                          players: _players,
                          shades: _shades,
                        ),
                      ),
                    ),
                    const Positioned(
                      top: -2,
                      child: Icon(
                        Icons.arrow_drop_down_rounded,
                        size: 46,
                        color: SplashColors.white,
                      ),
                    ),
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: const Color(0xFF6433B0),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: SplashColors.white,
                          width: 3,
                        ),
                      ),
                      child: const Center(
                        child: Text(
                          '?',
                          style: TextStyle(
                            fontFamily: SplashTypography.fontFredoka,
                            fontSize: 28,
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
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: SplashColors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: SplashColors.magenta, width: 2.5),
              ),
              child: Text(
                _spinning
                    ? 'Memutar...'
                    : 'Giliran: ${winner.name.toUpperCase()}!',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: SplashTypography.fontFredoka,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: SplashColors.ink,
                ),
              ),
            ),
            const Spacer(),
            PremiumPrimaryButton(
              label: _spinning ? 'Memutar...' : 'Lanjut Pilih!',
              onPressed: _spinning
                  ? null
                  : () => setState(() => _stage = _TodStage.turn),
            ),
          ],
        );

      case _TodStage.turn:
        final winner = _players[_winnerIndex];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(
              winner.name.toUpperCase(),
              () => setState(() => _stage = _TodStage.spin),
            ),
            const Spacer(),
            const Text(
              'Pilih tantanganmu!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: SplashTypography.fontFredoka,
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: SplashColors.white,
              ),
            ),
            const SizedBox(height: 20),
            _ChoiceCard(
              title: 'TRUTH',
              subtitle: 'Jawab jujur',
              color: const Color(0xFFB4EBF5),
              icon: Icons.lightbulb_rounded,
              onTap: () => _pickChoice(true),
            ),
            const SizedBox(height: 14),
            _ChoiceCard(
              title: 'DARE',
              subtitle: 'Berani lakuin',
              color: const Color(0xFFF9A8C4),
              icon: Icons.local_fire_department_rounded,
              onTap: () => _pickChoice(false),
            ),
            const Spacer(),
          ],
        );

      case _TodStage.prompt:
        final winner = _players[_winnerIndex];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(
              _isTruth ? 'TRUTH' : 'DARE',
              () => setState(() => _stage = _TodStage.turn),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: SplashColors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: SplashColors.magenta, width: 3),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0xFF123F57),
                    offset: Offset(0, 6),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _isTruth
                          ? const Color(0xFFB4EBF5)
                          : const Color(0xFFF9A8C4),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      winner.name.toUpperCase(),
                      style: const TextStyle(
                        fontFamily: SplashTypography.fontFredoka,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: SplashColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _currentPrompt,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: SplashTypography.fontFredoka,
                      fontSize: 24,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                      color: SplashColors.ink,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            PremiumPrimaryButton(
              label: 'Putar Lagi',
              onPressed: () {
                setState(() => _stage = _TodStage.spin);
                _spinWheel();
              },
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => setState(() => _stage = _TodStage.results),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF482263),
                backgroundColor: const Color(0xFFE9DFFF),
                minimumSize: const Size.fromHeight(46),
                shape: const StadiumBorder(),
              ),
              child: const Text('Selesai'),
            ),
          ],
        );

      case _TodStage.results:
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: SplashColors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: SplashColors.magenta, width: 3),
              ),
              child: Column(
                children: [
                  const Text(
                    'SERU BANGET!',
                    style: TextStyle(
                      fontFamily: SplashTypography.fontFredoka,
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: SplashColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Total $_roundsPlayed ronde sudah dimainkan bersama ${_players.length} pemain.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: SplashTypography.fontInter,
                      fontSize: 14,
                      color: Color(0xFF53436A),
                    ),
                  ),
                  const SizedBox(height: 20),
                  PremiumPrimaryButton(
                    label: 'Kembali ke Main Yuk!',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ],
        );
    }
  }
}

class _ChoiceCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  const _ChoiceCard({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
          decoration: BoxDecoration(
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
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 34, color: SplashColors.ink),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: SplashTypography.fontFredoka,
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: SplashColors.ink,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: SplashTypography.fontInter,
                      fontSize: 13,
                      color: SplashColors.ink,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  final List<_TodPlayer> players;
  final List<Color> shades;

  const _WheelPainter({required this.players, required this.shades});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final step = 2 * math.pi / players.length;

    final rimPaint = Paint()..color = const Color(0xFFFFD166);
    canvas.drawCircle(center, size.width / 2, rimPaint);

    for (int i = 0; i < players.length; i++) {
      final startAngle = -math.pi / 2 + i * step;
      final segPaint = Paint()..color = shades[players[i].colorIndex];
      canvas.drawArc(rect, startAngle, step, true, segPaint);

      final borderPaint = Paint()
        ..color = SplashColors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;
      canvas.drawArc(rect, startAngle, step, true, borderPaint);

      final textAngle = startAngle + step / 2;
      final labelOffset = Offset(
        center.dx + math.cos(textAngle) * radius * 0.62,
        center.dy + math.sin(textAngle) * radius * 0.62,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: players[i].name,
          style: const TextStyle(
            fontFamily: SplashTypography.fontFredoka,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: SplashColors.ink,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(labelOffset.dx - tp.width / 2, labelOffset.dy - tp.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WheelPainter oldDelegate) =>
      oldDelegate.players != players;
}
