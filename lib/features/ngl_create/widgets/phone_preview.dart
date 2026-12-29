import 'package:flutter/material.dart';
import 'package:mobile/features/inbox/widgets/story_export_canvas.dart';
import 'package:mobile/features/ngl_create/models/ngl_draft.dart';
import 'package:mobile/features/ngl_create/models/pattern_templates.dart';
import 'package:mobile/features/ngl_create/services/image_picker_service.dart';

/// 9:16 phone mockup preview frame used in Tema, Pratinjau, and Story screens.
///
/// Wraps [StoryExportCanvas] (`360x640`) inside a [FittedBox] so background,
/// frosted-glass bubble, positioning, and watermark scale proportionally and
/// match the exported PNG identically.
class PhonePreview extends StatelessWidget {
  final BackgroundType backgroundType;
  final PickedTemplateImage? photo;
  final GradientPreset gradientKey;
  final PatternTemplate? patternTemplate;
  final BubblePosition bubblePosition;
  final Widget child;
  final bool showLogo;

  const PhonePreview({
    super.key,
    required this.backgroundType,
    this.photo,
    required this.gradientKey,
    this.patternTemplate,
    required this.bubblePosition,
    required this.child,
    this.showLogo = true,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 196,
        height: 348, // 9:16 aspect ratio
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white, width: 4.0),
          boxShadow: const [
            BoxShadow(
              color: Color(0x60000000),
              offset: Offset(0, 10),
              blurRadius: 18,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: FittedBox(
            fit: BoxFit.cover,
            child: StoryExportCanvas(
              backgroundType: backgroundType,
              photo: photo,
              gradientKey: gradientKey,
              patternTemplate: patternTemplate,
              bubblePosition: bubblePosition,
              showLogo: showLogo,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
