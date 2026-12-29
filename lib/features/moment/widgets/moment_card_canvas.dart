import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';
import 'package:mobile/features/inbox/widgets/story_watermark.dart';
import 'package:mobile/features/moment/models/moment_models.dart';
import 'package:mobile/features/moment/widgets/moment_artwork.dart';

/// Computes responsive wish font size using binary search over `TextPainter`
/// measurements so any 1..200 character wish fits strictly inside [boxSize]
/// alongside `Dari: <sender>` (~60% font size).
///
/// Mirrors `wishLines()` from `DesignMobileNew/src/momentText.ts`.
@immutable
class MomentWishTextLayout {
  final double wishFontSize;
  final double senderFontSize;
  final int? maxWishLines;
  final bool clipped;

  const MomentWishTextLayout({
    required this.wishFontSize,
    required this.senderFontSize,
    this.maxWishLines,
    this.clipped = false,
  });

  static MomentWishTextLayout compute({
    required String wishText,
    required String senderText,
    required Size boxSize,
    required TextAlign textAlign,
    required double scale,
  }) {
    final width = math.max(12.0, boxSize.width - 14.0 * scale);
    final height = math.max(12.0, boxSize.height - 12.0 * scale);
    final minFont = 11.0 * scale;
    final rawMax = math
        .min(width * 0.16, height * 0.21)
        .floorToDouble()
        .clamp(minFont, 33.0 * scale);

    final normalizedWish = wishText.trim().isEmpty
        ? 'Semoga semua mimpimu tercapai tahun ini!'
        : wishText.trim();

    bool fits(double fontSize) {
      final senderSize = math.max(
        8.0 * scale,
        (fontSize * 0.6).roundToDouble(),
      );
      final senderSpace = senderSize * 1.25 + 6.0 * scale;
      final availableWishHeight = height - senderSpace;
      if (availableWishHeight <= 0) return false;

      final tp = TextPainter(
        text: TextSpan(
          text: normalizedWish,
          style: TextStyle(
            fontFamily: SplashTypography.fontFredoka,
            fontFamilyFallback: SplashTypography.fontFallbackSans,
            fontSize: fontSize,
            height: 1.26,
            fontWeight: FontWeight.w500,
          ),
        ),
        textAlign: textAlign,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: width);

      return tp.height <= availableWishHeight + 0.5 && tp.width <= width + 0.5;
    }

    // Binary search in 0.5 logical pixel increments between minFont and rawMax.
    int low = 0;
    int high = math.max(0, ((rawMax - minFont) * 2).floor());
    double bestSize = minFont;
    bool foundExact = false;

    while (low <= high) {
      final mid = (low + high) >> 1;
      final candidate = minFont + mid * 0.5;
      if (fits(candidate)) {
        bestSize = candidate;
        foundExact = true;
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }

    final senderSize = math.max(8.0 * scale, (bestSize * 0.6).roundToDouble());
    if (foundExact) {
      return MomentWishTextLayout(
        wishFontSize: bestSize,
        senderFontSize: senderSize,
      );
    }

    // Fallback at minimum font size: cap maxLines cleanly with ellipsis.
    final senderSpace = senderSize * 1.25 + 6.0 * scale;
    final availableWishHeight = math.max(minFont * 1.26, height - senderSpace);
    final lineHeight = minFont * 1.26;
    final maxLines = math.max(1, (availableWishHeight / lineHeight).floor());

    return MomentWishTextLayout(
      wishFontSize: minFont,
      senderFontSize: senderSize,
      maxWishLines: maxLines,
      clipped: true,
    );
  }
}

/// Shared 9:16 Kartu Momen card renderer (`WishPhone` from `MomentCard.tsx`).
///
/// Renders:
/// 1. Background layer (built-in SVG-parity stationery OR custom user photo OR
///    gradient + cream stationery card).
/// 2. Card title positioned cleanly above [MomentTextSettings.box].
/// 3. Plain wish text + `Dari: <sender>` inside the relative `textArea`
///    (never wrapped in an opaque quote bubble or box).
/// 4. Centered `StoryWatermark` near the bottom edge.
class MomentCardPreviewCanvas extends StatelessWidget {
  final int occasionIndex;
  final String title;
  final String wishText;
  final String? senderName;
  final MomentTemplateMode templateMode;
  final Uint8List? photoBytes;
  final bool reverseGradient;
  final MomentTextSettings textSettings;
  final bool storyWatermarkStyle;
  final double borderRadius;
  final bool showBorderAndShadow;

  const MomentCardPreviewCanvas({
    super.key,
    required this.occasionIndex,
    required this.title,
    required this.wishText,
    this.senderName,
    this.templateMode = MomentTemplateMode.builtin,
    this.photoBytes,
    this.reverseGradient = false,
    this.textSettings = MomentTextSettings.defaults,
    this.storyWatermarkStyle = false,
    this.borderRadius = 28,
    this.showBorderAndShadow = true,
  });

  factory MomentCardPreviewCanvas.fromCard({
    Key? key,
    required MomentCardItem item,
    required MomentWish wish,
    bool storyWatermarkStyle = false,
    double borderRadius = 28,
    bool showBorderAndShadow = true,
  }) {
    return MomentCardPreviewCanvas(
      key: key,
      occasionIndex: item.occasionIndex,
      title: item.displayTitle,
      wishText: wish.clampedText,
      senderName: wish.sender,
      templateMode: item.templateMode,
      photoBytes: item.photoBytes,
      reverseGradient: item.reverseGradient,
      textSettings: item.effectiveTextSettings,
      storyWatermarkStyle: storyWatermarkStyle,
      borderRadius: borderRadius,
      showBorderAndShadow: showBorderAndShadow,
    );
  }

  @override
  Widget build(BuildContext context) {
    final safeIndex = occasionIndex.clamp(0, kMomentOccasions.length - 1);
    final occasion = kMomentOccasions[safeIndex];
    final gradColors = reverseGradient
        ? [occasion.colorB, occasion.colorA]
        : [occasion.colorA, occasion.colorB];

    final senderLabel = (senderName != null && senderName!.trim().isNotEmpty)
        ? 'Dari: ${senderName!.trim()}'
        : 'Dari: Anonim';

    return AspectRatio(
      aspectRatio: 9 / 16,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: const Alignment(-0.42, -0.9),
            end: const Alignment(0.42, 0.9),
            colors: gradColors,
          ),
          borderRadius: borderRadius > 0
              ? BorderRadius.circular(borderRadius)
              : null,
          border: showBorderAndShadow
              ? Border.all(color: SplashColors.white, width: 4)
              : null,
          boxShadow: showBorderAndShadow
              ? const [
                  BoxShadow(
                    color: Color(0xFF123F57),
                    offset: Offset(0, 8),
                    blurRadius: 0,
                  ),
                ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: borderRadius > 4 && showBorderAndShadow
              ? BorderRadius.circular(borderRadius - 4)
              : BorderRadius.circular(borderRadius),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, constraints.maxHeight);
              final scale = size.width / MomentTextSettings.stageWidth;
              final box = textSettings.resolveForSize(size);
              final inkColor = textSettings.inkColor;

              final titleSpec = _computeTitleSpec(
                title: title,
                box: box,
                stageSize: size,
                scale: scale,
              );

              final wishLayout = MomentWishTextLayout.compute(
                wishText: wishText,
                senderText: senderLabel,
                boxSize: box.size,
                textAlign: textSettings.textAlign,
                scale: scale,
              );

              return Stack(
                fit: StackFit.expand,
                children: [
                  // Layer 1: Template artwork (builtin stationery or user photo)
                  if (templateMode == MomentTemplateMode.builtin)
                    MomentOccasionTemplateBg(
                      occasionIndex: safeIndex,
                      reverse: reverseGradient,
                    )
                  else if (templateMode == MomentTemplateMode.photo &&
                      photoBytes != null)
                    Image.memory(
                      photoBytes!,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                    ),

                  // Layer 1b: Centered cream stationery sheet on gradient mode
                  if (templateMode == MomentTemplateMode.gradient)
                    Positioned(
                      left: size.width * 0.15,
                      top: size.height * 0.225,
                      width: size.width * 0.70,
                      height: size.height * 0.55,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF8E8),
                          border: Border.all(
                            color: const Color(0xFFC49D84),
                            width: math.max(1.0, scale),
                          ),
                        ),
                      ),
                    ),

                  // Layer 2: Title anchored just above textArea
                  Positioned(
                    left: titleSpec.left,
                    top: titleSpec.top,
                    width: titleSpec.width,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: SplashTypography.fontFredoka,
                        fontFamilyFallback: SplashTypography.fontFallbackSans,
                        fontSize: titleSpec.fontSize,
                        height: 1.17,
                        fontWeight: FontWeight.w700,
                        color: inkColor,
                      ),
                    ),
                  ),

                  // Layer 3: Plain wish text + Dari: <sender> directly on textArea
                  Positioned.fromRect(
                    rect: box,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 7.0 * scale,
                        vertical: 6.0 * scale,
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: switch (textSettings.align) {
                            MomentTextAlign.left => CrossAxisAlignment.start,
                            MomentTextAlign.right => CrossAxisAlignment.end,
                            MomentTextAlign.center => CrossAxisAlignment.center,
                          },
                          children: [
                            Text(
                              wishText.trim(),
                              textAlign: textSettings.textAlign,
                              maxLines: wishLayout.maxWishLines,
                              overflow: wishLayout.clipped
                                  ? TextOverflow.ellipsis
                                  : TextOverflow.visible,
                              style: TextStyle(
                                fontFamily: SplashTypography.fontFredoka,
                                fontFamilyFallback:
                                    SplashTypography.fontFallbackSans,
                                fontSize: wishLayout.wishFontSize,
                                height: 1.26,
                                fontWeight: FontWeight.w500,
                                color: inkColor,
                              ),
                            ),
                            SizedBox(height: 6.0 * scale),
                            Text(
                              senderLabel,
                              textAlign: textSettings.textAlign,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: SplashTypography.fontFredoka,
                                fontFamilyFallback:
                                    SplashTypography.fontFallbackSans,
                                fontSize: wishLayout.senderFontSize,
                                height: 1.25,
                                fontWeight: FontWeight.w600,
                                color: inkColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Layer 4: StoryWatermark centered at bottom (~4% offset)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: size.height * 0.04,
                    child: Center(
                      child: Transform.scale(
                        scale: storyWatermarkStyle
                            ? (22.0 / 26.0)
                            : scale.clamp(0.72, 1.15),
                        child: const StoryWatermark(),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  _TitleLayoutSpec _computeTitleSpec({
    required String title,
    required Rect box,
    required Size stageSize,
    required double scale,
  }) {
    final width = box.width.clamp(172.0 * scale, 274.0 * scale);
    final centerX = box.center.dx.clamp(
      10.0 * scale + width / 2,
      stageSize.width - 10.0 * scale - width / 2,
    );
    final left = centerX - width / 2;

    double chosenSize = 13.0 * scale;
    double measuredHeight = 13.0 * scale * 1.17;
    for (int raw = 22; raw >= 13; raw--) {
      final fontSize = raw * scale;
      final tp = TextPainter(
        text: TextSpan(
          text: title,
          style: TextStyle(
            fontFamily: SplashTypography.fontFredoka,
            fontFamilyFallback: SplashTypography.fontFallbackSans,
            fontSize: fontSize,
            height: 1.17,
            fontWeight: FontWeight.w700,
          ),
        ),
        textAlign: TextAlign.center,
        maxLines: 2,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: width);
      chosenSize = fontSize;
      measuredHeight = tp.height;
      if (!tp.didExceedMaxLines) break;
    }

    final rawTop = box.top - 12.0 * scale - measuredHeight;
    final double clampedTop = rawTop
        .clamp(
          10.0 * scale,
          math.max(10.0 * scale, box.top - measuredHeight - 4.0 * scale),
        )
        .toDouble();

    return _TitleLayoutSpec(
      left: left,
      top: clampedTop,
      width: width,
      fontSize: chosenSize,
    );
  }
}

class _TitleLayoutSpec {
  final double left;
  final double top;
  final double width;
  final double fontSize;

  const _TitleLayoutSpec({
    required this.left,
    required this.top,
    required this.width,
    required this.fontSize,
  });
}
