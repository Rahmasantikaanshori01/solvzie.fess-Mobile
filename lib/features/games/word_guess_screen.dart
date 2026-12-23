import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';
import 'package:mobile/features/premium/screens/premium_screen.dart';

class _WordTheme {
  final String name;
  final Color color;
  final IconData icon;
  final bool dark;
  final List<String> words;

  const _WordTheme({
    required this.name,
    required this.color,
    required this.icon,
    required this.words,
    this.dark = false,
  });
}

enum _WordStage { themes, countdown, playing, score }

/// "Tebak Kata" game screen from DesignMobileNew/src/WordGuess.tsx.
class WordGuessScreen extends StatefulWidget {
  const WordGuessScreen({super.key});

  @override
  State<WordGuessScreen> createState() => _WordGuessScreenState();
}

class _WordGuessScreenState extends State<WordGuessScreen> {
  static const List<_WordTheme> _themes = [
    _WordTheme(
      name: 'Hewan',
      color: Color(0xFFFFB57D),
      icon: Icons.pets_rounded,
      words: ['Kucing', 'Gajah', 'Jerapah', 'Kupu-kupu', 'Penguin'],
    ),
    _WordTheme(
      name: 'Brands',
      color: Color(0xFF91BAFF),
      icon: Icons.shopping_bag_rounded,
      words: ['Sinar', 'Lentera', 'Bintang', 'Rona', 'Pelangi'],
    ),
    _WordTheme(
      name: 'Musim',
      color: Color(0xFF91E8BE),
      icon: Icons.eco_rounded,
      words: ['Hujan', 'Kemarau', 'Pelangi', 'Payung', 'Mendung'],
    ),
    _WordTheme(
      name: 'Musik',
      color: Color(0xFFCCB6FF),
      icon: Icons.music_note_rounded,
      words: ['Gitar', 'Piano', 'Drum', 'Suling', 'Reff'],
    ),
    _WordTheme(
      name: 'Sports',
      color: Color(0xFFF6A0D4),
      icon: Icons.sports_basketball_rounded,
      words: ['Renang', 'Basket', 'Voli', 'Tenis', 'Lari'],
    ),
    _WordTheme(
      name: 'Makanan',
      color: Color(0xFFFFD166),
      icon: Icons.ramen_dining_rounded,
      words: ['Bakso', 'Sate', 'Rendang', 'Donat', 'Pempek'],
    ),
    _WordTheme(
      name: 'Film',
      color: Color(0xFF573395),
      icon: Icons.movie_rounded,
      dark: true,
      words: ['Kamera', 'Aktor', 'Sutradara', 'Kostum', 'Takarir'],
    ),
    _WordTheme(
      name: 'Tempat',
      color: Color(0xFF9DDBFA),
      icon: Icons.map_rounded,
      words: ['Pantai', 'Terminal', 'Pasar', 'Museum', 'Bandara'],
    ),
    _WordTheme(
      name: 'Profesi',
      color: Color(0xFF75D8A3),
      icon: Icons.work_rounded,
      words: ['Guru', 'Dokter', 'Nelayan', 'Koki', 'Pilot'],
    ),
    _WordTheme(
      name: 'Sekolah',
      color: Color(0xFFF9BFD1),
      icon: Icons.menu_book_rounded,
      words: ['Papan tulis', 'Penggaris', 'Pensil', 'Perpustakaan', 'Seragam'],
    ),
  ];

  _WordStage _stage = _WordStage.themes;
  late _WordTheme _selectedTheme;
  int _countdown = 3;
  int _remainingSeconds = 60;
  int _wordIndex = 0;
  int _correctCount = 0;
  int _skipCount = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startRound(_WordTheme theme) {
    _timer?.cancel();
    setState(() {
      _selectedTheme = theme;
      _stage = _WordStage.countdown;
      _countdown = 3;
      _remainingSeconds = 60;
      _wordIndex = 0;
      _correctCount = 0;
      _skipCount = 0;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_stage == _WordStage.countdown) {
        if (_countdown > 1) {
          setState(() => _countdown--);
        } else {
          setState(() => _stage = _WordStage.playing);
        }
      } else if (_stage == _WordStage.playing) {
        if (_remainingSeconds > 1) {
          setState(() => _remainingSeconds--);
        } else {
          timer.cancel();
          setState(() => _stage = _WordStage.score);
        }
      } else {
        timer.cancel();
      }
    });
  }

  void _answer(bool correct) {
    if (_stage != _WordStage.playing) return;
    setState(() {
      if (correct) {
        _correctCount++;
      } else {
        _skipCount++;
      }
      if (_wordIndex + 1 >= _selectedTheme.words.length) {
        _timer?.cancel();
        _stage = _WordStage.score;
      } else {
        _wordIndex++;
      }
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
                    child: _buildBody(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (_stage) {
      case _WordStage.themes:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF154F65),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: SplashColors.white,
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.arrow_back_rounded,
                      color: SplashColors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'TEBAK KATA',
                  style: TextStyle(
                    fontFamily: SplashTypography.fontFredoka,
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF8DF0BC),
                    shadows: [
                      Shadow(offset: Offset(0, 2), color: Color(0xFF4CC38A)),
                      Shadow(offset: Offset(0, 4), color: Color(0xFF21765F)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Expanded(
              child: GridView.builder(
                physics: const BouncingScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.25,
                ),
                itemCount: _themes.length,
                itemBuilder: (_, i) {
                  final t = _themes[i];
                  final fg = t.dark ? SplashColors.white : SplashColors.ink;
                  return Material(
                    color: t.color,
                    borderRadius: BorderRadius.circular(22),
                    child: InkWell(
                      onTap: () => _startRound(t),
                      borderRadius: BorderRadius.circular(22),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          border:
                              Border.all(color: SplashColors.white, width: 3),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0xFF123F57),
                              offset: Offset(0, 4),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(t.icon, size: 36, color: fg),
                            const SizedBox(height: 8),
                            Text(
                              t.name,
                              style: TextStyle(
                                fontFamily: SplashTypography.fontFredoka,
                                fontSize: 19,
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
        );

      case _WordStage.countdown:
        return Center(
          child: Text(
            '$_countdown',
            style: const TextStyle(
              fontFamily: SplashTypography.fontFredoka,
              fontSize: 120,
              fontWeight: FontWeight.w700,
              color: SplashColors.white,
              shadows: [
                Shadow(offset: Offset(0, 6), color: Color(0xFF123F57)),
              ],
            ),
          ),
        );

      case _WordStage.playing:
        final word = _selectedTheme.words[_wordIndex];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: SplashColors.white,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '0:${_remainingSeconds.toString().padLeft(2, '0')}',
                    style: const TextStyle(
                      fontFamily: SplashTypography.fontSpaceMono,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: SplashColors.ink,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    _timer?.cancel();
                    setState(() => _stage = _WordStage.themes);
                  },
                  icon: const Icon(
                    Icons.close_rounded,
                    color: SplashColors.white,
                    size: 28,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 44),
              decoration: BoxDecoration(
                color: _selectedTheme.color,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: SplashColors.white, width: 4),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0xFF123F57),
                    offset: Offset(0, 6),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Text(
                word,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: SplashTypography.fontFredoka,
                  fontSize: 42,
                  fontWeight: FontWeight.w700,
                  color: _selectedTheme.dark
                      ? SplashColors.white
                      : SplashColors.ink,
                ),
              ),
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _answer(false),
                    icon: const Icon(Icons.skip_next_rounded),
                    label: const Text('Lewati'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD166),
                      foregroundColor: SplashColors.ink,
                      minimumSize: const Size.fromHeight(52),
                      shape: const StadiumBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _answer(true),
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Benar!'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SplashColors.mint,
                      foregroundColor: SplashColors.ink,
                      minimumSize: const Size.fromHeight(52),
                      shape: const StadiumBorder(),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );

      case _WordStage.score:
        return Center(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: SplashColors.white,
              borderRadius: BorderRadius.circular(28),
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
                  'SELESAI!',
                  style: TextStyle(
                    fontFamily: SplashTypography.fontFredoka,
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                    color: SplashColors.ink,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Tema: ${_selectedTheme.name}',
                  style: const TextStyle(
                    fontFamily: SplashTypography.fontInter,
                    fontSize: 14,
                    color: Color(0xFF53436A),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Column(
                      children: [
                        Text(
                          '$_correctCount',
                          style: const TextStyle(
                            fontFamily: SplashTypography.fontFredoka,
                            fontSize: 36,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF087D60),
                          ),
                        ),
                        const Text('Benar'),
                      ],
                    ),
                    Column(
                      children: [
                        Text(
                          '$_skipCount',
                          style: const TextStyle(
                            fontFamily: SplashTypography.fontFredoka,
                            fontSize: 36,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFD85F28),
                          ),
                        ),
                        const Text('Lewati'),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                PremiumPrimaryButton(
                  label: 'Main Lagi',
                  onPressed: () => _startRound(_selectedTheme),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => setState(() => _stage = _WordStage.themes),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF482263),
                    minimumSize: const Size.fromHeight(46),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Pilih Tema Lain'),
                ),
              ],
            ),
          ),
        );
    }
  }
}
