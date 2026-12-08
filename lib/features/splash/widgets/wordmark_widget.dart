import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';

/// WordmarkWidget — renders the "SOLVZIE / .FESS" logo on the laptop screen.
///
/// Design reference (Figma): uppercase, chunky Fredoka font, 3D extrusion,
/// mint-green body with darker depth layers, L and I in pink with selection box.
class WordmarkWidget extends StatelessWidget {
  final double scale;
  final bool isSmallHeight;

  /// 12 animation values (0.0→1.0):
  /// indices 0-6  = S, O, L, V, Z, I, E
  /// index 7      = dot '.'
  /// indices 8-11 = F, E, S, S
  final List<double>? letterPopValues;

  const WordmarkWidget({
    super.key,
    this.scale = 1.0,
    this.isSmallHeight = false,
    this.letterPopValues,
  });

  @override
  Widget build(BuildContext context) {
    const solvzieLetters = ['S', 'O', 'L', 'V', 'Z', 'I', 'E'];
    const fessLetters = ['F', 'E', 'S', 'S'];

    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxH = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : (isSmallHeight ? 106.0 : 165.0) * scale;
        // Figma proportions: SOLVZIE ~80px, .FESS ~96px (1.20x ratio)
        // with compact line-heights so both lines fill the laptop screen cleanly.
        final double solvzieFontSize = (maxH * 0.44).clamp(28.0, 86.0);
        final double fessFontSize = solvzieFontSize * 1.20;
        final double unit = solvzieFontSize / 72.0;

        return FittedBox(
          fit: BoxFit.contain,
          alignment: Alignment.center,
          child: Transform.rotate(
            angle: -3.0 * math.pi / 180.0,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                solvzieFontSize * 0.04,
                solvzieFontSize * 0.13,
                solvzieFontSize * 0.06,
                fessFontSize * 0.14,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Row 1: SOLVZIE
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(solvzieLetters.length, (i) {
                      final letter = solvzieLetters[i];
                      final isSelected = (i == 2 || i == 5);

                      final double tiltAngle = (i % 2 == 1)
                          ? -4.0 * math.pi / 180.0
                          : 4.0 * math.pi / 180.0;

                      final double yOffset =
                          (i % 2 == 1) ? 2.8 * unit : -3.5 * unit;

                      final popVal =
                          letterPopValues != null ? letterPopValues![i] : 1.0;

                      final double opacity = popVal.clamp(0.0, 1.0);
                      final double letterScale = 0.4 + 0.6 * popVal;
                      final double letterY = (1.0 - popVal) * 24.0 * unit;

                      return Opacity(
                        opacity: opacity,
                        child: Transform.translate(
                          offset: Offset(0, letterY),
                          child: Transform.scale(
                            scale: letterScale,
                            child: Transform.translate(
                              offset: Offset(0, yOffset),
                              child: Transform.rotate(
                                angle: tiltAngle,
                                child: _buildLetter(
                                  letter: letter,
                                  isSelected: isSelected,
                                  fontSize: solvzieFontSize,
                                  unit: unit,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),

                  SizedBox(height: solvzieFontSize * 0.14),

                  // Row 2: .FESS
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Dot
                      () {
                        final popVal =
                            letterPopValues != null ? letterPopValues![7] : 1.0;

                        final double opacity = popVal.clamp(0.0, 1.0);
                        final double dScale = 0.4 + 0.6 * popVal;
                        final double dotY = (1.0 - popVal) * 24.0 * unit;

                        return Opacity(
                          opacity: opacity,
                          child: Transform.translate(
                            offset: Offset(0, dotY),
                            child: Transform.scale(
                              scale: dScale,
                              child: _Extrude3DText(
                                text: '.',
                                style: SplashTypography.wordmarkDot(
                                  fontSize: fessFontSize * 0.95,
                                ),
                                depthColor: SplashColors.pinkDark,
                                deepColor: SplashColors.pinkDeep,
                                fontSize: fessFontSize * 0.95,
                                extraRightPad: 2.5 * unit,
                              ),
                            ),
                          ),
                        );
                      }(),

                      // Letters F, E, S, S
                      ...List.generate(fessLetters.length, (i) {
                        final letter = fessLetters[i];
                        final letterIndex = 8 + i;

                        final popVal = letterPopValues != null
                            ? letterPopValues![letterIndex]
                            : 1.0;

                        final double opacity = popVal.clamp(0.0, 1.0);
                        final double letterScale = 0.4 + 0.6 * popVal;
                        final double letterY = (1.0 - popVal) * 24.0 * unit;

                        return Opacity(
                          opacity: opacity,
                          child: Transform.translate(
                            offset: Offset(0, letterY),
                            child: Transform.scale(
                              scale: letterScale,
                              child: _Extrude3DText(
                                text: letter,
                                style: SplashTypography.wordmarkFess(
                                  fontSize: fessFontSize,
                                ),
                                depthColor: SplashColors.mintDark,
                                deepColor: SplashColors.mintDeep,
                                fontSize: fessFontSize,
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Builds a single letter with 3D extrusion.
  /// Selected letters (L, I) get a pink selection box and rotation handle.
  Widget _buildLetter({
    required String letter,
    required bool isSelected,
    required double fontSize,
    required double unit,
  }) {
    final TextStyle style = isSelected
        ? SplashTypography.wordmarkSolvzieSelected(fontSize: fontSize)
        : SplashTypography.wordmarkSolvzie(fontSize: fontSize);

    final depthColor =
        isSelected ? SplashColors.pinkDark : SplashColors.mintDark;

    final deepColor =
        isSelected ? SplashColors.pinkDeep : SplashColors.mintDeep;

    final extruded = _Extrude3DText(
      text: letter,
      style: style,
      depthColor: depthColor,
      deepColor: deepColor,
      fontSize: fontSize,
    );

    if (!isSelected) return extruded;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Pink selection box
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: 3.5 * unit,
            vertical: 2.0 * unit,
          ),
          decoration: BoxDecoration(
            border: Border.all(
              color: SplashColors.pink,
              width: 1.8 * unit,
            ),
            borderRadius: BorderRadius.circular(4.0 * unit),
          ),
          child: extruded,
        ),

        // Rotation handle
        Positioned(
          top: -10.0 * unit,
          right: -8.5 * unit,
          child: Container(
            width: 16.0 * unit,
            height: 16.0 * unit,
            decoration: BoxDecoration(
              color: SplashColors.purple,
              shape: BoxShape.circle,
              border: Border.all(
                color: SplashColors.white,
                width: 1.6 * unit,
              ),
              boxShadow: [
                BoxShadow(
                  color: SplashColors.ink.withValues(alpha: 0.35),
                  offset: Offset(0, 1.5 * unit),
                  blurRadius: 2.5 * unit,
                ),
              ],
            ),
            child: Center(
              child: Text(
                '↻',
                style: TextStyle(
                  fontSize: 9.5 * unit,
                  fontWeight: FontWeight.w700,
                  color: SplashColors.white,
                  height: 1.0,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Renders text with stacked 3D extrusion layers.
class _Extrude3DText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final Color depthColor;
  final Color deepColor;
  final double fontSize;
  final double extraRightPad;

  const _Extrude3DText({
    required this.text,
    required this.style,
    required this.depthColor,
    required this.deepColor,
    required this.fontSize,
    this.extraRightPad = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    const int steps = 6;
    final double stepSize = (fontSize * 0.024).clamp(0.9, 1.8);
    final Color baseColor = style.color ?? SplashColors.mint;
    final Color highlightColor = Color.lerp(baseColor, SplashColors.white, 0.55)!;

    return Padding(
      padding: EdgeInsets.only(right: extraRightPad),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Deep shadow layers
          for (int s = steps; s >= 1; s--)
            Transform.translate(
              offset: Offset(
                s * stepSize * 0.4,
                s * stepSize,
              ),
              child: Text(
                text,
                style: style.copyWith(
                  color: s > steps ~/ 2 ? deepColor : depthColor,
                  shadows: null,
                ),
              ),
            ),

          // Front face
          Text(
            text,
            style: style.copyWith(
              shadows: [
                Shadow(
                  offset: Offset(0, -stepSize * 0.9),
                  blurRadius: 0,
                  color: highlightColor.withValues(alpha: 0.75),
                ),
                Shadow(
                  offset: Offset(stepSize * 1.2, (steps + 1.5) * stepSize),
                  blurRadius: stepSize * 4.5,
                  color: const Color(0xFF0A2535).withValues(alpha: 0.55),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}