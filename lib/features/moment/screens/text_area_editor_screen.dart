import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';
import 'package:mobile/features/inbox/widgets/inbox_header.dart';
import 'package:mobile/features/moment/models/moment_models.dart';
import 'package:mobile/features/moment/widgets/moment_card_canvas.dart';

enum _DragHandle { move, nw, ne, sw, se }

/// Interactive "ATUR / AREA TEKS" screen faithfully ported from `TextAreaEditor`
/// in `DesignMobileNew/src/MomentCard.tsx`.
///
/// Lets owners drag and corner-resize the yellow dashed text box over their
/// cropped 9:16 template image, pick text color (`Gelap`/`Terang`) and
/// alignment (`Kiri`/`Tengah`/`Kanan`) with a live sample wish preview.
class TextAreaEditorScreen extends StatefulWidget {
  final MomentUserTemplate template;
  final int occasionIndex;
  final String sampleTitle;

  const TextAreaEditorScreen({
    super.key,
    required this.template,
    this.occasionIndex = 0,
    this.sampleTitle = 'Selamat ulang tahun!',
  });

  /// Clamps drag/resize adjustments within `MomentTextSettings` safe bounds.
  static Rect adjustRelativeBox(
    Rect box, {
    required double dxFrac,
    required double dyFrac,
    required String handle,
  }) {
    if (handle == 'move') {
      final nextLeft = (box.left + dxFrac).clamp(
        MomentTextSettings.minLeft,
        MomentTextSettings.maxRight - box.width,
      );
      final nextTop = (box.top + dyFrac).clamp(
        MomentTextSettings.minTop,
        MomentTextSettings.maxBottom - box.height,
      );
      return Rect.fromLTWH(nextLeft, nextTop, box.width, box.height);
    }

    double left = box.left;
    double top = box.top;
    double right = box.right;
    double bottom = box.bottom;

    if (handle.endsWith('w')) {
      left = (left + dxFrac).clamp(
        MomentTextSettings.minLeft,
        right - MomentTextSettings.minWidth,
      );
    } else {
      right = (right + dxFrac).clamp(
        left + MomentTextSettings.minWidth,
        MomentTextSettings.maxRight,
      );
    }

    if (handle.startsWith('n')) {
      top = (top + dyFrac).clamp(
        MomentTextSettings.minTop,
        bottom - MomentTextSettings.minHeight,
      );
    } else {
      bottom = (bottom + dyFrac).clamp(
        top + MomentTextSettings.minHeight,
        MomentTextSettings.maxBottom,
      );
    }

    return Rect.fromLTRB(left, top, right, bottom);
  }

  @override
  State<TextAreaEditorScreen> createState() => _TextAreaEditorScreenState();
}

class _TextAreaEditorScreenState extends State<TextAreaEditorScreen> {
  static const String _sampleWishText =
      'Semoga semua mimpimu tercapai tahun ini!';

  late MomentTextSettings _settings = widget.template.settings;

  void _applyHandleDelta(_DragHandle handle, Offset deltaPx, Size stageSize) {
    if (stageSize.width <= 0 || stageSize.height <= 0) return;
    final dxFrac = deltaPx.dx / stageSize.width;
    final dyFrac = deltaPx.dy / stageSize.height;
    setState(() {
      _settings = _settings.copyWith(
        box: TextAreaEditorScreen.adjustRelativeBox(
          _settings.box,
          dxFrac: dxFrac,
          dyFrac: dyFrac,
          handle: handle.name,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final compositionWidth = screenWidth > 430.0 ? 430.0 : screenWidth;
    final stageMaxWidth = ((screenHeight - 290.0) * 0.5625).clamp(205.0, 282.0);

    return Scaffold(
      backgroundColor: SplashColors.tealDeep,
      body: Center(
        child: SizedBox(
          width: compositionWidth,
          height: double.infinity,
          child: InboxGridBackground(
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                    child: InboxBackHeader(
                      title: 'ATUR',
                      pill: 'AREA TEKS',
                      onBack: () => Navigator.of(context).pop(),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      child: Column(
                        children: [
                          // 9:16 draggable/resizable stage
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: stageMaxWidth,
                            ),
                            child: AspectRatio(
                              aspectRatio: 9 / 16,
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final stageSize = Size(
                                    constraints.maxWidth,
                                    constraints.maxHeight,
                                  );
                                  final boxRect = _settings.resolveForSize(
                                    stageSize,
                                  );

                                  return Container(
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEDE1CB),
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Colors.white,
                                          spreadRadius: 3,
                                        ),
                                      ],
                                    ),
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      fit: StackFit.expand,
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          child: MomentCardPreviewCanvas(
                                            occasionIndex: widget.occasionIndex,
                                            title: widget.sampleTitle,
                                            wishText: _sampleWishText,
                                            templateMode:
                                                MomentTemplateMode.photo,
                                            photoBytes: widget.template.bytes,
                                            textSettings: _settings,
                                            borderRadius: 16,
                                            showBorderAndShadow: false,
                                          ),
                                        ),
                                        // Yellow dashed selection frame + drag target
                                        Positioned.fromRect(
                                          rect: boxRect,
                                          child: _DashedSelectionBox(
                                            onMoveDelta: (d) =>
                                                _applyHandleDelta(
                                                  _DragHandle.move,
                                                  d,
                                                  stageSize,
                                                ),
                                          ),
                                        ),
                                        // 4 corner 44x44 resize touch targets
                                        _buildCornerHandle(
                                          handle: _DragHandle.nw,
                                          center: boxRect.topLeft,
                                          stageSize: stageSize,
                                        ),
                                        _buildCornerHandle(
                                          handle: _DragHandle.ne,
                                          center: boxRect.topRight,
                                          stageSize: stageSize,
                                        ),
                                        _buildCornerHandle(
                                          handle: _DragHandle.sw,
                                          center: boxRect.bottomLeft,
                                          stageSize: stageSize,
                                        ),
                                        _buildCornerHandle(
                                          handle: _DragHandle.se,
                                          center: boxRect.bottomRight,
                                          stageSize: stageSize,
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Controls card
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 382),
                            child: Container(
                              padding: const EdgeInsets.all(14),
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
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const Text(
                                    'Geser dan atur kotak di bagian kosong gambar. Pesan akan ditulis di dalamnya.',
                                    style: TextStyle(
                                      fontFamily: SplashTypography.fontInter,
                                      fontFamilyFallback:
                                          SplashTypography.fontFallbackSans,
                                      fontSize: 13.5,
                                      height: 1.35,
                                      color: Color(0xFF53436A),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'Warna teks',
                                    style: TextStyle(
                                      fontFamily: SplashTypography.fontInter,
                                      fontFamilyFallback:
                                          SplashTypography.fontFallbackSans,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: SplashColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _PillChoiceButton(
                                          label: 'Gelap',
                                          selected:
                                              _settings.colorMode ==
                                              MomentTextColorMode.dark,
                                          onTap: () => setState(() {
                                            _settings = _settings.copyWith(
                                              colorMode:
                                                  MomentTextColorMode.dark,
                                            );
                                          }),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _PillChoiceButton(
                                          label: 'Terang',
                                          selected:
                                              _settings.colorMode ==
                                              MomentTextColorMode.light,
                                          onTap: () => setState(() {
                                            _settings = _settings.copyWith(
                                              colorMode:
                                                  MomentTextColorMode.light,
                                            );
                                          }),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'Rata teks',
                                    style: TextStyle(
                                      fontFamily: SplashTypography.fontInter,
                                      fontFamilyFallback:
                                          SplashTypography.fontFallbackSans,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: SplashColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _PillChoiceButton(
                                          label: 'Kiri',
                                          selected:
                                              _settings.align ==
                                              MomentTextAlign.left,
                                          onTap: () => setState(() {
                                            _settings = _settings.copyWith(
                                              align: MomentTextAlign.left,
                                            );
                                          }),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _PillChoiceButton(
                                          label: 'Tengah',
                                          selected:
                                              _settings.align ==
                                              MomentTextAlign.center,
                                          onTap: () => setState(() {
                                            _settings = _settings.copyWith(
                                              align: MomentTextAlign.center,
                                            );
                                          }),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _PillChoiceButton(
                                          label: 'Kanan',
                                          selected:
                                              _settings.align ==
                                              MomentTextAlign.right,
                                          onTap: () => setState(() {
                                            _settings = _settings.copyWith(
                                              align: MomentTextAlign.right,
                                            );
                                          }),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Bottom footer with Simpan template + Batal
                  Container(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      12,
                      16,
                      18 + MediaQuery.paddingOf(context).bottom,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF154F65),
                      border: Border(
                        top: BorderSide(
                          color: SplashColors.white.withValues(alpha: 0.25),
                        ),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _EditorActionButton(
                          label: 'Simpan template',
                          leadingIcon: Icons.check_rounded,
                          onPressed: () {
                            Navigator.of(context).pop(
                              widget.template.copyWith(settings: _settings),
                            );
                          },
                        ),
                        const SizedBox(height: 10),
                        _EditorActionButton(
                          label: 'Batal',
                          outline: true,
                          onPressed: () => Navigator.of(context).pop(),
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
    );
  }

  Widget _buildCornerHandle({
    required _DragHandle handle,
    required Offset center,
    required Size stageSize,
  }) {
    return Positioned(
      left: center.dx - 22,
      top: center.dy - 22,
      width: 44,
      height: 44,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanUpdate: (details) =>
            _applyHandleDelta(handle, details.delta, stageSize),
        child: Center(
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: const Color(0xFFFFD166),
              borderRadius: BorderRadius.circular(2),
              border: Border.all(color: const Color(0xFF392E21), width: 1.2),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedSelectionBox extends StatelessWidget {
  final ValueChanged<Offset> onMoveDelta;

  const _DashedSelectionBox({required this.onMoveDelta});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanUpdate: (details) => onMoveDelta(details.delta),
      child: CustomPaint(
        painter: _YellowSelectionBoxPainter(),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: -24,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD166),
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: const [
                      BoxShadow(color: Color(0xFF392E21), spreadRadius: 1),
                    ],
                  ),
                  child: const Text(
                    'Area teks',
                    style: TextStyle(
                      fontFamily: SplashTypography.fontSpaceMono,
                      fontFamilyFallback: SplashTypography.fontFallbackMono,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF32240B),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _YellowSelectionBoxPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Outer dark 1px outline so yellow dashes stay visible on pale templates.
    canvas.drawRect(
      rect.inflate(0.5),
      Paint()
        ..color = const Color(0xFF392E21)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    final dashPaint = Paint()
      ..color = const Color(0xFFFFD166)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    final path = Path()..addRect(rect);
    const dash = 6.0;
    const gap = 4.0;
    for (final metric in path.computeMetrics()) {
      double d = 0;
      while (d < metric.length) {
        final end = math.min(d + dash, metric.length);
        canvas.drawPath(metric.extractPath(d, end), dashPaint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _YellowSelectionBoxPainter oldDelegate) => false;
}

class _PillChoiceButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PillChoiceButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Material(
        color: selected ? const Color(0xFF6433B0) : Colors.white,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? const Color(0xFF6433B0) : const Color(0xFFDED0F0),
            width: 2,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: SplashTypography.fontFredoka,
                fontFamilyFallback: SplashTypography.fontFallbackSans,
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : const Color(0xFF5426A1),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EditorActionButton extends StatelessWidget {
  final String label;
  final IconData? leadingIcon;
  final bool outline;
  final VoidCallback onPressed;

  const _EditorActionButton({
    required this.label,
    this.leadingIcon,
    this.outline = false,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 48,
      decoration: BoxDecoration(
        gradient: outline
            ? null
            : const LinearGradient(
                begin: Alignment(-0.94, -0.34),
                end: Alignment(0.94, 0.34),
                colors: [Color(0xFF733AD2), Color(0xFF345DBD)],
              ),
        color: outline ? const Color(0xFFE9DFFF) : null,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: outline ? const Color(0xFF513076) : const Color(0xFF302873),
            offset: const Offset(0, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(999),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (leadingIcon != null) ...[
                Icon(
                  leadingIcon,
                  size: 20,
                  color: outline ? const Color(0xFF482263) : Colors.white,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontFamily: SplashTypography.fontFredoka,
                  fontFamilyFallback: SplashTypography.fontFallbackSans,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: outline ? const Color(0xFF482263) : Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
