import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';
import 'package:mobile/features/games/truth_or_dare_screen.dart';
import 'package:mobile/features/games/word_guess_screen.dart';
import 'package:mobile/features/premium/screens/premium_screen.dart';
import 'package:mobile/features/premium/state/premium_controller.dart';
import 'package:mobile/features/premium/widgets/premium_locked_dialog.dart';

/// "MAIN YUK!" game hub screen from DesignMobileNew/src/App.tsx (PlayScreen).
class PlayScreen extends StatelessWidget {
  final PremiumController? premiumController;

  const PlayScreen({super.key, this.premiumController});

  @override
  Widget build(BuildContext context) {
    final ctrl = premiumController ?? PremiumController.instance;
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
                  child: ListenableBuilder(
                    listenable: ctrl,
                    builder: (context, _) {
                      final isPremium = ctrl.isPremium;

                      void openPremium() {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PremiumScreen(controller: ctrl),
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
                                        color: SplashColors.white
                                            .withValues(alpha: 0.65),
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
                                        fontSize: 38,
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
                                      horizontal: 8,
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
                              padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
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
                                        fontSize: 21,
                                        height: 1.12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF281940),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    width: 68,
                                    height: 60,
                                    child: Stack(
                                      children: [
                                        Positioned(
                                          left: 4,
                                          bottom: 4,
                                          child: Transform.rotate(
                                            angle: 0.2,
                                            child: const Icon(
                                              Icons.casino_rounded,
                                              size: 46,
                                              color: SplashColors.purple,
                                            ),
                                          ),
                                        ),
                                        const Positioned(
                                          top: 2,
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
                            const SizedBox(height: 20),

                            // Game 1: Truth or Dare
                            _GameCard(
                              title: 'Truth or Dare',
                              description:
                                  'Tantangan jujur atau berani bareng temanmu.',
                              icon: Icons.casino_rounded,
                              iconBg: const Color(0xFFE9DFFF),
                              iconColor: SplashColors.purple,
                              unlocked: isPremium,
                              onTap: () {
                                if (isPremium) {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          const TruthOrDareScreen(),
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
                            const SizedBox(height: 18),

                            // Game 2: Tebak Kata
                            _GameCard(
                              title: 'Tebak Kata',
                              description:
                                  'Tebak kata sambil miringkan HP, seru bareng teman.',
                              icon: Icons.lightbulb_rounded,
                              iconBg: const Color(0xFFFFF1C8),
                              iconColor: const Color(0xFFBD691F),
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

class _GameCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final bool unlocked;
  final VoidCallback onTap;

  const _GameCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.unlocked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Opacity(
          opacity: unlocked ? 1.0 : 0.88,
          child: Material(
            color: SplashColors.white,
            borderRadius: BorderRadius.circular(24),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(24),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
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
                    Row(
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: iconBg,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(icon, size: 38, color: iconColor),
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
                                  fontSize: 25,
                                  height: 1.05,
                                  fontWeight: FontWeight.w700,
                                  color: SplashColors.ink,
                                ),
                              ),
                              const SizedBox(height: 5),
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
                        ? PremiumPrimaryButton(
                            label: 'Main',
                            onPressed: onTap,
                          )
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
