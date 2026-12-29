import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:mobile/features/ngl_create/models/pattern_templates.dart';

/// Code-drawn patterned background shared by thumbnails, [PhonePreview], and
/// [StoryExportCanvas] so every size renders sharply and identically.
class PatternBackground extends StatelessWidget {
  final PatternTemplate template;
  final Size? size;

  const PatternBackground({
    super.key,
    required this.template,
    this.size,
  });

  @override
  Widget build(BuildContext context) {
    final painter = _PatternPainter(template);
    if (size != null) {
      return ClipRect(
        child: CustomPaint(
          size: size!,
          painter: painter,
        ),
      );
    }
    return ClipRect(
      child: CustomPaint(
        size: Size.infinite,
        painter: painter,
      ),
    );
  }
}

class _PatternPainter extends CustomPainter {
  static const double _refWidth = 360.0;
  static const double _refHeight = 640.0;

  final PatternTemplate template;

  const _PatternPainter(this.template);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    canvas.save();
    // Cover-scale from 360x640 reference space so aspect differences never stretch patterns.
    final scale = math.max(size.width / _refWidth, size.height / _refHeight);
    final dx = (size.width - _refWidth * scale) / 2.0;
    final dy = (size.height - _refHeight * scale) / 2.0;
    canvas.translate(dx, dy);
    canvas.scale(scale, scale);

    const bounds = Rect.fromLTWH(0, 0, _refWidth, _refHeight);
    switch (template) {
      case PatternTemplate.polkadot:
        _paintPolkadot(canvas, bounds);
        break;
      case PatternTemplate.stripes:
        _paintStripes(canvas, bounds);
        break;
      case PatternTemplate.clouds:
        _paintClouds(canvas, bounds);
        break;
      case PatternTemplate.gingham:
        _paintGingham(canvas, bounds);
        break;
      case PatternTemplate.stars:
        _paintStars(canvas, bounds);
        break;
      case PatternTemplate.confetti:
        _paintConfetti(canvas, bounds);
        break;
      case PatternTemplate.pastelRainbow:
        _paintPastelRainbow(canvas, bounds);
        break;
      case PatternTemplate.gridPaper:
        _paintGridPaper(canvas, bounds);
        break;
      case PatternTemplate.waves:
        _paintWaves(canvas, bounds);
        break;
    }

    _paintSubtleGrain(canvas, bounds);
    canvas.restore();
  }

  // 1. Polkadot (GRATIS): pink #F9A8C4 base with neat white dots.
  void _paintPolkadot(Canvas canvas, Rect rect) {
    canvas.drawRect(rect, Paint()..color = const Color(0xFFF9A8C4));

    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.86);
    const double spacingX = 52.0;
    const double spacingY = 48.0;
    const double radius = 12.0;

    int row = 0;
    for (double y = 24.0; y <= rect.height + spacingY; y += spacingY) {
      final offsetX = (row % 2 == 0) ? 0.0 : spacingX / 2.0;
      for (double x = -spacingX + offsetX;
          x <= rect.width + spacingX;
          x += spacingX) {
        canvas.drawCircle(Offset(x, y), radius, dotPaint);
      }
      row++;
    }
  }

  // 2. Garis-garis (GRATIS): diagonal alternating mint #4CC38A and white.
  void _paintStripes(Canvas canvas, Rect rect) {
    canvas.drawRect(rect, Paint()..color = Colors.white);

    final stripePaint = Paint()..color = const Color(0xFF4CC38A);
    const double stripeWidth = 30.0;

    canvas.save();
    canvas.translate(rect.width / 2, rect.height / 2);
    canvas.rotate(-math.pi / 4);
    const double extent = 520.0;
    for (double x = -extent; x <= extent; x += stripeWidth * 2) {
      canvas.drawRect(
        Rect.fromLTWH(x, -extent, stripeWidth, extent * 2),
        stripePaint,
      );
    }
    canvas.restore();
  }

  // 3. Awan (GRATIS): light blue sky gradient to white with soft fluffy clouds.
  void _paintClouds(Canvas canvas, Rect rect) {
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF6FC3F7),
          Color(0xFFAEDFFC),
          Color(0xFFE9F6FF),
          Color(0xFFFFFFFF),
        ],
        stops: [0.0, 0.45, 0.80, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, skyPaint);

    // Subtle soft distant cloud haze
    _drawCloud(canvas, const Offset(56, 86), 1.05, alpha: 0.72);
    _drawCloud(canvas, const Offset(290, 132), 1.20, alpha: 0.80);
    _drawCloud(canvas, const Offset(150, 215), 0.72, alpha: 0.58);
    _drawCloud(canvas, const Offset(30, 310), 1.0, alpha: 0.75);
    _drawCloud(canvas, const Offset(312, 378), 1.15, alpha: 0.78);
    _drawCloud(canvas, const Offset(112, 470), 1.35, alpha: 0.85);
    _drawCloud(canvas, const Offset(256, 565), 1.45, alpha: 0.90);
    _drawCloud(canvas, const Offset(48, 608), 1.25, alpha: 0.92);
  }

  void _drawCloud(Canvas canvas, Offset center, double scale,
      {double alpha = 0.85}) {
    final shadowPaint = Paint()
      ..color = const Color(0xFF9CD4F7).withValues(alpha: alpha * 0.28);
    final cloudPaint = Paint()..color = Colors.white.withValues(alpha: alpha);

    void drawPuffs(Offset offset, Paint paint) {
      final ox = center.dx + offset.dx;
      final oy = center.dy + offset.dy;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(ox, oy + 12 * scale),
            width: 112 * scale,
            height: 36 * scale,
          ),
          Radius.circular(18 * scale),
        ),
        paint,
      );
      canvas.drawCircle(Offset(ox - 28 * scale, oy + 4 * scale), 24 * scale, paint);
      canvas.drawCircle(Offset(ox - 4 * scale, oy - 10 * scale), 30 * scale, paint);
      canvas.drawCircle(Offset(ox + 26 * scale, oy + 2 * scale), 25 * scale, paint);
    }

    drawPuffs(Offset(0, 5 * scale), shadowPaint);
    drawPuffs(Offset.zero, cloudPaint);
  }

  // 4. Gingham (PREMIUM): light purple #CECBF6 and white woven checks.
  void _paintGingham(Canvas canvas, Rect rect) {
    canvas.drawRect(rect, Paint()..color = Colors.white);

    final bandPaint = Paint()..color = const Color(0xFFCECBF6).withValues(alpha: 0.65);
    const double cell = 45.0;

    for (double y = 0; y < rect.height + cell; y += cell * 2) {
      canvas.drawRect(Rect.fromLTWH(0, y, rect.width, cell), bandPaint);
    }
    for (double x = 0; x < rect.width + cell; x += cell * 2) {
      canvas.drawRect(Rect.fromLTWH(x, 0, cell, rect.height), bandPaint);
    }
  }

  // 5. Bintang (PREMIUM): deep navy #26215C with scattered small & large yellow stars.
  void _paintStars(Canvas canvas, Rect rect) {
    final bgPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -0.25),
        radius: 1.15,
        colors: [
          Color(0xFF342E77),
          Color(0xFF26215C),
          Color(0xFF1D1849),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // Subtle tiny distant starlight dots
    final rng = math.Random(105);
    final tinyDot = Paint()..color = Colors.white.withValues(alpha: 0.45);
    for (int i = 0; i < 42; i++) {
      final dx = rng.nextDouble() * rect.width;
      final dy = rng.nextDouble() * rect.height;
      final r = 0.8 + rng.nextDouble() * 1.6;
      canvas.drawCircle(Offset(dx, dy), r, tinyDot);
    }

    // Curated yellow stars (large + small + sparkles) so composition stays balanced.
    const stars = <(double x, double y, double r, double rot, bool fourPoint)>[
      (52, 62, 18, -0.2, false),
      (148, 44, 10, 0.3, true),
      (284, 78, 22, 0.15, false),
      (218, 128, 12, -0.1, true),
      (84, 168, 11, 0.25, true),
      (320, 188, 14, -0.25, false),
      (34, 246, 16, 0.2, false),
      (164, 232, 9, 0.0, true),
      (272, 276, 19, -0.18, false),
      (98, 338, 20, 0.1, false),
      (212, 368, 11, 0.4, true),
      (326, 356, 12, -0.1, true),
      (42, 438, 13, -0.3, false),
      (148, 456, 16, 0.2, false),
      (288, 476, 21, 0.08, false),
      (226, 528, 11, -0.2, true),
      (68, 548, 22, 0.18, false),
      (176, 588, 13, 0.0, true),
      (318, 594, 15, -0.22, false),
    ];

    for (final s in stars) {
      final color = s.$5 ? const Color(0xFFFFE793) : const Color(0xFFFFD25A);
      final glowPaint = Paint()
        ..color = color.withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      final fillPaint = Paint()..color = color;

      final path = s.$5
          ? _fourPointStarPath(Offset(s.$1, s.$2), s.$3, s.$3 * 0.34, s.$4)
          : _fivePointStarPath(Offset(s.$1, s.$2), s.$3, s.$3 * 0.46, s.$4);
      canvas.drawPath(path, glowPaint);
      canvas.drawPath(path, fillPaint);
    }
  }

  Path _fivePointStarPath(
      Offset center, double outerR, double innerR, double rotation) {
    final path = Path();
    for (int i = 0; i < 10; i++) {
      final r = i.isEven ? outerR : innerR;
      final angle = rotation - math.pi / 2 + i * (math.pi / 5);
      final pt = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    return path;
  }

  Path _fourPointStarPath(
      Offset center, double outerR, double innerR, double rotation) {
    final path = Path();
    for (int i = 0; i < 8; i++) {
      final r = i.isEven ? outerR : innerR;
      final angle = rotation - math.pi / 2 + i * (math.pi / 4);
      final pt = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    return path;
  }

  // 6. Konfeti (PREMIUM): cream #FFF3E0 base with pink, yellow, mint, purple confetti.
  void _paintConfetti(Canvas canvas, Rect rect) {
    canvas.drawRect(rect, Paint()..color = const Color(0xFFFFF3E0));

    const palette = [
      Color(0xFFFF6EC7), // pink
      Color(0xFFFFD25A), // yellow
      Color(0xFF4CC38A), // mint
      Color(0xFFA855F7), // purple
    ];

    final rng = math.Random(2026);
    for (int i = 0; i < 68; i++) {
      final x = rng.nextDouble() * rect.width;
      final y = rng.nextDouble() * rect.height;
      final color = palette[i % palette.length];
      final paint = Paint()..color = color.withValues(alpha: 0.90);
      final angle = rng.nextDouble() * math.pi;
      final shapeKind = i % 3;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      if (shapeKind == 0) {
        // Rounded pill confetti strip
        final w = 14.0 + rng.nextDouble() * 10.0;
        final h = 6.0 + rng.nextDouble() * 2.5;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: w, height: h),
            Radius.circular(h / 2),
          ),
          paint,
        );
      } else if (shapeKind == 1) {
        // Dot
        final r = 4.0 + rng.nextDouble() * 3.5;
        canvas.drawCircle(Offset.zero, r, paint);
      } else {
        // Small rounded triangle
        final s = 6.5 + rng.nextDouble() * 3.5;
        final path = Path()
          ..moveTo(0, -s)
          ..lineTo(s * 0.92, s * 0.72)
          ..lineTo(-s * 0.92, s * 0.72)
          ..close();
        canvas.drawPath(path, paint);
      }
      canvas.restore();
    }
  }

  // 7. Pelangi pastel (PREMIUM): curved pastel rainbow bands on bluish-white base.
  void _paintPastelRainbow(Canvas canvas, Rect rect) {
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFEEF5FF),
          Color(0xFFF6FAFF),
          Color(0xFFE7F1FE),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    const bands = [
      Color(0xFFFFB5D0), // pastel pink
      Color(0xFFFFD6A5), // pastel peach
      Color(0xFFFFF1A8), // pastel yellow
      Color(0xFFA8F0C6), // pastel mint
      Color(0xFFA6D8FF), // pastel sky blue
      Color(0xFFD6BCFA), // pastel lavender
    ];

    const double strokeWidth = 28.0;

    // Lower-left sweeping rainbow arc
    final lowerCenter = Offset(-36, rect.height + 24);
    for (int i = 0; i < bands.length; i++) {
      final radius = 385.0 - i * (strokeWidth - 1);
      canvas.drawCircle(
        lowerCenter,
        radius,
        Paint()
          ..color = bands[i].withValues(alpha: 0.90)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth,
      );
    }

    // Upper-right complementary gentle rainbow arc
    final upperCenter = Offset(rect.width + 70, -48);
    for (int i = 0; i < bands.length; i++) {
      final radius = 250.0 - i * (strokeWidth * 0.78 - 1);
      canvas.drawCircle(
        upperCenter,
        radius,
        Paint()
          ..color = bands[i].withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth * 0.78,
      );
    }
  }

  // 8. Kertas bergrid (PREMIUM): cream base with fine graph grid lines.
  void _paintGridPaper(Canvas canvas, Rect rect) {
    canvas.drawRect(rect, Paint()..color = const Color(0xFFFFF8E8));

    final minorPaint = Paint()
      ..color = const Color(0xFFD4C6AD).withValues(alpha: 0.65)
      ..strokeWidth = 1.0;
    final majorPaint = Paint()
      ..color = const Color(0xFFBFA98A).withValues(alpha: 0.55)
      ..strokeWidth = 1.4;

    const double step = 24.0;
    int col = 0;
    for (double x = 0; x <= rect.width; x += step) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, rect.height),
        col % 4 == 0 ? majorPaint : minorPaint,
      );
      col++;
    }
    int row = 0;
    for (double y = 0; y <= rect.height; y += step) {
      canvas.drawLine(
        Offset(0, y),
        Offset(rect.width, y),
        row % 4 == 0 ? majorPaint : minorPaint,
      );
      row++;
    }
  }

  // 9. Gelombang (PREMIUM): layered waves stacked mint, blue, light purple.
  void _paintWaves(Canvas canvas, Rect rect) {
    // Top mint sky base
    canvas.drawRect(rect, Paint()..color = const Color(0xFFB9F8DB));

    const waveLayers = <(double yBase, double amp, double freq, double phase, Color color)>[
      (92, 22, 1.0, 0.2, Color(0xFF7BEAB9)),
      (168, 24, 1.2, 1.6, Color(0xFF4CC38A)),
      (256, 26, 1.0, 0.8, Color(0xFF7CC4FA)),
      (346, 24, 1.15, 2.3, Color(0xFF60A5FA)),
      (438, 28, 1.0, 1.1, Color(0xFFC4B5FD)),
      (528, 22, 1.25, 2.9, Color(0xFFA78BFA)),
    ];

    for (final layer in waveLayers) {
      final path = Path()..moveTo(0, rect.height);
      const int steps = 40;
      for (int i = 0; i <= steps; i++) {
        final t = i / steps;
        final x = t * rect.width;
        final y = layer.$1 +
            math.sin(t * math.pi * 2 * layer.$3 + layer.$4) * layer.$2;
        path.lineTo(x, y);
      }
      path
        ..lineTo(rect.width, rect.height)
        ..close();

      canvas.drawPath(path, Paint()..color = layer.$5);
    }
  }

  void _paintSubtleGrain(Canvas canvas, Rect rect) {
    final rng = math.Random(77);
    final lightPts = <Offset>[];
    final darkPts = <Offset>[];

    for (int i = 0; i < 420; i++) {
      final pt = Offset(
        rng.nextDouble() * rect.width,
        rng.nextDouble() * rect.height,
      );
      if (i.isEven) {
        lightPts.add(pt);
      } else {
        darkPts.add(pt);
      }
    }

    canvas.drawPoints(
      ui.PointMode.points,
      lightPts,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.05)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPoints(
      ui.PointMode.points,
      darkPts,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.035)
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _PatternPainter oldDelegate) {
    return oldDelegate.template != template;
  }
}
