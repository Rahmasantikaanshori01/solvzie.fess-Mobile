import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';
import 'package:mobile/features/ngl_create/models/ngl_draft.dart';
import 'package:mobile/features/ngl_create/models/pattern_templates.dart';
import 'package:mobile/features/ngl_create/state/ngl_create_controller.dart';
import 'package:mobile/features/ngl_create/widgets/pattern_background.dart';
import 'package:mobile/features/premium/screens/premium_screen.dart';
import 'package:mobile/features/premium/widgets/premium_locked_dialog.dart';

/// "Template Eksklusif" card placed in [TemaScreen] below [ColorChoices] and
/// above [PositionSegmented].
///
/// Renders a 3x3 grid of 9:16 thumbnails drawn directly with
/// [PatternBackground] (no separate raster assets).
class ExclusiveTemplatesCard extends StatelessWidget {
  final NglCreateController controller;

  const ExclusiveTemplatesCard({
    super.key,
    required this.controller,
  });

  void _openPremium(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PremiumScreen(
          membershipRepository: controller.resolvedMembershipRepository,
        ),
      ),
    );
  }

  void _onTileTap(
    BuildContext context,
    PatternTemplateMeta meta, {
    required bool isUserPremium,
    required bool isAlreadySelected,
  }) {
    final isLocked = meta.isPremium && !isUserPremium && !isAlreadySelected;
    if (isLocked) {
      showPremiumLockedDialog(
        context,
        description:
            'Template "${meta.name}" khusus pengguna premium. Buka semua template eksklusif sekarang.',
        onViewPremium: () => _openPremium(context),
      );
      return;
    }
    controller.selectPattern(meta.template);
  }

  @override
  Widget build(BuildContext context) {
    final membershipRepo = controller.resolvedMembershipRepository;

    return ListenableBuilder(
      listenable: Listenable.merge([controller, membershipRepo]),
      builder: (context, _) {
        final isUserPremium = membershipRepo.isPremium;
        final isPatternMode =
            controller.draftBackgroundType == BackgroundType.pattern;
        final selectedTemplate =
            isPatternMode ? controller.patternTemplate : null;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: SplashColors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: SplashColors.magenta,
              width: 2.5,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x60541C68),
                offset: Offset(0, 5),
                blurRadius: 0,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: "Template Eksklusif" + badge + "Latar tambahan selain gradasi"
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'Template Eksklusif',
                          style: TextStyle(
                            fontFamily: SplashTypography.fontFredoka,
                            fontFamilyFallback:
                                SplashTypography.fontFallbackSans,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: SplashColors.ink,
                          ),
                        ),
                        if (isUserPremium)
                          Container(
                            width: 18,
                            height: 18,
                            decoration: const BoxDecoration(
                              color: Color(0xFFD3F7E6),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              size: 13,
                              color: Color(0xFF136047),
                            ),
                          )
                        else
                          Transform.rotate(
                            angle: -0.06,
                            child: const PremiumBadge(locked: false),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Latar tambahan selain gradasi',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontFamily: SplashTypography.fontFredoka,
                        fontFamilyFallback: SplashTypography.fontFallbackSans,
                        fontSize: 9.5,
                        color: SplashColors.ink.withValues(alpha: 0.55),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // 3x3 grid of 9:16 portrait thumbnails
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                itemCount: kPatternTemplates.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 9 / 16,
                ),
                itemBuilder: (context, index) {
                  final meta = kPatternTemplates[index];
                  final isSelected = selectedTemplate == meta.template;
                  final isLocked = meta.isPremium && !isUserPremium && !isSelected;

                  return _PatternThumbnailTile(
                    key: ValueKey('pattern-tile-${meta.apiKey}'),
                    meta: meta,
                    isSelected: isSelected,
                    isLocked: isLocked,
                    onTap: () => _onTileTap(
                      context,
                      meta,
                      isUserPremium: isUserPremium,
                      isAlreadySelected: isSelected,
                    ),
                  );
                },
              ),

              if (!isUserPremium) ...[
                const SizedBox(height: 10),
                Text(
                  'Buka semua template dengan Premium.',
                  style: TextStyle(
                    fontFamily: SplashTypography.fontInter,
                    fontFamilyFallback: SplashTypography.fontFallbackSans,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: SplashColors.ink.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _PatternThumbnailTile extends StatelessWidget {
  static const Color _selectedPurple = Color(0xFF7C5CFC);

  final PatternTemplateMeta meta;
  final bool isSelected;
  final bool isLocked;
  final VoidCallback onTap;

  const _PatternThumbnailTile({
    super.key,
    required this.meta,
    required this.isSelected,
    required this.isLocked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    final innerRadius = BorderRadius.circular(isSelected ? 11 : 12.5);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: isSelected
                ? _selectedPurple
                : SplashColors.ink.withValues(alpha: 0.14),
            width: isSelected ? 3.0 : 1.2,
          ),
          boxShadow: isSelected
              ? const [
                  BoxShadow(
                    color: Color(0x557C5CFC),
                    offset: Offset(0, 3),
                    blurRadius: 6,
                  ),
                ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: innerRadius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Opacity(
                opacity: isLocked ? 0.70 : 1.0,
                child: PatternBackground(template: meta.template),
              ),

              // Very subtle bottom gradient scrim so white template name stays legible
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 44,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Color(0x66000000),
                      ],
                    ),
                  ),
                ),
              ),

              // Selected check OR locked padlock badge in top-right corner
              if (isSelected)
                Positioned(
                  top: 5,
                  right: 5,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: const BoxDecoration(
                      color: _selectedPurple,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x40000000),
                          blurRadius: 3,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 13.5,
                    ),
                  ),
                )
              else if (isLocked)
                Positioned(
                  top: 5,
                  right: 5,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1B3A).withValues(alpha: 0.72),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.80),
                        width: 1.0,
                      ),
                    ),
                    child: const Icon(
                      Icons.lock_rounded,
                      color: Colors.white,
                      size: 11.5,
                    ),
                  ),
                ),

              // Template name label at bottom
              Positioned(
                left: 4,
                right: 4,
                bottom: 7,
                child: Text(
                  meta.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: SplashTypography.fontFredoka,
                    fontFamilyFallback: SplashTypography.fontFallbackSans,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.1,
                    shadows: [
                      Shadow(
                        color: Color(0xA6000000),
                        offset: Offset(0, 1),
                        blurRadius: 3,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
