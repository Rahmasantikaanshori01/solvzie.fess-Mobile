import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Exact occasion color palettes and vector data ported from
/// `DesignMobileNew/src/MomentCard.tsx`.
class MomentPalette {
  final Color colorA;
  final Color colorB;

  const MomentPalette(this.colorA, this.colorB);
}

const List<MomentPalette> kMomentPalettes = [
  MomentPalette(Color(0xFFFFD166), Color(0xFFF9A8C4)), // Ulang tahun
  MomentPalette(Color(0xFF9DDBFA), Color(0xFFFFD166)), // Kelulusan
  MomentPalette(Color(0xFFFFB57D), Color(0xFF91E8BE)), // Semangat ujian
  MomentPalette(Color(0xFFF9A8C4), Color(0xFFCCB6FF)), // Anniversary
  MomentPalette(Color(0xFF91E8BE), Color(0xFFFFD166)), // Lebaran
];

/// Exact 64x64 `Deco` SVG icon from `DesignMobileNew/src/MomentCard.tsx`.
class MomentDecoIcon extends StatelessWidget {
  final int occasionIndex;
  final double size;

  const MomentDecoIcon({
    super.key,
    required this.occasionIndex,
    this.size = 37,
  });

  @override
  Widget build(BuildContext context) {
    final safeIndex = occasionIndex.clamp(0, kMomentPalettes.length - 1);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _MomentDecoPainter(index: safeIndex)),
    );
  }
}

class _MomentDecoPainter extends CustomPainter {
  final int index;

  const _MomentDecoPainter({required this.index});

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 64.0;
    final sy = size.height / 64.0;
    final palette = kMomentPalettes[index];
    final stroke = Paint()
      ..color = const Color(0xFF422457)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = palette.colorB
      ..style = PaintingStyle.fill;

    canvas.save();
    canvas.scale(sx, sy);

    final path = _buildOccasionIconPath(index);
    canvas.drawPath(path, fill);
    canvas.drawPath(path, stroke);

    // White sparkle accents: M5 12h8m-4-4v8m41 42h7m-3.5-3.5v7
    final sparkle = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(5, 12), const Offset(13, 12), sparkle);
    canvas.drawLine(const Offset(9, 8), const Offset(9, 16), sparkle);
    canvas.drawLine(const Offset(50, 54), const Offset(57, 54), sparkle);
    canvas.drawLine(
      const Offset(53.5, 50.5),
      const Offset(53.5, 57.5),
      sparkle,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MomentDecoPainter oldDelegate) =>
      oldDelegate.index != index;
}

/// Companion sticker SVG ported from `companionStickers` in `MomentCard.tsx`.
class MomentCompanionSticker extends StatelessWidget {
  final int occasionIndex;
  final double size;

  const MomentCompanionSticker({
    super.key,
    required this.occasionIndex,
    this.size = 35,
  });

  @override
  Widget build(BuildContext context) {
    final safeIndex = occasionIndex.clamp(0, kMomentPalettes.length - 1);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _CompanionStickerPainter(index: safeIndex)),
    );
  }
}

class _CompanionStickerPainter extends CustomPainter {
  final int index;

  const _CompanionStickerPainter({required this.index});

  @override
  void paint(Canvas canvas, Size size) {
    final palette = kMomentPalettes[index];
    canvas.save();
    canvas.scale(size.width / 64.0, size.height / 64.0);
    final path = _buildCompanionPath(index);
    canvas.drawPath(path, Paint()..color = palette.colorA);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF422457)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CompanionStickerPainter oldDelegate) =>
      oldDelegate.index != index;
}

/// Exact 180x320 built-in occasion template artwork ported from
/// `occasionTemplates` in `DesignMobileNew/src/MomentCard.tsx`.
class MomentOccasionTemplateBg extends StatelessWidget {
  final int occasionIndex;
  final bool reverse;

  const MomentOccasionTemplateBg({
    super.key,
    required this.occasionIndex,
    this.reverse = false,
  });

  @override
  Widget build(BuildContext context) {
    final safeIndex = occasionIndex.clamp(0, kMomentPalettes.length - 1);
    return CustomPaint(
      painter: _OccasionTemplatePainter(index: safeIndex, reverse: reverse),
      child: const SizedBox.expand(),
    );
  }
}

class _OccasionTemplatePainter extends CustomPainter {
  final int index;
  final bool reverse;

  const _OccasionTemplatePainter({required this.index, required this.reverse});

  @override
  void paint(Canvas canvas, Size size) {
    final palette = kMomentPalettes[index];
    final colors = reverse
        ? [palette.colorB, palette.colorA]
        : [palette.colorA, palette.colorB];

    // Base linear gradient (0%,0%) -> (80%,100%)
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: const Alignment(0.6, 1.0),
          colors: colors,
        ).createShader(rect),
    );

    canvas.save();
    canvas.scale(size.width / 180.0, size.height / 320.0);

    // Top-left occasion icon sticker (translate 7,8 scale 0.52)
    final outline = Paint()
      ..color = const Color(0xFF64416C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.translate(7, 8);
    canvas.scale(0.52, 0.52);
    final iconPath = _buildOccasionIconPath(index);
    canvas.drawPath(iconPath, Paint()..color = palette.colorB);
    canvas.drawPath(iconPath, outline);
    canvas.restore();

    // Top-right companion sticker
    if (index == 0) {
      // Birthday balloons & strings from cornerArt[0]
      final stringPaint = Paint()
        ..color = const Color(0xFF64416C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.35
        ..strokeCap = StrokeCap.round;
      final s1 = Path()
        ..moveTo(153, 30)
        ..quadraticBezierTo(150, 35, 153, 38);
      final s2 = Path()
        ..moveTo(164, 22)
        ..quadraticBezierTo(167, 28, 163, 34);
      canvas.drawPath(s1, stringPaint);
      canvas.drawPath(s2, stringPaint);
    } else {
      canvas.save();
      canvas.translate(143, 7);
      canvas.scale(0.53, 0.53);
      final compPath = _buildCompanionPath(index);
      canvas.drawPath(compPath, Paint()..color = palette.colorA);
      canvas.drawPath(compPath, outline);
      canvas.restore();
    }

    _paintCornerArt(canvas, index);

    canvas.restore();
  }

  void _paintCornerArt(Canvas canvas, int idx) {
    if (idx == 0) {
      // Confetti ticks + balloons from cornerArt[0]
      final white = Paint()
        ..color = Colors.white
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      final purple = Paint()
        ..color = const Color(0xFF9D57CC)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      final teal = Paint()
        ..color = const Color(0xFF269E88)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;

      for (final seg in const [
        [Offset(9, 9), Offset(13, 14)],
        [Offset(6, 40), Offset(13, 38)],
        [Offset(168, 28), Offset(173, 23)],
        [Offset(12, 152), Offset(17, 156)],
        [Offset(165, 221), Offset(172, 217)],
        [Offset(11, 256), Offset(16, 261)],
        [Offset(162, 306), Offset(168, 301)],
      ]) {
        canvas.drawLine(seg[0], seg[1], white);
      }
      for (final seg in const [
        [Offset(22, 35), Offset(27, 32)],
        [Offset(13, 109), Offset(17, 104)],
        [Offset(173, 180), Offset(168, 184)],
        [Offset(14, 276), Offset(19, 273)],
        [Offset(155, 291), Offset(160, 295)],
      ]) {
        canvas.drawLine(seg[0], seg[1], purple);
      }
      for (final seg in const [
        [Offset(166, 106), Offset(171, 110)],
        [Offset(167, 152), Offset(163, 155)],
        [Offset(19, 213), Offset(14, 210)],
        [Offset(23, 304), Offset(20, 300)],
      ]) {
        canvas.drawLine(seg[0], seg[1], teal);
      }

      final stroke = Paint()
        ..color = const Color(0xFF64416C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.35;
      canvas.drawOval(
        const Rect.fromLTWH(146, 12, 13, 14),
        Paint()..color = const Color(0xFFF9A8C4),
      );
      canvas.drawOval(const Rect.fromLTWH(146, 12, 13, 14), stroke);
      canvas.drawOval(
        const Rect.fromLTWH(160, 10, 11, 12),
        Paint()..color = const Color(0xFF9DDBFA),
      );
      canvas.drawOval(const Rect.fromLTWH(160, 10, 11, 12), stroke);
      canvas.drawOval(
        const Rect.fromLTWH(9, 281, 13, 14),
        Paint()..color = const Color(0xFF91E8BE),
      );
      canvas.drawOval(const Rect.fromLTWH(9, 281, 13, 14), stroke);
    } else if (idx == 1) {
      // Stars from cornerArt[1]
      final p = Paint()..color = const Color(0xFFFFF8BD);
      _drawFourPointStar(canvas, const Offset(17, 82), 7, p);
      _drawFourPointStar(canvas, const Offset(165, 153), 7, p);
      _drawFourPointStar(canvas, const Offset(14, 251), 7, p);
      _drawFourPointStar(canvas, const Offset(155, 292), 11, p);
    } else if (idx == 2) {
      // Lightbulb & checkmarks from cornerArt[2]
      canvas.drawCircle(
        const Offset(18, 271),
        10,
        Paint()..color = const Color(0xFFFFF0AD),
      );
      canvas.drawCircle(
        const Offset(18, 271),
        10,
        Paint()
          ..color = const Color(0xFF8B5435)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      final check = Paint()
        ..color = const Color(0xFF25866F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      for (final o in const [
        Offset(158, 165),
        Offset(11, 116),
        Offset(151, 297),
      ]) {
        canvas.drawPath(
          Path()
            ..moveTo(o.dx, o.dy)
            ..lineTo(o.dx + 4, o.dy + 4)
            ..lineTo(o.dx + 12, o.dy - 6),
          check,
        );
      }
    } else if (idx == 3) {
      // Hearts from cornerArt[3]
      final soft = Paint()..color = const Color(0xFFFFF0F7);
      final pink = Paint()..color = const Color(0xFFDF78A9);
      _drawTinyHeart(canvas, const Offset(16, 98), 8, soft);
      _drawTinyHeart(canvas, const Offset(162, 274), 9, soft);
      _drawTinyHeart(canvas, const Offset(16, 214), 6, pink);
      _drawTinyHeart(canvas, const Offset(166, 130), 7, pink);
      _drawTinyHeart(canvas, const Offset(24, 292), 6, pink);
    } else {
      // Lanterns & diamonds from cornerArt[4]
      final lanternFill = Paint()..color = const Color(0xFFFFF4AB);
      final greenStroke = Paint()
        ..color = const Color(0xFF267A67)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round;
      for (final o in const [Offset(19, 95), Offset(161, 282)]) {
        final r = Path()
          ..moveTo(o.dx - 8, o.dy)
          ..lineTo(o.dx + 8, o.dy)
          ..lineTo(o.dx + 11, o.dy + 16)
          ..lineTo(o.dx + 6, o.dy + 24)
          ..lineTo(o.dx - 6, o.dy + 24)
          ..lineTo(o.dx - 11, o.dy + 16)
          ..close();
        canvas.drawPath(r, lanternFill);
        canvas.drawPath(r, greenStroke);
        canvas.drawLine(
          Offset(o.dx, o.dy - 11),
          Offset(o.dx, o.dy),
          greenStroke,
        );
      }
      _drawFourPointStar(
        canvas,
        const Offset(162, 114),
        7,
        Paint()..color = Colors.white,
      );
      _drawFourPointStar(
        canvas,
        const Offset(16, 222),
        6,
        Paint()..color = Colors.white,
      );
    }
  }

  void _drawFourPointStar(Canvas canvas, Offset c, double r, Paint paint) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r * 0.28, c.dy - r * 0.28)
      ..lineTo(c.dx + r, c.dy)
      ..lineTo(c.dx + r * 0.28, c.dy + r * 0.28)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - r * 0.28, c.dy + r * 0.28)
      ..lineTo(c.dx - r, c.dy)
      ..lineTo(c.dx - r * 0.28, c.dy - r * 0.28)
      ..close();
    canvas.drawPath(p, paint);
  }

  void _drawTinyHeart(Canvas canvas, Offset c, double s, Paint paint) {
    final p = Path()
      ..moveTo(c.dx, c.dy + s * 0.7)
      ..cubicTo(
        c.dx - s * 1.4,
        c.dy - s * 0.2,
        c.dx - s * 0.6,
        c.dy - s * 1.2,
        c.dx,
        c.dy - s * 0.35,
      )
      ..cubicTo(
        c.dx + s * 0.6,
        c.dy - s * 1.2,
        c.dx + s * 1.4,
        c.dy - s * 0.2,
        c.dx,
        c.dy + s * 0.7,
      )
      ..close();
    canvas.drawPath(p, paint);
  }

  @override
  bool shouldRepaint(covariant _OccasionTemplatePainter oldDelegate) =>
      oldDelegate.index != index || oldDelegate.reverse != reverse;
}

Path _buildOccasionIconPath(int index) {
  switch (index) {
    case 0: // Cake: M8 43h48v13H8zm4 0V33h40v10M21 33v-9m11 9v-9m11 9v-9M21 18l2-4m9 4 2-4m9 4 2-4
      return Path()
        ..addRect(const Rect.fromLTWH(8, 43, 48, 13))
        ..addRect(const Rect.fromLTWH(12, 33, 40, 10))
        ..moveTo(21, 33)
        ..lineTo(21, 24)
        ..moveTo(32, 33)
        ..lineTo(32, 24)
        ..moveTo(43, 33)
        ..lineTo(43, 24)
        ..moveTo(21, 18)
        ..lineTo(23, 14)
        ..moveTo(32, 18)
        ..lineTo(34, 14)
        ..moveTo(43, 18)
        ..lineTo(45, 14);
    case 1: // Graduation cap: m5 25 27-13 27 13-27 13Zm12 6v13c8 7 22 7 30 0V31m12-6v19
      return Path()
        ..moveTo(5, 25)
        ..lineTo(32, 12)
        ..lineTo(59, 25)
        ..lineTo(32, 38)
        ..close()
        ..moveTo(17, 31)
        ..lineTo(17, 44)
        ..cubicTo(25, 51, 39, 51, 47, 44)
        ..lineTo(47, 31)
        ..moveTo(59, 25)
        ..lineTo(59, 44);
    case 2: // Open book
      return Path()
        ..moveTo(7, 14)
        ..cubicTo(16, 10, 26, 12, 32, 18)
        ..cubicTo(38, 12, 48, 10, 57, 14)
        ..lineTo(57, 50)
        ..cubicTo(48, 46, 38, 48, 32, 54)
        ..cubicTo(26, 48, 16, 46, 7, 50)
        ..close()
        ..moveTo(32, 18)
        ..lineTo(32, 54)
        ..moveTo(15, 23)
        ..lineTo(24, 25)
        ..moveTo(39, 25)
        ..lineTo(49, 23)
        ..moveTo(15, 33)
        ..lineTo(24, 35)
        ..moveTo(39, 35)
        ..lineTo(49, 33);
    case 3: // Heart
      return Path()
        ..moveTo(32, 53)
        ..cubicTo(32, 53, 8, 39, 8, 24)
        ..cubicTo(8, 11, 25, 7, 32, 19)
        ..cubicTo(39, 7, 56, 11, 56, 24)
        ..cubicTo(56, 39, 32, 53, 32, 53)
        ..close();
    default: // Crescent moon + star cross
      final p = Path()
        ..moveTo(49, 9)
        ..arcToPoint(
          const Offset(55, 46),
          radius: const Radius.circular(24),
          largeArc: true,
          clockwise: false,
        )
        ..arcToPoint(
          const Offset(49, 9),
          radius: const Radius.circular(22),
          largeArc: false,
          clockwise: true,
        )
        ..close()
        ..moveTo(45, 28)
        ..lineTo(55, 28)
        ..moveTo(50, 23)
        ..lineTo(50, 33);
      return p;
  }
}

Path _buildCompanionPath(int index) {
  switch (index) {
    case 0: // Balloons
      return Path()
        ..addOval(const Rect.fromLTWH(10, 9, 26, 28))
        ..moveTo(23, 37)
        ..lineTo(23, 54);
    case 1: // Diploma scroll
      return Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(15, 17, 34, 12),
            const Radius.circular(6),
          ),
        )
        ..moveTo(18, 29)
        ..lineTo(18, 44)
        ..cubicTo(18, 49, 23, 52, 27, 52)
        ..lineTo(47, 52)
        ..lineTo(47, 29)
        ..moveTo(24, 35)
        ..lineTo(34, 35)
        ..moveTo(24, 41)
        ..lineTo(34, 41);
    case 2: // Pencil
      return Path()
        ..moveTo(13, 44)
        ..lineTo(18, 30)
        ..lineTo(41, 10)
        ..lineTo(52, 22)
        ..lineTo(29, 42)
        ..close()
        ..moveTo(18, 30)
        ..lineTo(29, 42)
        ..moveTo(37, 14)
        ..lineTo(48, 26);
    case 3: // Ring
      return Path()
        ..addOval(const Rect.fromLTWH(15, 21, 34, 34))
        ..moveTo(24, 24)
        ..lineTo(20, 14)
        ..lineTo(27, 8)
        ..lineTo(37, 8)
        ..lineTo(44, 14)
        ..lineTo(40, 24)
        ..moveTo(20, 14)
        ..lineTo(44, 14);
    default: // Ketupat
      return Path()
        ..moveTo(32, 12)
        ..lineTo(52, 32)
        ..lineTo(32, 52)
        ..lineTo(12, 32)
        ..close()
        ..moveTo(22, 22)
        ..lineTo(42, 42)
        ..moveTo(22, 42)
        ..lineTo(42, 22)
        ..moveTo(32, 52)
        ..lineTo(26, 59)
        ..moveTo(32, 52)
        ..lineTo(38, 59);
  }
}

/// Simple dashed rounded-rect painter for the `Tambah gambar` template tile.
class DashedTileBorder extends StatelessWidget {
  final Widget child;
  final Color color;
  final double radius;

  const DashedTileBorder({
    super.key,
    required this.child,
    this.color = const Color(0xFFD8C9DF),
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(color: color, radius: radius),
      child: child,
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedBorderPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      const Offset(1, 1) & Size(size.width - 2, size.height - 2),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    const dash = 6.0;
    const gap = 4.0;
    for (final metric in path.computeMetrics()) {
      double dist = 0;
      while (dist < metric.length) {
        final end = math.min(dist + dash, metric.length);
        canvas.drawPath(metric.extractPath(dist, end), paint);
        dist += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
