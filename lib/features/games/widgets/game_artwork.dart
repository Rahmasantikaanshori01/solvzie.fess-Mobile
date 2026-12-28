import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';

/// Exact 6 avatar shades from `DesignMobileNew/src/TruthOrDare.tsx`.
const List<Color> kTodShades = [
  Color(0xFFF9A8C4), // Pink
  Color(0xFF9DDBFA), // Biru muda
  Color(0xFFFFD166), // Kuning
  Color(0xFF91E8BE), // Hijau mint
  Color(0xFFCCB6FF), // Ungu
  Color(0xFFFFB57D), // Oranye
];

const List<String> kTodShadeLabels = [
  'Pink',
  'Biru muda',
  'Kuning',
  'Hijau mint',
  'Ungu',
  'Oranye',
];

/// Exact 60x60 SVG `Face` avatar ported from `DesignMobileNew/src/TruthOrDare.tsx`.
class TodPlayerFace extends StatelessWidget {
  final int colorIndex;
  final double size;

  const TodPlayerFace({super.key, required this.colorIndex, this.size = 48});

  @override
  Widget build(BuildContext context) {
    final safeIdx = colorIndex.abs() % kTodShades.length;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: TodPlayerFacePainter(colorIndex: safeIdx)),
    );
  }
}

class TodPlayerFacePainter extends CustomPainter {
  final int colorIndex;

  const TodPlayerFacePainter({required this.colorIndex});

  @override
  void paint(Canvas canvas, Size size) {
    final safeIdx = colorIndex.abs() % kTodShades.length;
    canvas.save();
    canvas.scale(size.width / 60.0, size.height / 60.0);
    paintAtOrigin(canvas, safeIdx);
    canvas.restore();
  }

  /// Paints the 60x60 face centered at `(30, 30)` so the spinning wheel can reuse it.
  static void paintAtOrigin(Canvas canvas, int colorIdx) {
    final safeIdx = colorIdx.abs() % kTodShades.length;
    final baseColor = kTodShades[safeIdx];

    // Main circle with white border
    canvas.drawCircle(const Offset(30, 30), 28, Paint()..color = baseColor);
    canvas.drawCircle(
      const Offset(30, 30),
      28,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Bottom shadow arc: M11 41a22 22 0 0 0 38 0
    final shadowArc = Path()
      ..moveTo(11, 41)
      ..arcToPoint(
        const Offset(49, 41),
        radius: const Radius.circular(22),
        clockwise: false,
      );
    canvas.drawPath(
      shadowArc,
      Paint()
        ..color = const Color(0xFF462961).withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    // Glossy top-left highlight: M13 22q4-9 12-10
    final highlight = Path()
      ..moveTo(13, 22)
      ..quadraticBezierTo(17, 13, 25, 12);
    canvas.drawPath(
      highlight,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    final inkStroke = Paint()
      ..color = const Color(0xFF281940)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;

    // Eyes
    if (safeIdx % 3 == 1) {
      final whiteEye = Paint()..color = Colors.white;
      canvas.drawCircle(const Offset(22, 26), 5, whiteEye);
      canvas.drawCircle(const Offset(38, 26), 5, whiteEye);
      final pupil = Paint()..color = const Color(0xFF281940);
      canvas.drawCircle(const Offset(22, 26), 2.3, pupil);
      canvas.drawCircle(const Offset(38, 26), 2.3, pupil);
    } else if (safeIdx % 3 == 2) {
      final wink = Path()
        ..moveTo(18, 27)
        ..quadraticBezierTo(22, 22, 26, 27);
      canvas.drawPath(wink, inkStroke);
      canvas.drawCircle(
        const Offset(36, 26),
        2.3,
        Paint()..color = const Color(0xFF281940),
      );
    } else {
      final dot = Paint()..color = const Color(0xFF281940);
      canvas.drawCircle(const Offset(22, 26), 2.3, dot);
      canvas.drawCircle(const Offset(38, 26), 2.3, dot);
    }

    // Mouth
    if (safeIdx % 3 == 1) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(30, 37), width: 9.6, height: 12),
        Paint()..color = const Color(0xFF281940),
      );
    } else {
      final smile = Path()
        ..moveTo(22, 34)
        ..quadraticBezierTo(30, 45, 38, 34);
      canvas.drawPath(
        smile,
        Paint()
          ..color = const Color(0xFF281940)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant TodPlayerFacePainter oldDelegate) =>
      oldDelegate.colorIndex != colorIndex;
}

/// Shared circular back/close button matching `round` in `TruthOrDare.tsx` & `WordGuess.tsx`.
class GameRoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Color backgroundColor;

  const GameRoundButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.backgroundColor = const Color(0xFF154F65),
  });

  @override
  Widget build(BuildContext context) {
    final btn = Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
        border: Border.all(
          color: SplashColors.white.withValues(alpha: 0.8),
          width: 2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFF103C50),
            offset: Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Icon(icon, color: SplashColors.white, size: 22),
        ),
      ),
    );
    if (tooltip == null) return btn;
    return Tooltip(message: tooltip!, child: btn);
  }
}

/// Shared slanted purple pill matching `pill` in `TruthOrDare.tsx` & `WordGuess.tsx`.
class GameSlantedPill extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final double angle;

  const GameSlantedPill({
    super.key,
    required this.label,
    this.backgroundColor = const Color(0xFF782CA2),
    this.angle = -0.052,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: backgroundColor,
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
        child: Text(
          label,
          style: const TextStyle(
            fontFamily: SplashTypography.fontSpaceMono,
            fontFamilyFallback: SplashTypography.fontFallbackMono,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: SplashColors.white,
          ),
        ),
      ),
    );
  }
}

enum GameButtonVariant { primary, yellow, outline }

/// Shared Fredoka pill action button matching `Action` in `TruthOrDare.tsx`.
class GameActionButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final GameButtonVariant variant;
  final IconData? leadingIcon;
  final IconData? trailingIcon;

  const GameActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = GameButtonVariant.primary,
    this.leadingIcon,
    this.trailingIcon,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    final Color bg;
    final Gradient? grad;
    final Color fg;
    final Color? shadowColor;

    if (!enabled) {
      bg = const Color(0xFFDED9E5);
      grad = null;
      fg = const Color(0xFF534B62);
      shadowColor = null;
    } else if (variant == GameButtonVariant.yellow) {
      bg = SplashColors.yellow;
      grad = null;
      fg = SplashColors.ink;
      shadowColor = const Color(0xFF9E5E20);
    } else if (variant == GameButtonVariant.outline) {
      bg = const Color(0xFFE9DFFF);
      grad = null;
      fg = const Color(0xFF482263);
      shadowColor = const Color(0xFF513076);
    } else {
      bg = const Color(0xFF733AD2);
      grad = const LinearGradient(
        begin: Alignment(-0.94, -0.34),
        end: Alignment(0.94, 0.34),
        colors: [Color(0xFF733AD2), Color(0xFF345DBD)],
      );
      fg = SplashColors.white;
      shadowColor = const Color(0xFF302873);
    }

    return Container(
      width: double.infinity,
      height: 50,
      decoration: BoxDecoration(
        color: grad == null ? bg : null,
        gradient: grad,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: SplashColors.white, width: 2),
        boxShadow: shadowColor != null
            ? [
                BoxShadow(
                  color: shadowColor,
                  offset: const Offset(0, 4),
                  blurRadius: 0,
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(999),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (leadingIcon != null) ...[
                  Icon(leadingIcon, size: 20, color: fg),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: SplashTypography.fontFredoka,
                        fontFamilyFallback: SplashTypography.fontFallbackSans,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: 4),
                  Icon(trailingIcon, size: 22, color: fg),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Exact 3D mint/pink Fredoka heading shadows from `TruthOrDare.tsx` & `WordGuess.tsx`.
class Game3DHeading extends StatelessWidget {
  final TextSpan span;
  final double fontSize;
  final TextAlign textAlign;
  final double angle;

  const Game3DHeading({
    super.key,
    required this.span,
    this.fontSize = 40,
    this.textAlign = TextAlign.start,
    this.angle = -0.017,
  });

  static const TextStyle mintStyle = TextStyle(
    fontFamily: SplashTypography.fontFredoka,
    fontFamilyFallback: SplashTypography.fontFallbackSans,
    fontWeight: FontWeight.w700,
    height: 0.96,
    letterSpacing: -0.6,
    color: Color(0xFF8DF0BC),
    shadows: [
      Shadow(offset: Offset(0, 2), color: Color(0xFF4CC38A)),
      Shadow(offset: Offset(0, 5), color: Color(0xFF21765F)),
      Shadow(offset: Offset(0, 7), color: Color(0xFF154454)),
    ],
  );

  static const TextStyle pinkSpanStyle = TextStyle(
    color: Color(0xFFF9A8C4),
    shadows: [
      Shadow(offset: Offset(0, 2), color: Color(0xFFBB5385)),
      Shadow(offset: Offset(0, 5), color: Color(0xFF803C6C)),
      Shadow(offset: Offset(0, 7), color: Color(0xFF154454)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Text.rich(
        span,
        textAlign: textAlign,
        style: mintStyle.copyWith(fontSize: fontSize),
      ),
    );
  }
}

/// Exact `ThemeArt` SVG paths ported from `DesignMobileNew/src/WordGuess.tsx`.
class WordThemeArt extends StatelessWidget {
  final String themeName;
  final bool dark;
  final double width;
  final double height;

  const WordThemeArt({
    super.key,
    required this.themeName,
    this.dark = false,
    this.width = 60,
    this.height = 70,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _WordThemeArtPainter(
          themeName: themeName,
          ink: dark ? Colors.white : const Color(0xFF30234C),
        ),
      ),
    );
  }
}

class _WordThemeArtPainter extends CustomPainter {
  final String themeName;
  final Color ink;

  const _WordThemeArtPainter({required this.themeName, required this.ink});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 64.0, size.height / 78.0);
    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (themeName) {
      case 'Hewan':
        final p = Path()
          ..moveTo(32, 26)
          ..cubicTo(28, 17, 20, 14, 14, 20)
          ..cubicTo(9, 25, 13, 33, 18, 37)
          ..cubicTo(10, 39, 6, 47, 9, 54)
          ..cubicTo(13, 64, 23, 67, 32, 67)
          ..cubicTo(41, 67, 51, 64, 55, 54)
          ..cubicTo(58, 47, 54, 39, 46, 37)
          ..cubicTo(51, 33, 55, 25, 50, 20)
          ..cubicTo(44, 14, 36, 17, 32, 26)
          ..close();
        canvas.drawPath(p, stroke);
        final dot = Paint()..color = ink;
        canvas.drawCircle(const Offset(24, 46), 2.2, dot);
        canvas.drawCircle(const Offset(40, 46), 2.2, dot);
        canvas.drawPath(
          Path()
            ..moveTo(26, 54)
            ..quadraticBezierTo(32, 61, 38, 54),
          stroke..strokeWidth = 4,
        );
      case 'Brands':
        final bag = Path()
          ..moveTo(12, 30)
          ..lineTo(52, 30)
          ..lineTo(57, 67)
          ..lineTo(7, 67)
          ..close();
        final handle = Path()
          ..moveTo(22, 31)
          ..lineTo(22, 24)
          ..arcToPoint(const Offset(42, 24), radius: const Radius.circular(10))
          ..lineTo(42, 31);
        canvas.drawPath(bag, stroke);
        canvas.drawPath(handle, stroke);
      case 'Musim':
        final leaf = Path()
          ..moveTo(45, 13)
          ..cubicTo(47, 37, 39, 48, 22, 49)
          ..cubicTo(18, 32, 29, 20, 45, 13)
          ..close()
          ..moveTo(31, 40)
          ..cubicTo(24, 47, 20, 56, 18, 65)
          ..moveTo(32, 48)
          ..cubicTo(45, 47, 52, 53, 56, 64)
          ..cubicTo(43, 67, 34, 62, 32, 48);
        canvas.drawPath(leaf, stroke);
      case 'Musik':
        canvas.drawPath(
          Path()
            ..moveTo(25, 56)
            ..lineTo(25, 19)
            ..lineTo(52, 12)
            ..lineTo(52, 48)
            ..moveTo(25, 32)
            ..lineTo(52, 25),
          stroke,
        );
        canvas.drawCircle(const Offset(16, 56), 9, stroke);
        canvas.drawCircle(const Offset(43, 48), 9, stroke);
      case 'Sports':
        canvas.drawCircle(const Offset(32, 43), 24, stroke);
        canvas.drawLine(const Offset(12, 30), const Offset(52, 56), stroke);
        canvas.drawLine(const Offset(10, 49), const Offset(53, 35), stroke);
      case 'Makanan':
        final bowl = Path()
          ..moveTo(8, 42)
          ..lineTo(56, 42)
          ..cubicTo(54, 58, 45, 65, 32, 65)
          ..cubicTo(19, 65, 10, 58, 8, 42)
          ..close()
          ..moveTo(13, 69)
          ..lineTo(51, 69);
        canvas.drawPath(bowl, stroke);
        for (final x in const [18.0, 32.0, 46.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(x, 34)
              ..cubicTo(x - 5, 28, x + 5, 27, x, 20),
            stroke..strokeWidth = 4.5,
          );
        }
      case 'Film':
        canvas.drawPath(
          Path()
            ..addRect(const Rect.fromLTWH(9, 37, 46, 28))
            ..moveTo(9, 37)
            ..lineTo(6, 24)
            ..lineTo(51, 13)
            ..lineTo(55, 26)
            ..close()
            ..moveTo(15, 22)
            ..lineTo(23, 32)
            ..moveTo(31, 18)
            ..lineTo(39, 28)
            ..moveTo(27, 45)
            ..lineTo(39, 51)
            ..lineTo(27, 58)
            ..close(),
          stroke,
        );
      case 'Tempat':
        canvas.drawPath(
          Path()
            ..moveTo(9, 23)
            ..lineTo(23, 17)
            ..lineTo(41, 23)
            ..lineTo(55, 17)
            ..lineTo(55, 56)
            ..lineTo(41, 62)
            ..lineTo(23, 56)
            ..lineTo(9, 62)
            ..close()
            ..moveTo(23, 17)
            ..lineTo(23, 56)
            ..moveTo(41, 23)
            ..lineTo(41, 62),
          stroke,
        );
      case 'Profesi':
        canvas.drawPath(
          Path()
            ..addRRect(
              RRect.fromRectAndRadius(
                const Rect.fromLTWH(6, 31, 52, 30),
                const Radius.circular(4),
              ),
            )
            ..moveTo(20, 30)
            ..lineTo(20, 21)
            ..lineTo(36, 21)
            ..lineTo(36, 30)
            ..moveTo(6, 43)
            ..lineTo(32, 51)
            ..lineTo(58, 43),
          stroke,
        );
      default: // Sekolah (book)
        canvas.drawPath(
          Path()
            ..moveTo(8, 24)
            ..cubicTo(21, 21, 29, 24, 32, 30)
            ..cubicTo(35, 24, 43, 21, 56, 24)
            ..lineTo(56, 59)
            ..cubicTo(44, 56, 36, 59, 32, 64)
            ..cubicTo(28, 59, 20, 56, 8, 59)
            ..close()
            ..moveTo(32, 30)
            ..lineTo(32, 64),
          stroke,
        );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WordThemeArtPainter oldDelegate) =>
      oldDelegate.themeName != themeName || oldDelegate.ink != ink;
}

/// Exact `Art` 24x24 SVG glyph set ported from `DesignMobileNew/src/TruthOrDare.tsx`.
enum TodGlyph {
  heart,
  laugh,
  wink,
  fire,
  bulb,
  star,
  sound,
  mute,
  cross,
  repeat,
  dice,
}

class TodArtIcon extends StatelessWidget {
  final TodGlyph glyph;
  final double size;
  final Color color;

  const TodArtIcon({
    super.key,
    required this.glyph,
    this.size = 24,
    this.color = SplashColors.ink,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _TodArtIconPainter(glyph: glyph, color: color),
      ),
    );
  }
}

class _TodArtIconPainter extends CustomPainter {
  final TodGlyph glyph;
  final Color color;

  const _TodArtIconPainter({required this.glyph, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24.0, size.height / 24.0);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (glyph) {
      case TodGlyph.heart:
        final p = Path()
          ..moveTo(12, 20)
          ..cubicTo(12, 20, 3, 14.5, 3, 9)
          ..cubicTo(3, 6.2, 5.2, 4, 8, 4)
          ..cubicTo(9.8, 4, 11.2, 5.1, 12, 6.6)
          ..cubicTo(12.8, 5.1, 14.2, 4, 16, 4)
          ..cubicTo(18.8, 4, 21, 6.2, 21, 9)
          ..cubicTo(21, 14.5, 12, 20, 12, 20)
          ..close();
        canvas.drawPath(p, stroke);
      case TodGlyph.laugh:
        canvas.drawCircle(const Offset(12, 12), 9, stroke);
        canvas.drawLine(const Offset(7, 10), const Offset(9, 9), stroke);
        canvas.drawLine(const Offset(15, 9), const Offset(17, 10), stroke);
        final mouth = Path()
          ..moveTo(8, 14)
          ..lineTo(16, 14)
          ..arcToPoint(
            const Offset(8, 14),
            radius: const Radius.circular(4),
            clockwise: true,
          )
          ..close();
        canvas.drawPath(mouth, stroke);
      case TodGlyph.wink:
        canvas.drawCircle(const Offset(12, 12), 9, stroke);
        canvas.drawLine(const Offset(7, 10), const Offset(9, 9), stroke);
        canvas.drawCircle(const Offset(15.5, 10), 1.0, fill);
        canvas.drawPath(
          Path()
            ..moveTo(8, 14)
            ..quadraticBezierTo(12, 20, 16, 14),
          stroke,
        );
      case TodGlyph.fire:
        final p = Path()
          ..moveTo(12, 22)
          ..cubicTo(17, 22, 20, 18.5, 20, 14)
          ..cubicTo(20, 11, 18.3, 8.8, 16, 7)
          ..cubicTo(16, 10, 14, 10, 14, 10)
          ..cubicTo(15, 7, 13, 4, 11, 2)
          ..cubicTo(11, 7, 4, 9, 4, 14)
          ..cubicTo(4, 18.5, 7, 22, 12, 22)
          ..close();
        canvas.drawPath(p, stroke);
        final inner = Path()
          ..moveTo(12, 22)
          ..cubicTo(7, 20, 10, 16, 12, 14)
          ..cubicTo(14, 16, 17, 20, 12, 22)
          ..close();
        canvas.drawPath(inner, stroke);
      case TodGlyph.bulb:
        canvas.drawLine(const Offset(9, 18), const Offset(15, 18), stroke);
        canvas.drawLine(const Offset(10, 21), const Offset(14, 21), stroke);
        final glass = Path()
          ..moveTo(9, 15)
          ..cubicTo(9, 13, 6, 12, 6, 8)
          ..arcToPoint(
            const Offset(18, 8),
            radius: const Radius.circular(6),
            largeArc: true,
            clockwise: true,
          )
          ..cubicTo(18, 12, 15, 13, 15, 15);
        canvas.drawPath(glass, stroke);
      case TodGlyph.star:
        final p = Path()
          ..moveTo(12, 2)
          ..lineTo(15, 8.3)
          ..lineTo(22, 9.3)
          ..lineTo(17, 14.2)
          ..lineTo(18.2, 21.2)
          ..lineTo(12, 18)
          ..lineTo(5.8, 21.2)
          ..lineTo(7, 14.2)
          ..lineTo(2, 9.3)
          ..lineTo(9, 8.3)
          ..close();
        canvas.drawPath(p, fill);
      case TodGlyph.sound:
        final spk = Path()
          ..moveTo(3, 9)
          ..lineTo(7, 9)
          ..lineTo(12, 5)
          ..lineTo(12, 19)
          ..lineTo(7, 15)
          ..lineTo(3, 15)
          ..close();
        canvas.drawPath(spk, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(16, 9)
            ..arcToPoint(
              const Offset(16, 15),
              radius: const Radius.circular(4),
              clockwise: true,
            ),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(18, 6)
            ..arcToPoint(
              const Offset(18, 18),
              radius: const Radius.circular(8),
              clockwise: true,
            ),
          stroke,
        );
      case TodGlyph.mute:
        final spk = Path()
          ..moveTo(3, 9)
          ..lineTo(7, 9)
          ..lineTo(12, 5)
          ..lineTo(12, 19)
          ..lineTo(7, 15)
          ..lineTo(3, 15)
          ..close();
        canvas.drawPath(spk, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(16, 9)
            ..arcToPoint(
              const Offset(16, 15),
              radius: const Radius.circular(4),
              clockwise: true,
            ),
          stroke,
        );
        canvas.drawLine(const Offset(3, 3), const Offset(21, 21), stroke);
      case TodGlyph.cross:
        canvas.drawLine(const Offset(6, 6), const Offset(18, 18), stroke);
        canvas.drawLine(const Offset(18, 6), const Offset(6, 18), stroke);
      case TodGlyph.repeat:
        canvas.drawPath(
          Path()
            ..moveTo(20, 5)
            ..lineTo(20, 11)
            ..lineTo(14, 11),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(20, 11)
            ..arcToPoint(
              const Offset(19, 18),
              radius: const Radius.circular(8),
              largeArc: true,
              clockwise: false,
            ),
          stroke,
        );
      case TodGlyph.dice:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 3, 18, 18),
            const Radius.circular(5),
          ),
          stroke,
        );
        canvas.drawCircle(const Offset(8, 8), 1.1, fill);
        canvas.drawCircle(const Offset(12, 12), 1.1, fill);
        canvas.drawCircle(const Offset(16, 16), 1.1, fill);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TodArtIconPainter oldDelegate) =>
      oldDelegate.glyph != glyph || oldDelegate.color != color;
}

/// Animated 3-bar equalizer indicator shown beside the mute button while
/// Truth or Dare wheel is spinning with sound enabled (`tod-sound-pulse`).
class TodSoundBars extends StatefulWidget {
  final bool active;

  const TodSoundBars({super.key, required this.active});

  @override
  State<TodSoundBars> createState() => _TodSoundBarsState();
}

class _TodSoundBarsState extends State<TodSoundBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    );
    if (widget.active) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(covariant TodSoundBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!widget.active && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return const SizedBox.shrink();
    const heights = [8.0, 14.0, 10.0];
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < heights.length; i++) ...[
              Container(
                width: 2.5,
                height:
                    heights[i] *
                    (0.48 +
                        0.52 *
                            (0.5 +
                                0.5 *
                                    (((_ctrl.value + i * 0.23) % 1.0) < 0.5
                                        ? ((_ctrl.value + i * 0.23) % 1.0) * 2
                                        : (1 -
                                                  ((_ctrl.value + i * 0.23) %
                                                      1.0)) *
                                              2))),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9A8C4),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              if (i < heights.length - 1) const SizedBox(width: 2),
            ],
          ],
        );
      },
    );
  }
}

/// Exact `Mascot` SVG illustration (330x340) ported from
/// `DesignMobileNew/src/WordGuess.tsx` for the "Miringkan HP" tilt tutorial.
class WordGuessMascot extends StatelessWidget {
  final bool skip;
  final double size;

  const WordGuessMascot({super.key, required this.skip, this.size = 270});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * (340.0 / 330.0),
      child: CustomPaint(painter: _WordGuessMascotPainter(skip: skip)),
    );
  }
}

class _WordGuessMascotPainter extends CustomPainter {
  final bool skip;

  const _WordGuessMascotPainter({required this.skip});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 330.0, size.height / 340.0);

    // Shadow ellipse
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(165, 286), width: 168, height: 26),
      Paint()..color = const Color(0xFF1E1B3A).withValues(alpha: 0.55),
    );

    // Left & right directional arrows
    final arrowColor = skip ? const Color(0xFFFFB57D) : const Color(0xFF91E8BE);
    final arrowPaint = Paint()
      ..color = arrowColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    void drawArrow(bool mirrored) {
      canvas.save();
      if (mirrored) {
        canvas.translate(330, 0);
        canvas.scale(-1, 1);
      }
      if (skip) {
        canvas.drawPath(
          Path()
            ..moveTo(65, 135)
            ..quadraticBezierTo(28, 127, 27, 80)
            ..moveTo(14, 95)
            ..lineTo(27, 80)
            ..lineTo(42, 93),
          arrowPaint,
        );
      } else {
        canvas.drawPath(
          Path()
            ..moveTo(61, 79)
            ..quadraticBezierTo(29, 85, 28, 132)
            ..moveTo(12, 118)
            ..lineTo(28, 132)
            ..lineTo(43, 118),
          arrowPaint,
        );
      }
      canvas.restore();
    }

    drawArrow(false);
    drawArrow(true);

    // Arms holding phone
    canvas.drawPath(
      Path()
        ..moveTo(105, 193)
        ..cubicTo(70, 153, 79, 121, 102, 111)
        ..moveTo(213, 193)
        ..cubicTo(252, 155, 247, 120, 227, 111),
      Paint()
        ..color = const Color(0xFFFF9A4D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..strokeCap = StrokeCap.round,
    );

    // Tail
    final tail = Path()
      ..moveTo(213, 187)
      ..quadraticBezierTo(260, 140, 285, 166)
      ..quadraticBezierTo(279, 201, 223, 228);
    canvas.drawPath(tail, Paint()..color = const Color(0xFFE47B34));
    canvas.drawPath(
      tail,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );

    // Body
    final body = Path()
      ..moveTo(101, 238)
      ..cubicTo(88, 227, 83, 197, 94, 172)
      ..cubicTo(104, 148, 129, 132, 165, 132)
      ..cubicTo(209, 132, 236, 159, 236, 200)
      ..cubicTo(236, 230, 208, 263, 165, 263)
      ..cubicTo(136, 263, 117, 254, 101, 238)
      ..close();
    canvas.drawPath(body, Paint()..color = const Color(0xFFFF9A4D));
    canvas.drawPath(
      body,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );

    // Yellow highlight stroke on forehead
    canvas.drawPath(
      Path()
        ..moveTo(112, 169)
        ..cubicTo(127, 151, 144, 147, 164, 146)
        ..moveTo(105, 185)
        ..lineTo(102, 194),
      Paint()
        ..color = const Color(0xFFFFD166)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );

    // Eyes, smile, tongue
    final darkFill = Paint()..color = const Color(0xFF30234C);
    canvas.drawCircle(const Offset(130, 194), 5.5, darkFill);
    canvas.drawCircle(const Offset(165, 194), 5.5, darkFill);
    canvas.drawPath(
      Path()
        ..moveTo(136, 211)
        ..quadraticBezierTo(148, 223, 161, 211),
      Paint()
        ..color = const Color(0xFF30234C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    final mouth = Path()
      ..moveTo(142, 227)
      ..quadraticBezierTo(156, 242, 174, 226)
      ..close();
    canvas.drawPath(mouth, Paint()..color = const Color(0xFFF9A8C4));
    canvas.drawPath(
      mouth,
      Paint()
        ..color = const Color(0xFF30234C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeJoin = StrokeJoin.round,
    );

    // Feet
    canvas.drawPath(
      Path()
        ..moveTo(128, 258)
        ..lineTo(115, 280)
        ..lineTo(141, 280)
        ..moveTo(180, 258)
        ..lineTo(192, 280)
        ..lineTo(167, 280),
      Paint()
        ..color = const Color(0xFFFFD166)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Phone on forehead
    final phoneRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(96, 60, 138, 73),
      const Radius.circular(15),
    );
    canvas.drawRRect(phoneRect, Paint()..color = const Color(0xFF1E1B3A));
    canvas.drawRRect(
      phoneRect,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(106, 70, 118, 53),
        const Radius.circular(8),
      ),
      Paint()..color = skip ? const Color(0xFFF9A8C4) : const Color(0xFF4CC38A),
    );
    canvas.drawPath(
      skip
          ? (Path()
              ..moveTo(164, 110)
              ..lineTo(164, 83)
              ..moveTo(152, 95)
              ..lineTo(164, 83)
              ..lineTo(176, 95))
          : (Path()
              ..moveTo(149, 97)
              ..lineTo(160, 108)
              ..lineTo(182, 84)),
      Paint()
        ..color = const Color(0xFF281940)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Paws holding phone edges
    final pawFill = Paint()..color = const Color(0xFFFFD166);
    final pawStroke = Paint()
      ..color = const Color(0xFFE47B34)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(101, 115), width: 24, height: 20),
      pawFill,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(101, 115), width: 24, height: 20),
      pawStroke,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(229, 115), width: 24, height: 20),
      pawFill,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(229, 115), width: 24, height: 20),
      pawStroke,
    );

    // Twinkle stars
    final starFill = Paint()..color = const Color(0xFFFFD166);
    _drawStar4(canvas, const Offset(65, 227), 12, starFill);
    _drawStar4(canvas, const Offset(264, 250), 9, starFill);

    canvas.restore();
  }

  void _drawStar4(Canvas canvas, Offset c, double r, Paint paint) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(p, paint);
  }

  @override
  bool shouldRepaint(covariant _WordGuessMascotPainter oldDelegate) =>
      oldDelegate.skip != skip;
}

/// Exact rotated phone SVG (125x100) ported from `WordGuess.tsx` for "Putar HP".
class WordGuessRotatePhoneArt extends StatelessWidget {
  final double width;

  const WordGuessRotatePhoneArt({super.key, this.width = 135});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: width * (100.0 / 125.0),
      child: CustomPaint(painter: const _WordGuessRotatePainter()),
    );
  }
}

class _WordGuessRotatePainter extends CustomPainter {
  const _WordGuessRotatePainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 125.0, size.height / 100.0);

    final rect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(21, 35, 83, 48),
      const Radius.circular(10),
    );
    canvas.drawRRect(rect, Paint()..color = const Color(0xFF6433B0));

    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawRRect(rect, stroke);

    canvas.drawPath(
      Path()
        ..moveTo(42, 22)
        ..quadraticBezierTo(59, 2, 85, 22)
        ..moveTo(83, 11)
        ..lineTo(85, 22)
        ..lineTo(74, 23)
        ..moveTo(92, 50)
        ..lineTo(92, 68),
      stroke,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WordGuessRotatePainter oldDelegate) => false;
}

/// Confetti overlay matching `Confetti` in `DesignMobileNew/src/WordGuess.tsx`.
class WordGuessConfetti extends StatelessWidget {
  const WordGuessConfetti({super.key});

  @override
  Widget build(BuildContext context) {
    const pieces = [
      (0.12, 0.23, -0.44, Color(0xFFFFD166)),
      (0.22, 0.76, 0.52, Color(0xFFF9A8C4)),
      (0.29, 0.13, 1.05, Color(0xFF6433B0)),
      (0.73, 0.17, -0.49, Colors.white),
      (0.83, 0.35, 0.84, Color(0xFFFFD166)),
      (0.77, 0.78, 0.44, Color(0xFFF9A8C4)),
      (0.91, 0.66, -0.65, Color(0xFF6433B0)),
      (0.07, 0.61, 0.56, Colors.white),
    ];

    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: [
              for (final p in pieces)
                Positioned(
                  left: constraints.maxWidth * p.$1,
                  top: constraints.maxHeight * p.$2,
                  child: Transform.rotate(
                    angle: p.$3,
                    child: Container(
                      width: 6,
                      height: 10,
                      decoration: BoxDecoration(
                        color: p.$4,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
