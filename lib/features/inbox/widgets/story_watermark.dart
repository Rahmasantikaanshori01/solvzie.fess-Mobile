import 'package:flutter/material.dart';
import 'package:mobile/core/constants/typography.dart';

/// Shared bottom watermark widget ("solvzie.fess" + round cat logo) rendered on
/// both [PhonePreview] (Tema, Pratinjau, Story) and [StoryExportCanvas] (PNG).
class StoryWatermark extends StatelessWidget {
  static const String logoAssetPath = 'assets/Solvzie.fess.jpeg';

  const StoryWatermark({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ClipOval(
          child: Image.asset(
            logoAssetPath,
            width: 22,
            height: 22,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          'solvzie.fess',
          style: TextStyle(
            fontFamily: SplashTypography.fontFredoka,
            fontFamilyFallback: SplashTypography.fontFallbackSans,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            decoration: TextDecoration.none,
            shadows: const [
              Shadow(
                color: Color(0x80000000),
                offset: Offset(0, 2),
                blurRadius: 4,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
