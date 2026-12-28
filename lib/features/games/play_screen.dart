import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';
import 'package:mobile/features/games/truth_or_dare_screen.dart';
import 'package:mobile/features/games/word_guess_screen.dart';
import 'package:mobile/features/premium/repository/membership_repository.dart';
import 'package:mobile/features/premium/screens/premium_screen.dart';
import 'package:mobile/features/premium/widgets/premium_locked_dialog.dart';

/// "MAIN YUK!" game hub screen from DesignMobileNew/src/App.tsx (PlayScreen).
class PlayScreen extends StatelessWidget {
  final MembershipRepository? membershipRepository;

  const PlayScreen({super.key, this.membershipRepository});

  @override
  Widget build(BuildContext context) {
    final repo = membershipRepository ?? MockMembershipRepository.instance;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compositionWidth = screenWidth > 430.0 ? 430.0 : screenWidth;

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
                  child: ListenableBuilder(
                    listenable: repo,
                    builder: (context, _) {
                      final isPremium = repo.isPremium;

                      void openPremium() {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                PremiumScreen(membershipRepository: repo),
                          ),
                        );
                      }

                      return SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Header
                            Row(
                              children: [
                                InkWell(
                                  onTap: () => Navigator.of(context).pop(),
                                  borderRadius: BorderRadius.circular(999),
                                  child: Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF144C60),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: SplashColors.white.withValues(
                                          alpha: 0.65,
                                        ),
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0xFF103C50),
                                          offset: Offset(0, 3),
                                          blurRadius: 0,
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.arrow_back_rounded,
                                      color: SplashColors.white,
                                      size: 22,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(text: 'M'),
                                          TextSpan(
                                            text: 'A',
                                            style: TextStyle(
                                              color: Color(0xFFF9A8C4),
                                              shadows: [
                                                Shadow(
                                                  offset: Offset(0, 2),
                                                  color: Color(0xFFBE5388),
                                                ),
                                                Shadow(
                                                  offset: Offset(0, 4),
                                                  color: Color(0xFF913467),
                                                ),
                                                Shadow(
                                                  offset: Offset(0, 6),
                                                  color: Color(0xFF154454),
                                                ),
                                              ],
                                            ),
                                          ),
                                          TextSpan(text: 'IN Y'),
                                          TextSpan(
                                            text: 'U',
                                            style: TextStyle(
                                              color: Color(0xFFF9A8C4),
                                              shadows: [
                                                Shadow(
                                                  offset: Offset(0, 2),
                                                  color: Color(0xFFBE5388),
                                                ),
                                                Shadow(
                                                  offset: Offset(0, 4),
                                                  color: Color(0xFF913467),
                                                ),
                                                Shadow(
                                                  offset: Offset(0, 6),
                                                  color: Color(0xFF154454),
                                                ),
                                              ],
                                            ),
                                          ),
                                          TextSpan(text: 'K!'),
                                        ],
                                      ),
                                      style: TextStyle(
                                        fontFamily:
                                            SplashTypography.fontFredoka,
                                        fontFamilyFallback:
                                            SplashTypography.fontFallbackSans,
                                        fontSize: 41,
                                        letterSpacing: -0.5,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF8DF0BC),
                                        shadows: [
                                          Shadow(
                                            offset: Offset(0, 2),
                                            color: Color(0xFF4CC38A),
                                          ),
                                          Shadow(
                                            offset: Offset(0, 4),
                                            color: Color(0xFF21765F),
                                          ),
                                          Shadow(
                                            offset: Offset(0, 6),
                                            color: Color(0xFF154454),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Transform.rotate(
                                  angle: -0.1,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF8C24A0),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: SplashColors.white,
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0xFF52206E),
                                          offset: Offset(0, 2),
                                          blurRadius: 0,
                                        ),
                                      ],
                                    ),
                                    child: const Text(
                                      'GAME',
                                      style: TextStyle(
                                        fontFamily:
                                            SplashTypography.fontSpaceMono,
                                        fontFamilyFallback:
                                            SplashTypography.fontFallbackMono,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: SplashColors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),

                            // Intro Card
                            Container(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                14,
                                14,
                                14,
                              ),
                              decoration: BoxDecoration(
                                color: SplashColors.white,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: SplashColors.magenta,
                                  width: 3,
                                ),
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
                                  const Expanded(
                                    child: Text(
                                      'Main bareng temanmu, cukup satu HP.',
                                      style: TextStyle(
                                        fontFamily:
                                            SplashTypography.fontFredoka,
                                        fontFamilyFallback:
                                            SplashTypography.fontFallbackSans,
                                        fontSize: 22,
                                        height: 1.12,
                                        fontWeight: FontWeight.w600,
                                        color: SplashColors.ink,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    width: 74,
                                    height: 64,
                                    child: Stack(
                                      children: [
                                        Positioned(
                                          left: 4,
                                          bottom: 0,
                                          child: Transform.rotate(
                                            angle: 0.21,
                                            child: const _PlayGameArt(
                                              type: _PlayArtType.dice,
                                              size: 60,
                                            ),
                                          ),
                                        ),
                                        const Positioned(
                                          top: 0,
                                          right: 0,
                                          child: Icon(
                                            Icons.star_rounded,
                                            size: 24,
                                            color: SplashColors.yellow,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Game 1: Truth or Dare
                            _GameCard(
                              title: 'Truth or Dare',
                              description:
                                  'Tantangan jujur atau berani bareng temanmu.',
                              artType: _PlayArtType.dice,
                              iconBg: const Color(0xFFE9DFFF),
                              unlocked: isPremium,
                              onTap: () {
                                if (isPremium) {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const TruthOrDareScreen(),
                                    ),
                                  );
                                } else {
                                  showPremiumLockedDialog(
                                    context,
                                    onViewPremium: openPremium,
                                  );
                                }
                              },
                            ),
                            const SizedBox(height: 16),

                            // Game 2: Tebak Kata
                            _GameCard(
                              title: 'Tebak Kata',
                              description: 'Tebak kata sambil miringkan HP, seru bareng teman.',
                              artType: _PlayArtType.bulb,
                              iconBg: const Color(0xFFFFF1C8),
                              unlocked: isPremium,
                              onTap: () {
                                if (isPremium) {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const WordGuessScreen(),
                                    ),
                                  );
                                } else {
                                  showPremiumLockedDialog(
                                    context,
                                    onViewPremium: openPremium,
                                  );
                                }
                              },
                            ),
                            const SizedBox(height: 20),

                            Text(
                              isPremium
                                  ? 'Pilih game, lalu ajak temanmu main.'
                                  : 'Fitur premium. Buka semua game dengan satu langganan.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: SplashTypography.fontInter,
                                fontFamilyFallback:
                                    SplashTypography.fontFallbackSans,
                                fontSize: 13.5,
                                height: 1.4,
                                color: SplashColors.white,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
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

enum _PlayArtType { dice, bulb }

/// Exact CustomPainter reproduction of PlayGameArt from DesignMobileNew/src/App.tsx.
class _PlayGameArt extends StatelessWidget {
  final _PlayArtType type;
  final double size;

  const _PlayGameArt({required this.type, this.size = 56});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _PlayGameArtPainter(type: type)),
    );
  }
}

class _PlayGameArtPainter extends CustomPainter {
  final _PlayArtType type;

  const _PlayGameArtPainter({required this.type});

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 72.0;
    final sy = size.height / 72.0;
    canvas.save();
    canvas.scale(sx, sy);

    if (type == _PlayArtType.dice) {
      // <g transform="rotate(-14 36 36)">
      canvas.translate(36, 36);
      canvas.rotate(-14 * 3.141592653589793 / 180.0);
      canvas.translate(-36, -36);

      // Back extrusion rect
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(13, 18, 46, 46),
          const Radius.circular(12),
        ),
        Paint()..color = const Color(0xFF5426A1),
      );

      // Front face rect
      final face = RRect.fromRectAndRadius(
        const Rect.fromLTWH(13, 11, 46, 46),
        const Radius.circular(12),
      );
      canvas.drawRRect(face, Paint()..color = const Color(0xFFA855F7));
      canvas.drawRRect(
        face,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      // Highlight arc: M19 27v-4a6 6 0 0 1 6-6h10
      final highlight = Path()
        ..moveTo(19, 27)
        ..lineTo(19, 23)
        ..arcToPoint(const Offset(25, 17), radius: const Radius.circular(6))
        ..lineTo(35, 17);
      canvas.drawPath(
        highlight,
        Paint()
          ..color = const Color(0xFFE9DFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );

      // 5 white pips
      final pipPaint = Paint()..color = Colors.white;
      for (final p in const [
        Offset(26, 24),
        Offset(46, 24),
        Offset(36, 34),
        Offset(26, 44),
        Offset(46, 44),
      ]) {
        canvas.drawCircle(p, 3, pipPaint);
      }
    } else {
      // Base: M28 49h16v9a8 8 0 0 1-16 0Z
      final basePath = Path()
        ..moveTo(28, 49)
        ..lineTo(44, 49)
        ..lineTo(44, 58)
        ..arcToPoint(const Offset(28, 58), radius: const Radius.circular(8))
        ..close();
      canvas.drawPath(basePath, Paint()..color = const Color(0xFFA855F7));
      canvas.drawPath(
        basePath,
        Paint()
          ..color = const Color(0xFF5426A1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      // Base stripes: M28 54h16m-14 5h12
      final stripePaint = Paint()
        ..color = const Color(0xFFE9DFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(28, 54), const Offset(44, 54), stripePaint);
      canvas.drawLine(const Offset(30, 59), const Offset(42, 59), stripePaint);

      // Bulb body: M28 49c0-8-13-9-13-23a21 21 0 1 1 42 0c0 14-13 15-13 23Z
      final bulbPath = Path()
        ..moveTo(28, 49)
        ..cubicTo(28, 41, 15, 40, 15, 26)
        ..arcToPoint(
          const Offset(57, 26),
          radius: const Radius.circular(21),
          largeArc: true,
          clockwise: true,
        )
        ..cubicTo(57, 40, 44, 41, 44, 49)
        ..close();
      canvas.drawPath(bulbPath, Paint()..color = const Color(0xFFFFD25A));
      canvas.drawPath(
        bulbPath,
        Paint()
          ..color = const Color(0xFFBD691F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );

      // Highlight + filament: M22 28c0-8 4-13 10-15m-3 20 7 8 7-8m-7 8v7
      final innerPaint = Paint()
        ..color = const Color(0xFFFFF8DF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final innerArc = Path()
        ..moveTo(22, 28)
        ..cubicTo(22, 20, 26, 15, 32, 13);
      canvas.drawPath(innerArc, innerPaint);

      final filament = Path()
        ..moveTo(29, 33)
        ..lineTo(36, 41)
        ..lineTo(43, 33)
        ..moveTo(36, 41)
        ..lineTo(36, 48);
      canvas.drawPath(filament, innerPaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PlayGameArtPainter oldDelegate) =>
      oldDelegate.type != type;
}

class _GameCard extends StatelessWidget {
  final String title;
  final String description;
  final _PlayArtType artType;
  final Color iconBg;
  final bool unlocked;
  final VoidCallback onTap;

  const _GameCard({
    required this.title,
    required this.description,
    required this.artType,
    required this.iconBg,
    required this.unlocked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Solid background: when locked, matches Figma's bg-white/80 blended over #1B5F78
    // without letting the dark #123F57 boxShadow bleed into the card interior.
    final cardBg = unlocked
        ? SplashColors.white
        : Color.lerp(SplashColors.teal, SplashColors.white, 0.84)!;
    final borderColor = unlocked
        ? SplashColors.magenta
        : Color.lerp(SplashColors.teal, SplashColors.magenta, 0.82)!;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: borderColor, width: 3),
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
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 74,
                          height: 74,
                          decoration: BoxDecoration(
                            color: iconBg,
                            shape: BoxShape.circle,
                          ),
                          child: ClipOval(
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                const Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 0,
                                  height: 6,
                                  child: ColoredBox(color: Color(0x1726124F)),
                                ),
                                Opacity(
                                  opacity: unlocked ? 1.0 : 0.82,
                                  child: _PlayGameArt(type: artType, size: 56),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  fontFamily: SplashTypography.fontFredoka,
                                  fontFamilyFallback:
                                      SplashTypography.fontFallbackSans,
                                  fontSize: 26,
                                  height: 1.0,
                                  fontWeight: FontWeight.w700,
                                  color: SplashColors.ink,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                description,
                                style: const TextStyle(
                                  fontFamily: SplashTypography.fontInter,
                                  fontFamilyFallback:
                                      SplashTypography.fontFallbackSans,
                                  fontSize: 13.5,
                                  height: 1.35,
                                  color: Color(0xFF423456),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    unlocked
                        ? _PlayPrimaryButton(label: 'Main', onPressed: onTap)
                        : Container(
                            width: double.infinity,
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFF695B83),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: SplashColors.white,
                                width: 2,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0xFF49395E),
                                  offset: Offset(0, 4),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.lock_rounded,
                                  size: 16,
                                  color: SplashColors.white,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Main',
                                  style: TextStyle(
                                    fontFamily: SplashTypography.fontFredoka,
                                    fontFamilyFallback:
                                        SplashTypography.fontFallbackSans,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: SplashColors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (!unlocked)
          Positioned(
            top: -12,
            right: 12,
            child: Transform.rotate(
              angle: -0.08,
              child: const PremiumBadge(locked: true),
            ),
          ),
      ],
    );
  }
}

/// Exact reproduction of `.btn-primary` from DesignMobileNew/src/index.css:
/// `background: linear-gradient(110deg, #a855f7, #60a5fa);`
/// `box-shadow: 0 4px 0 #683ea9;`
class _PlayPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _PlayPrimaryButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment(-0.94, -0.34),
            end: Alignment(0.94, 0.34),
            colors: [Color(0xFFA855F7), Color(0xFF60A5FA)],
          ),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: SplashColors.white, width: 2),
          boxShadow: const [
            BoxShadow(
              color: Color(0xFF683EA9),
              offset: Offset(0, 4),
              blurRadius: 0,
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(999),
            child: Center(
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: SplashTypography.fontFredoka,
                  fontFamilyFallback: SplashTypography.fontFallbackSans,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: SplashColors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
