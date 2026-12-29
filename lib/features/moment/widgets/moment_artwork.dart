import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mobile/features/momen/models/moment_templates.dart';

/// Exact occasion color palettes and vector data ported from
/// `DesignMobileNew/src/MomentCard.tsx` and `DesignMobileNew/src/momentTemplates.ts`.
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

/// Companion sticker SVG ported from `MomentCard.tsx`.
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

/// Temporary `CustomPainter` 9:16 stationery backdrop accurately porting
/// `DesignMobileNew/src/momentTemplates.ts` (`360x640` SVG stationery with
/// linen cloth texture, dashed thread border, tilted drop-shadowed sheet,
/// inner borders, side motifs, stars, and corner stickers).
///
/// NOTE: Can be swapped directly with exported high-resolution PNG assets under
/// `assets/images/momen/` via `MomentTemplateConfig.assetPath` without altering
/// layout or wish text placement.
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
    final safeIndex = occasionIndex.clamp(0, kMomentTemplates.length - 1);
    final config = momentTemplateForIndex(safeIndex);
    if (config.assetPath != null) {
      return Image.asset(config.assetPath!, fit: BoxFit.cover);
    }
    return CustomPaint(
      painter: MomentStationeryPainter(config: config, index: safeIndex),
      child: const SizedBox.expand(),
    );
  }
}

class MomentStationeryPainter extends CustomPainter {
  final MomentTemplateConfig config;
  final int index;

  const MomentStationeryPainter({required this.config, required this.index});

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Base cloth background
    final fullRect = Offset.zero & size;
    canvas.drawRect(fullRect, Paint()..color = config.clothColor);

    canvas.save();
    canvas.scale(size.width / 360.0, size.height / 640.0);

    // 2. Subtle woven linen grid (step 6)
    final threadLine = Paint()
      ..color = config.threadColor.withValues(alpha: 0.28)
      ..strokeWidth = 0.6;
    final darkWeave = Paint()
      ..color = const Color(0xFF32251E).withValues(alpha: 0.09)
      ..strokeWidth = 0.6;
    for (double y = 0.5; y < 640; y += 6) {
      canvas.drawLine(Offset(0, y), Offset(360, y), threadLine);
    }
    for (double x = 0.5; x < 360; x += 6) {
      canvas.drawLine(Offset(x, 0), Offset(x, 640), darkWeave);
    }

    // 3. Outer dashed stitch border (13, 14, 334, 612, rx: 6)
    _drawDashedRRect(
      canvas,
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(13, 14, 334, 612),
        const Radius.circular(6),
      ),
      Paint()
        ..color = config.threadColor.withValues(alpha: 0.66)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
      dash: 2.5,
      gap: 3.0,
    );

    // 4. Drop-shadowed tilted stationery paper sheet
    final shadowPath = Path()
      ..moveTo(56, 151)
      ..lineTo(309, 150)
      ..lineTo(310, 501)
      ..lineTo(54, 502)
      ..close();
    canvas.drawPath(
      shadowPath,
      Paint()..color = const Color(0xFF302016).withValues(alpha: 0.18),
    );

    final paperPath = Path()
      ..moveTo(53, 144)
      ..lineTo(306, 143)
      ..lineTo(306, 497)
      ..lineTo(53, 496)
      ..close();
    canvas.drawPath(paperPath, Paint()..color = config.paperColor);
    canvas.drawPath(
      paperPath,
      Paint()
        ..color = config.threadColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // 5. Inner stationery double borders
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(60, 152, 240, 336),
        Radius.circular(index == 3 ? 13 : 5),
      ),
      Paint()
        ..color = config.borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.15,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(65, 158, 230, 324),
        const Radius.circular(4),
      ),
      Paint()
        ..color = config.borderColor.withValues(alpha: 0.56)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // 6. Ruled notebook lines for Semangat ujian (index == 2)
    if (index == 2) {
      final linePaint = Paint()
        ..color = const Color(0xFF9FB9BD).withValues(alpha: 0.43)
        ..strokeWidth = 1.0;
      for (int n = 0; n < 15; n++) {
        final y = 186.0 + n * 20.0;
        canvas.drawLine(Offset(68, y), Offset(292, y), linePaint);
      }
      canvas.drawLine(
        const Offset(86, 172),
        const Offset(86, 472),
        Paint()
          ..color = const Color(0xFFDDA4AB).withValues(alpha: 0.56)
          ..strokeWidth = 1.1,
      );
    }

    // 7. Side edge motifs (x = 59 & x = 301, y = 205 + 62*n, scale 0.46)
    final motifFill = Paint()..color = config.paperColor;
    final motifStroke = Paint()
      ..color = config.borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final motifPath = _buildMotifPath(index);
    for (int n = 0; n < 5; n++) {
      final y = 205.0 + 62.0 * n;
      _drawTransformedPath(
        canvas,
        motifPath,
        x: 59,
        y: y,
        scale: 0.46,
        deg: index == 1 ? -18 : 0,
        fill: motifFill,
        stroke: motifStroke,
      );
      _drawTransformedPath(
        canvas,
        motifPath,
        x: 301,
        y: y,
        scale: 0.46,
        deg: index == 1 ? 18 : 0,
        fill: motifFill,
        stroke: motifStroke,
      );
    }

    // 8. Four stars around paper sheet
    final starPath = _starPath();
    final starFill = Paint()
      ..color = index == 2 ? const Color(0xFFFEF6C3) : config.paperColor;
    final starStroke = Paint()
      ..color = config.borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeJoin = StrokeJoin.round;
    for (final pt in const [
      (38.0, 166.0, 0.58),
      (320.0, 486.0, 0.56),
      (296.0, 120.0, 0.53),
      (63.0, 515.0, 0.47),
    ]) {
      _drawTransformedPath(
        canvas,
        starPath,
        x: pt.$1,
        y: pt.$2,
        scale: pt.$3,
        fill: starFill,
        stroke: starStroke,
      );
    }

    // 9. Corner paper sticker (top-left on birthday, top-right on others)
    _paintCornerSticker(canvas, index);

    // 10. Bottom-left accent mark at (70, 486) rotated -18 deg scale 0.8
    final bottomPath = switch (index) {
      1 => _leafPath(),
      3 => _rosePath(),
      4 => _diamondPath(),
      _ => starPath,
    };
    _drawTransformedPath(
      canvas,
      bottomPath,
      x: 70,
      y: 486,
      scale: 0.8,
      deg: -18,
      fill: Paint()..color = config.paperColor,
      stroke: Paint()
        ..color = config.borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin = StrokeJoin.round,
    );

    // 11. Birthday confetti ticks
    if (index == 0) {
      final dotPaint = Paint()
        ..color = const Color(0xFFF7EFE1)
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round;
      for (final seg in const [
        (Offset(38, 123), Offset(41, 129)),
        (Offset(66, 86), Offset(68, 91)),
        (Offset(295, 109), Offset(300, 106)),
        (Offset(319, 135), Offset(323, 140)),
        (Offset(31, 503), Offset(35, 499)),
        (Offset(316, 510), Offset(320, 514)),
        (Offset(278, 532), Offset(283, 529)),
      ]) {
        canvas.drawLine(seg.$1, seg.$2, dotPaint);
      }
    }

    canvas.restore();
  }

  void _paintCornerSticker(Canvas canvas, int idx) {
    canvas.save();
    canvas.translate(idx == 0 ? 63 : 293, 148);
    canvas.rotate((idx == 0 ? -13 : 11) * math.pi / 180.0);

    switch (idx) {
      case 0: // Pink gift ribbon bow
        final fill = Paint()..color = const Color(0xFFEBA9B5);
        final stroke = Paint()
          ..color = const Color(0xFFA05167)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.65
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        final bow = Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(-30, -25, -32, -12)
          ..lineTo(-35, 4)
          ..quadraticBezierTo(-27, 15, 0, 4)
          ..quadraticBezierTo(27, 15, 35, 4)
          ..lineTo(32, -12)
          ..quadraticBezierTo(30, -25, 0, 0)
          ..close();
        final tails = Path()
          ..moveTo(-3, 4)
          ..quadraticBezierTo(-7, 24, -18, 28)
          ..lineTo(-5, 29)
          ..lineTo(-1, 38)
          ..lineTo(4, 7)
          ..moveTo(4, 4)
          ..quadraticBezierTo(11, 25, 24, 25)
          ..lineTo(15, 28)
          ..lineTo(13, 37)
          ..lineTo(1, 8);
        final knot = RRect.fromRectAndRadius(
          const Rect.fromLTWH(-5, -3, 10, 11),
          const Radius.circular(4),
        );
        canvas.drawPath(tails, fill);
        canvas.drawPath(tails, stroke);
        canvas.drawPath(bow, fill);
        canvas.drawPath(bow, stroke);
        canvas.drawRRect(knot, fill);
        canvas.drawRRect(knot, stroke);
        break;
      case 1: // Graduation cap + golden tassel
        final fill = Paint()..color = const Color(0xFF344863);
        final stroke = Paint()
          ..color = const Color(0xFFB69153)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.65
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        final cap = Path()
          ..moveTo(-28, -4)
          ..lineTo(0, -17)
          ..lineTo(28, -4)
          ..lineTo(0, 8)
          ..close();
        final crown = Path()
          ..moveTo(-16, 3)
          ..lineTo(-16, 14)
          ..quadraticBezierTo(0, 24, 16, 14)
          ..lineTo(16, 3);
        canvas.drawPath(crown, fill);
        canvas.drawPath(crown, stroke);
        canvas.drawPath(cap, fill);
        canvas.drawPath(cap, stroke);
        canvas.drawLine(const Offset(24, -2), const Offset(24, 21), stroke);
        canvas.drawCircle(
          const Offset(24, 22),
          3,
          Paint()..color = const Color(0xFFE6B75D),
        );
        canvas.drawCircle(const Offset(24, 22), 3, stroke);
        break;
      case 2: // Tilted pencil
        canvas.rotate(-30 * math.pi / 180.0);
        final stroke = Paint()
          ..color = const Color(0xFF79533E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.65
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        final body = Path()
          ..moveTo(-23, -5)
          ..lineTo(22, -5)
          ..lineTo(22, 5)
          ..lineTo(-23, 5)
          ..lineTo(-33, 0)
          ..close();
        canvas.drawPath(body, Paint()..color = const Color(0xFFEFC06C));
        canvas.drawPath(body, stroke);
        final eraser = Path()
          ..moveTo(17, -5)
          ..lineTo(25, -5)
          ..arcToPoint(const Offset(25, 5), radius: const Radius.circular(5))
          ..lineTo(17, 5)
          ..close();
        canvas.drawPath(eraser, Paint()..color = const Color(0xFFEBA9B5));
        canvas.drawPath(eraser, stroke);
        final tip = Path()
          ..moveTo(-33, 0)
          ..lineTo(-28, -2)
          ..lineTo(-28, 2)
          ..close();
        canvas.drawPath(tip, Paint()..color = const Color(0xFF79533E));
        break;
      case 3: // Anniversary heart
        final p = _heartPath();
        canvas.drawPath(p, Paint()..color = const Color(0xFFC3828D));
        canvas.drawPath(
          p,
          Paint()
            ..color = const Color(0xFF8D4357)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.65
            ..strokeJoin = StrokeJoin.round,
        );
        break;
      default: // Crescent moon + star
        final fill = Paint()..color = const Color(0xFFE8C674);
        final stroke = Paint()
          ..color = const Color(0xFF937841)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.65
          ..strokeJoin = StrokeJoin.round;
        final moon = _crescentPath();
        canvas.drawPath(moon, fill);
        canvas.drawPath(moon, stroke);
        _drawTransformedPath(
          canvas,
          _starPath(),
          x: 18,
          y: -8,
          scale: 0.6,
          fill: fill,
          stroke: stroke,
        );
    }

    canvas.restore();
  }

  void _drawTransformedPath(
    Canvas canvas,
    Path path, {
    required double x,
    required double y,
    double scale = 1.0,
    double deg = 0.0,
    Paint? fill,
    Paint? stroke,
  }) {
    canvas.save();
    canvas.translate(x, y);
    if (deg != 0) canvas.rotate(deg * math.pi / 180.0);
    if (scale != 1.0) canvas.scale(scale, scale);
    if (fill != null) canvas.drawPath(path, fill);
    if (stroke != null) canvas.drawPath(path, stroke);
    canvas.restore();
  }

  void _drawDashedRRect(
    Canvas canvas,
    RRect rrect,
    Paint paint, {
    required double dash,
    required double gap,
  }) {
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      double dist = 0;
      while (dist < metric.length) {
        final end = math.min(dist + dash, metric.length);
        canvas.drawPath(metric.extractPath(dist, end), paint);
        dist += dash + gap;
      }
    }
  }

  Path _buildMotifPath(int idx) {
    switch (idx) {
      case 0: // Balloon
        return Path()
          ..addOval(const Rect.fromLTRB(-9, -15, 9, 7))
          ..moveTo(0, 7)
          ..quadraticBezierTo(4, 12, 0, 18)
          ..quadraticBezierTo(-1, 21, 1, 25);
      case 1:
        return _leafPath();
      case 2:
        return _starPath();
      case 3:
        return _rosePath();
      default:
        return _diamondPath();
    }
  }

  Path _starPath() => Path()
    ..moveTo(0, -8)
    ..lineTo(2, -2)
    ..lineTo(8, 0)
    ..lineTo(2, 2)
    ..lineTo(0, 8)
    ..lineTo(-2, 2)
    ..lineTo(-8, 0)
    ..lineTo(-2, -2)
    ..close();

  Path _leafPath() => Path()
    ..moveTo(0, 0)
    ..quadraticBezierTo(-12, -2, -13, -12)
    ..quadraticBezierTo(-3, -11, 0, 0)
    ..quadraticBezierTo(12, -2, 13, -12)
    ..quadraticBezierTo(3, -11, 0, 0)
    ..close();

  Path _diamondPath() => Path()
    ..moveTo(0, -10)
    ..lineTo(10, 0)
    ..lineTo(0, 10)
    ..lineTo(-10, 0)
    ..close()
    ..moveTo(-5, -5)
    ..lineTo(5, 5)
    ..moveTo(-5, 5)
    ..lineTo(5, -5);

  Path _rosePath() => Path()
    ..moveTo(0, 9)
    ..cubicTo(-17, 7, -11, -10, 0, -10)
    ..cubicTo(11, -10, 17, 7, 0, 9)
    ..close()
    ..addOval(const Rect.fromLTRB(-4, -5, 5, 2));

  Path _heartPath() => Path()
    ..moveTo(0, 13)
    ..cubicTo(-28, -4, -14, -19, 0, -9)
    ..cubicTo(14, -19, 28, -4, 0, 13)
    ..close();

  Path _crescentPath() => Path()
    ..moveTo(8, -13)
    ..arcToPoint(
      const Offset(18, 11),
      radius: const Radius.circular(15),
      largeArc: true,
      clockwise: false,
    )
    ..arcToPoint(
      const Offset(8, -13),
      radius: const Radius.circular(17),
      largeArc: false,
      clockwise: true,
    )
    ..close();

  @override
  bool shouldRepaint(covariant MomentStationeryPainter oldDelegate) =>
      oldDelegate.index != index || oldDelegate.config != config;
}

Path _buildOccasionIconPath(int index) {
  switch (index) {
    case 0: // Cake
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
    case 1: // Graduation cap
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
      return Path()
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

/// Dashed rounded-rect painter for custom template border accents.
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
