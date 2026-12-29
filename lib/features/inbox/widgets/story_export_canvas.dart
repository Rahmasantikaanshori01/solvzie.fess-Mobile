import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/features/inbox/widgets/story_watermark.dart';
import 'package:mobile/features/ngl_create/models/ngl_draft.dart';
import 'package:mobile/features/ngl_create/models/pattern_templates.dart';
import 'package:mobile/features/ngl_create/services/image_picker_service.dart';
import 'package:mobile/features/ngl_create/widgets/pattern_background.dart';
import 'package:mobile/features/ngl_create/widgets/phone_preview.dart';

/// Full-bleed 9:16 canvas (360 x 640 logical px) dedicated to PNG export.
///
/// Rendered without phone frame borders, rounded corners, or outer shadows so
/// capturing at `pixelRatio: 3.0` produces an exact 1080 x 1920 image suitable
/// for Instagram Story background sharing.
class StoryExportCanvas extends StatelessWidget {
  static const double logicalWidth = 360.0;
  static const double logicalHeight = 640.0;

  /// Matches [PhonePreview] width (~196px minus 2*10px horizontal padding).
  static const double _referenceBubbleWidth = 176.0;

  /// Card width is 85% of the 360px canvas width (~306px).
  static const double _exportBubbleWidth = logicalWidth * 0.85;

  /// Bottom margin (±5% of 640px = 32px) so watermark stays centered at the
  /// bottom of the 9:16 canvas without colliding with bubblePosition.bawah.
  static const double watermarkBottomOffset = logicalHeight * 0.05;

  final BackgroundType backgroundType;
  final PickedTemplateImage? photo;
  final GradientPreset gradientKey;
  final PatternTemplate? patternTemplate;
  final BubblePosition bubblePosition;
  final Widget child;
  final bool showLogo;

  const StoryExportCanvas({
    super.key,
    required this.backgroundType,
    this.photo,
    required this.gradientKey,
    this.patternTemplate,
    required this.bubblePosition,
    required this.child,
    this.showLogo = true,
  });

  List<Color> get _gradientColors {
    switch (gradientKey) {
      case GradientPreset.candySunset:
        return const [Color(0xFFFF6EC7), Color(0xFFFF9A3D)];
      case GradientPreset.purplePop:
        return const [Color(0xFFA855F7), Color(0xFF60A5FA)];
      case GradientPreset.mintySky:
        return const [Color(0xFF5EEAA8), Color(0xFF60A5FA)];
    }
  }

  Alignment get _alignment {
    switch (bubblePosition) {
      case BubblePosition.atas:
        return const Alignment(0, -0.60);
      case BubblePosition.tengah:
        return const Alignment(0, -0.05);
      case BubblePosition.bawah:
        return const Alignment(0, 0.50);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: logicalWidth,
      height: logicalHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Full-bleed background layer (Photo, Pattern, or Gradient)
          if (backgroundType == BackgroundType.photo && photo != null) ...[
            Image.memory(
              photo!.bytes,
              fit: BoxFit.cover,
              width: logicalWidth,
              height: logicalHeight,
              gaplessPlayback: true,
            ),
            Container(
              color: Colors.black.withValues(alpha: 0.18),
            ),
          ] else if (backgroundType == BackgroundType.pattern &&
              patternTemplate != null) ...[
            PatternBackground(
              template: patternTemplate!,
              size: const Size(logicalWidth, logicalHeight),
            ),
            if (!patternTemplateMeta(patternTemplate!).isDarkBackground)
              Container(
                color: Colors.black.withValues(alpha: 0.16),
              ),
          ] else ...[
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
            // Radial glare scaled proportionally from PhonePreview
            Positioned(
              top: -55,
              left: -55,
              child: Container(
                width: 257,
                height: 257,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.40),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ],

          // 2. Decorative sparkles (matching PhonePreview proportions)
          const Positioned(
            top: 44,
            right: 33,
            child: Text(
              '✦',
              style: TextStyle(
                color: SplashColors.yellow,
                fontSize: 29,
                height: 1.0,
                decoration: TextDecoration.none,
              ),
            ),
          ),
          const Positioned(
            bottom: 136,
            right: 33,
            child: Text(
              '•',
              style: TextStyle(
                color: Colors.white60,
                fontSize: 33,
                height: 1.0,
                decoration: TextDecoration.none,
              ),
            ),
          ),

          // 3. Message bubble (~70% width, safely above bottom watermark)
          Padding(
            padding: const EdgeInsets.only(top: 56, bottom: 96),
            child: Align(
              alignment: _alignment,
              child: SizedBox(
                width: _exportBubbleWidth,
                child: FittedBox(
                  fit: BoxFit.fitWidth,
                  child: SizedBox(
                    width: _referenceBubbleWidth,
                    child: child,
                  ),
                ),
              ),
            ),
          ),

          // 4. Shared Solvzie.fess watermark fixed at bottom center
          if (showLogo)
            const Positioned(
              bottom: watermarkBottomOffset,
              left: 0,
              right: 0,
              child: Center(
                child: StoryWatermark(),
              ),
            ),
        ],
      ),
    );
  }
}
