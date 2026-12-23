import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Exact Flutter reproduction of `PremiumHeroArt` + `PremiumStar` from
/// `DesignMobileNew/src/App.tsx` (lines 1847–1882).
class PremiumHeroArt extends StatelessWidget {
  const PremiumHeroArt({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(132, 144),
      painter: _PremiumHeroArtPainter(),
    );
  }
}

class _PremiumHeroArtPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 132.0;
    final sy = size.height / 144.0;
    final s = math.min(sx, sy);

    canvas.save();
    canvas.translate((size.width - 132.0 * s) / 2, (size.height - 144.0 * s) / 2);
    canvas.scale(s, s);

    // 1. Ground shadow ellipse: cx=75, cy=115, rx=42, ry=9, fill=#6e45a4, opacity=.18
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(75, 115), width: 84, height: 18),
      Paint()..color = const Color(0xFF6E45A4).withValues(alpha: 0.18),
    );

    // 2. Rotated 3D purple gift box: transform="rotate(15 81 85)"
    canvas.save();
    canvas.translate(81, 85);
    canvas.rotate(15 * math.pi / 180);
    canvas.translate(-81, -85);

    // Base extrusion: rect x=47 y=54 w=69 h=60 rx=12 fill=#613caf
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(47, 54, 69, 60),
        const Radius.circular(12),
      ),
      Paint()..color = const Color(0xFF613CAF),
    );
    // Body: rect x=47 y=50 w=69 h=60 rx=12 fill=#7C5CFC stroke=white w=2
    final bodyRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(47, 50, 69, 60),
      const Radius.circular(12),
    );
    canvas.drawRRect(bodyRect, Paint()..color = const Color(0xFF7C5CFC));
    // Vertical pink ribbon on body: x=77 y=53 w=10 h=55
    canvas.drawRect(
      const Rect.fromLTWH(77, 53, 10, 55),
      Paint()..color = const Color(0xFFF9A8C4),
    );
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // Lid: rect x=42 y=45 w=79 h=17 rx=7 fill=#9c84ff stroke=white w=2
    final lidRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(42, 45, 79, 17),
      const Radius.circular(7),
    );
    canvas.drawRRect(lidRect, Paint()..color = const Color(0xFF9C84FF));
    // Vertical pink ribbon on lid: x=77 y=46 w=10 h=15
    canvas.drawRect(
      const Rect.fromLTWH(77, 46, 10, 15),
      Paint()..color = const Color(0xFFF9A8C4),
    );
    canvas.drawRRect(
      lidRect,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.restore();

    // 3. Rotated yellow sticky note: transform="rotate(-13 30 33)"
    canvas.save();
    canvas.translate(30, 33);
    canvas.rotate(-13 * math.pi / 180);
    canvas.translate(-30, -33);
    final notePath = Path()
      ..moveTo(21, 24)
      ..lineTo(40, 24)
      ..lineTo(40, 39)
      ..lineTo(35, 44)
      ..lineTo(21, 44)
      ..close();
    canvas.drawPath(notePath, Paint()..color = const Color(0xFFFFD166));
    canvas.drawPath(
      notePath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
    final noteLines = Paint()
      ..color = const Color(0xFF985323)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(26, 30), const Offset(35, 30), noteLines);
    canvas.drawLine(const Offset(26, 35), const Offset(32, 35), noteLines);
    canvas.restore();

    // 4. Magenta 4-point sparkle: (111,18) r=8
    _drawFourPointStar(
      canvas,
      cx: 111,
      cy: 26,
      r: 8,
      fill: const Color(0xFFD946EF),
      stroke: Colors.white,
      strokeWidth: 1.5,
    );

    // 5. Purple 4-point sparkle: (22,90) r=6
    _drawFourPointStar(
      canvas,
      cx: 22,
      cy: 96,
      r: 6,
      fill: const Color(0xFF9561E0),
    );

    // 6. Green confetti dot: cx=116 cy=122 r=3 #4CC38A
    canvas.drawCircle(
      const Offset(116, 122),
      3,
      Paint()..color = const Color(0xFF4CC38A),
    );

    // 7. Smiling 3D Star (PremiumStar): top=18%, right=18%, width=58% (~76.5px), -12deg
    final starSize = 132.0 * 0.58;
    final starLeft = 132.0 * (1 - 0.18) - starSize;
    final starTop = 144.0 * 0.18;
    canvas.save();
    canvas.translate(starLeft + starSize / 2, starTop + starSize / 2);
    canvas.rotate(-12 * math.pi / 180);
    canvas.scale(starSize / 96.0, starSize / 96.0);
    canvas.translate(-48, -48);
    // Drop shadow: 0 4px 2px #70419644
    canvas.save();
    canvas.translate(0, 4);
    canvas.drawPath(
      _buildStarBodyPath(dy: 5),
      Paint()
        ..color = const Color(0xFF704196).withValues(alpha: 0.27)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.restore();
    _paintPremiumStar(canvas);
    canvas.restore();

    canvas.restore();
  }

  void _drawFourPointStar(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required Color fill,
    Color? stroke,
    double strokeWidth = 0,
  }) {
    final path = Path()
      ..moveTo(cx, cy - r)
      ..quadraticBezierTo(cx, cy, cx + r, cy)
      ..quadraticBezierTo(cx, cy, cx, cy + r)
      ..quadraticBezierTo(cx, cy, cx - r, cy)
      ..quadraticBezierTo(cx, cy, cx, cy - r)
      ..close();
    canvas.drawPath(path, Paint()..color = fill);
    if (stroke != null && strokeWidth > 0) {
      canvas.drawPath(
        path,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth,
      );
    }
  }

  Path _buildStarBodyPath({double dy = 0}) {
    // SVG path: M48 (7+dy) c3 0 5 2 7 6 l9 18 20 3 c8 1 10 8 4 14 L73 (63+dy) l3 18
    // c1 7-5 10-11 7 l-17-9-17 9 c-6 3-12 0-11-7 l3-18 L8 (48+dy) c-6-6-4-13 4-14 l20-3 9-18 c2-4 4-6 7-6Z
    return Path()
      ..moveTo(48, 7 + dy)
      ..relativeCubicTo(3, 0, 5, 2, 7, 6)
      ..relativeLineTo(9, 18)
      ..relativeLineTo(20, 3)
      ..relativeCubicTo(8, 1, 10, 8, 4, 14)
      ..lineTo(73, 63 + dy)
      ..relativeLineTo(3, 18)
      ..relativeCubicTo(1, 7, -5, 10, -11, 7)
      ..relativeLineTo(-17, -9)
      ..relativeLineTo(-17, 9)
      ..relativeCubicTo(-6, 3, -12, 0, -11, -7)
      ..relativeLineTo(3, -18)
      ..lineTo(8, 48 + dy)
      ..relativeCubicTo(-6, -6, -4, -13, 4, -14)
      ..relativeLineTo(20, -3)
      ..relativeLineTo(9, -18)
      ..relativeCubicTo(2, -4, 4, -6, 7, -6)
      ..close();
  }

  void _paintPremiumStar(Canvas canvas) {
    // 3D extruded base (#ca722c) shifted down 5px
    canvas.drawPath(
      _buildStarBodyPath(dy: 5),
      Paint()..color = const Color(0xFFCA722C),
    );
    // Main star body (#ffb44e) with white 3px stroke
    final body = _buildStarBodyPath();
    canvas.drawPath(body, Paint()..color = const Color(0xFFFFB44E));
    canvas.drawPath(
      body,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
    // Inner yellow star: m48 16 12 24 23 1-17 17 4 23-22-11-22 11 4-23-17-17 24-4Z
    final inner = Path()
      ..moveTo(48, 16)
      ..relativeLineTo(12, 24)
      ..relativeLineTo(23, 1)
      ..relativeLineTo(-17, 17)
      ..relativeLineTo(4, 23)
      ..relativeLineTo(-22, -11)
      ..relativeLineTo(-22, 11)
      ..relativeLineTo(4, -23)
      ..relativeLineTo(-17, -17)
      ..relativeLineTo(24, -4)
      ..close();
    canvas.drawPath(inner, Paint()..color = const Color(0xFFFFD166));
    // Highlight strokes (#fff4c7)
    final hi = Paint()
      ..color = const Color(0xFFFFF4C7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(38, 37), const Offset(46, 20), hi);
    canvas.drawLine(const Offset(16, 42), const Offset(29, 40), hi);
    // Eyes & smile (#673a38)
    final face = Paint()
      ..color = const Color(0xFF673A38)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(38, 51), const Offset(38, 55), face);
    canvas.drawLine(const Offset(58, 51), const Offset(58, 55), face);
    final smile = Path()
      ..moveTo(43, 57)
      ..quadraticBezierTo(48, 63, 53, 57);
    canvas.drawPath(smile, face);
    // Rosy cheeks (#e77e56)
    final cheek = Paint()
      ..color = const Color(0xFFE77E56)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(32, 59), const Offset(36, 59), cheek);
    canvas.drawLine(const Offset(56, 59), const Offset(60, 59), cheek);
  }

  @override
  bool shouldRepaint(covariant _PremiumHeroArtPainter oldDelegate) => false;
}

enum PremiumGlyph { image, dice, gift, bulb, music, sparkle }

/// Exact crisp 24x24 line-art icons matching `DesignMobileNew/src/App.tsx`
/// and `DesignMobileNew/src/components.tsx`.
class PremiumFeatureGlyph extends StatelessWidget {
  final PremiumGlyph glyph;
  final Color color;
  final double size;

  const PremiumFeatureGlyph({
    super.key,
    required this.glyph,
    required this.color,
    this.size = 21,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _PremiumGlyphPainter(glyph: glyph, color: color),
    );
  }
}

class _PremiumGlyphPainter extends CustomPainter {
  final PremiumGlyph glyph;
  final Color color;

  const _PremiumGlyphPainter({required this.glyph, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s, s);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (glyph) {
      case PremiumGlyph.image:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 4, 18, 16),
            const Radius.circular(2),
          ),
          stroke,
        );
        canvas.drawCircle(const Offset(9, 10), 2, stroke);
        final mountain = Path()
          ..moveTo(3, 17)
          ..relativeLineTo(5, -4)
          ..relativeLineTo(4, 3)
          ..relativeLineTo(3, -2)
          ..relativeLineTo(6, 5);
        canvas.drawPath(mountain, stroke);
      case PremiumGlyph.dice:
        canvas.save();
        canvas.translate(12, 12);
        canvas.rotate(12 * math.pi / 180);
        canvas.translate(-12, -12);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(4, 4, 16, 16),
            const Radius.circular(4),
          ),
          stroke,
        );
        final dotPaint = Paint()..color = color;
        canvas.drawCircle(const Offset(8.5, 8.5), 1.35, dotPaint);
        canvas.drawCircle(const Offset(12, 12), 1.35, dotPaint);
        canvas.drawCircle(const Offset(15.5, 15.5), 1.35, dotPaint);
        canvas.restore();
      case PremiumGlyph.gift:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 7, 18, 4),
            const Radius.circular(1),
          ),
          stroke,
        );
        final box = Path()
          ..moveTo(5, 11)
          ..lineTo(5, 20)
          ..lineTo(19, 20)
          ..lineTo(19, 11)
          ..moveTo(12, 7)
          ..lineTo(12, 20);
        canvas.drawPath(box, stroke);
        final bowL = Path()
          ..moveTo(12, 7)
          ..lineTo(8.5, 7)
          ..arcToPoint(
            const Offset(11, 4.5),
            radius: const Radius.circular(2.5),
          )
          ..lineTo(12, 7);
        final bowR = Path()
          ..moveTo(12, 7)
          ..lineTo(15.5, 7)
          ..arcToPoint(
            const Offset(13, 4.5),
            radius: const Radius.circular(2.5),
            clockwise: false,
          )
          ..lineTo(12, 7);
        canvas.drawPath(bowL, stroke);
        canvas.drawPath(bowR, stroke);
      case PremiumGlyph.bulb:
        canvas.drawLine(const Offset(9, 18), const Offset(15, 18), stroke);
        canvas.drawLine(const Offset(10, 21), const Offset(14, 21), stroke);
        final bulb = Path()
          ..moveTo(10, 18)
          ..cubicTo(10, 17, 9.3, 16.3, 8.6, 15.6)
          ..arcToPoint(
            const Offset(18, 8.5),
            radius: const Radius.circular(6),
            largeArc: true,
          )
          ..cubicTo(18, 10.1, 17.4, 11.5, 16.4, 12.6)
          ..cubicTo(15.7, 13.3, 15, 14.0, 15, 15.0)
          ..lineTo(15, 18);
        canvas.drawPath(bulb, stroke);
      case PremiumGlyph.music:
        final stems = Path()
          ..moveTo(9, 18)
          ..lineTo(9, 5)
          ..lineTo(20, 3)
          ..lineTo(20, 16);
        canvas.drawPath(stems, stroke);
        canvas.drawCircle(const Offset(6, 18), 3, stroke);
        canvas.drawCircle(const Offset(17, 16), 3, stroke);
      case PremiumGlyph.sparkle:
        final sp1 = Path()
          ..moveTo(12, 2)
          ..lineTo(13.5, 7.5)
          ..lineTo(19, 9)
          ..lineTo(13.5, 10.5)
          ..lineTo(12, 16)
          ..lineTo(10.5, 10.5)
          ..lineTo(5, 9)
          ..lineTo(10.5, 7.5)
          ..close();
        final sp2 = Path()
          ..moveTo(19, 15)
          ..lineTo(19.7, 17.3)
          ..lineTo(22, 18)
          ..lineTo(19.7, 18.7)
          ..lineTo(19, 21)
          ..lineTo(18.3, 18.7)
          ..lineTo(16, 18)
          ..lineTo(18.3, 17.3)
          ..close();
        canvas.drawPath(sp1, stroke);
        canvas.drawPath(sp2, stroke);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PremiumGlyphPainter oldDelegate) =>
      oldDelegate.glyph != glyph || oldDelegate.color != color;
}

/// Exact Flutter reproduction of `PremiumCrown` SVG from
/// `DesignMobileNew/src/App.tsx` (lines 2007–2033).
class PremiumCrown extends StatelessWidget {
  final double width;

  const PremiumCrown({super.key, this.width = 70});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(width, width * (148.0 / 180.0)),
      painter: _PremiumCrownPainter(),
    );
  }
}

class _PremiumCrownPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 180.0;
    canvas.save();
    canvas.scale(s, s);

    // Subtle solid drop shadow matching drop-shadow-[0_3px_0_#cfb1ee]
    canvas.save();
    canvas.translate(0, 6);
    final shadowPath = _crownBackPath();
    canvas.drawPath(shadowPath, Paint()..color = const Color(0xFFCFB1EE));
    canvas.restore();

    // 1. Extruded dark brown base with thick cream stroke (#fff4d1, width 12)
    final backPath = _crownBackPath();
    canvas.drawPath(
      backPath,
      Paint()
        ..color = const Color(0xFFFFF4D1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(backPath, Paint()..color = const Color(0xFFB86417));

    // 2. Main golden face gradient (#fff5a5 -> #ffda59 -> #f6a522)
    final facePath = Path()
      ..moveTo(42, 113)
      ..lineTo(24, 56)
      ..relativeLineTo(37, 12)
      ..relativeLineTo(29, -50)
      ..relativeLineTo(29, 50)
      ..relativeLineTo(37, -12)
      ..relativeLineTo(-18, 57)
      ..close();
    final facePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: [0.0, 0.48, 1.0],
        colors: [
          Color(0xFFFFF5A5),
          Color(0xFFFFDA59),
          Color(0xFFF6A522),
        ],
      ).createShader(const Rect.fromLTWH(24, 18, 132, 95));
    canvas.drawPath(facePath, facePaint);
    canvas.drawPath(
      facePath,
      Paint()
        ..color = const Color(0xFFF6B63B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );

    // 3. Light facets (#fff4a5 opacity 0.53)
    final lightFacet = Path()
      ..moveTo(61, 68)
      ..relativeLineTo(10, 41)
      ..relativeLineTo(-25, 2)
      ..relativeLineTo(-16, -48)
      ..close()
      ..moveTo(90, 20)
      ..relativeLineTo(21, 87)
      ..lineTo(71, 107)
      ..close();
    canvas.drawPath(
      lightFacet,
      Paint()..color = const Color(0xFFFFF4A5).withValues(alpha: 0.53),
    );

    // 4. Right shaded facet (#ed9617 opacity 0.45)
    final shadeFacet = Path()
      ..moveTo(119, 68)
      ..relativeLineTo(-8, 39)
      ..relativeLineTo(24, 3)
      ..relativeLineTo(15, -45)
      ..close();
    canvas.drawPath(
      shadeFacet,
      Paint()..color = const Color(0xFFED9617).withValues(alpha: 0.45),
    );

    // 5. Specular highlight strokes (#fff5c1 width 4)
    final hiPaint = Paint()
      ..color = const Color(0xFFFFF5C1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(35, 69), const Offset(47, 104), hiPaint);
    canvas.drawLine(const Offset(57, 69), const Offset(72, 41), hiPaint);

    // 6. Curved bottom band gradient (#fff3a2 -> #ffcb41 -> #e59013)
    final bandPath = Path()
      ..moveTo(42, 111)
      ..quadraticBezierTo(85, 104, 138, 111)
      ..relativeLineTo(-3, 13)
      ..quadraticBezierTo(86, 131, 46, 124)
      ..close();
    final bandPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: [0.0, 0.54, 1.0],
        colors: [
          Color(0xFFFFF3A2),
          Color(0xFFFFCB41),
          Color(0xFFE59013),
        ],
      ).createShader(const Rect.fromLTWH(42, 104, 96, 27));
    canvas.drawPath(bandPath, bandPaint);
    canvas.drawPath(
      bandPath,
      Paint()
        ..color = const Color(0xFFEA9D1E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Band highlight arc (#fff5b3)
    final bandArc = Path()
      ..moveTo(50, 114)
      ..quadraticBezierTo(94, 109, 130, 114);
    canvas.drawPath(
      bandArc,
      Paint()
        ..color = const Color(0xFFFFF5B3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    // 7. Three crown tip beads
    for (final c in const [Offset(24, 55), Offset(90, 21), Offset(156, 55)]) {
      canvas.drawCircle(
        c,
        10,
        Paint()
          ..color = const Color(0xFFFFF4D1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
      canvas.drawCircle(
        c,
        10,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.3, -0.5),
            radius: 0.78,
            stops: [0.0, 0.59, 1.0],
            colors: [
              Color(0xFFFFF7BD),
              Color(0xFFFFD254),
              Color(0xFFEC9615),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: 10)),
      );
    }

    canvas.restore();
  }

  Path _crownBackPath() {
    // M42 121 24 62l37 11 29-52 29 52 37-11-18 59c-3 12-93 12-96 0Z
    return Path()
      ..moveTo(42, 121)
      ..lineTo(24, 62)
      ..relativeLineTo(37, 11)
      ..relativeLineTo(29, -52)
      ..relativeLineTo(29, 52)
      ..relativeLineTo(37, -11)
      ..relativeLineTo(-18, 59)
      ..relativeCubicTo(-3, 12, -93, 12, -96, 0)
      ..close();
  }

  @override
  bool shouldRepaint(covariant _PremiumCrownPainter oldDelegate) => false;
}

/// Crisp upload tray icon matching `DesignMobileNew/src/App.tsx` (line 2117).
class PremiumUploadIcon extends StatelessWidget {
  final Color color;
  final double size;

  const PremiumUploadIcon({
    super.key,
    this.color = const Color(0xFF523593),
    this.size = 22,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _PremiumUploadIconPainter(color: color),
    );
  }
}

class _PremiumUploadIconPainter extends CustomPainter {
  final Color color;

  const _PremiumUploadIconPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s, s);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(12, 15)
      ..lineTo(12, 3)
      ..moveTo(8, 7)
      ..lineTo(12, 3)
      ..lineTo(16, 7)
      ..moveTo(4, 15)
      ..lineTo(4, 20)
      ..lineTo(20, 20)
      ..lineTo(20, 15);
    canvas.drawPath(path, p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PremiumUploadIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Draws a rounded dashed border matching CSS `border: 2px dashed #a785d8`.
class DashedRRectBox extends StatelessWidget {
  final Color color;
  final Color backgroundColor;
  final double strokeWidth;
  final double radius;
  final double dashLength;
  final double dashGap;
  final Widget child;

  const DashedRRectBox({
    super.key,
    required this.color,
    required this.backgroundColor,
    this.strokeWidth = 2.0,
    this.radius = 18.0,
    this.dashLength = 5.5,
    this.dashGap = 4.0,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedRRectPainter(
        color: color,
        backgroundColor: backgroundColor,
        strokeWidth: strokeWidth,
        radius: radius,
        dashLength: dashLength,
        dashGap: dashGap,
      ),
      child: child,
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  final Color color;
  final Color backgroundColor;
  final double strokeWidth;
  final double radius;
  final double dashLength;
  final double dashGap;

  const _DashedRRectPainter({
    required this.color,
    required this.backgroundColor,
    required this.strokeWidth,
    required this.radius,
    required this.dashLength,
    required this.dashGap,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(strokeWidth / 2),
      Radius.circular(radius),
    );
    canvas.drawRRect(rrect, Paint()..color = backgroundColor);

    final path = Path()..addRRect(rrect);
    final dashPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    for (final metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dashLength, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), dashPaint);
        distance = next + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.backgroundColor != backgroundColor ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.radius != radius;
}
