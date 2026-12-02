import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:mobile/core/constants/typography.dart';

/// Frosted-glass message bubble rendered inside [PhonePreview] and [StoryExportCanvas].
class StoryMessageBubble extends StatelessWidget {
  final String username;
  final String messageText;
  final String? songDisplay;

  const StoryMessageBubble({
    super.key,
    required this.username,
    required this.messageText,
    this.songDisplay,
  });

  static const List<Shadow> _textShadows = [
    Shadow(
      color: Color(0x40000000), // black @ 0.25 alpha
      blurRadius: 6,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final bool hasSong = songDisplay != null && songDisplay!.trim().isNotEmpty;

    return FractionallySizedBox(
      widthFactor: 0.80,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.30),
                    Colors.white.withValues(alpha: 0.12),
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.40),
                  width: 1.5,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 6.5, 8, 5.5),
                    child: Row(
                      children: [
                        Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.25),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.person,
                            size: 11,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '@$username',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: SplashTypography.fontFredoka,
                                  fontFamilyFallback:
                                      SplashTypography.fontFallbackSans,
                                  fontSize: 8.0,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  shadows: _textShadows,
                                ),
                              ),
                              Text(
                                'kirimi aku pesan anonim!',
                                style: TextStyle(
                                  fontFamily: SplashTypography.fontFredoka,
                                  fontFamilyFallback:
                                      SplashTypography.fontFallbackSans,
                                  fontSize: 6.0,
                                  color: Colors.white.withValues(alpha: 0.90),
                                  shadows: _textShadows,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.25),
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 9.5,
                    ),
                    child: Text(
                      messageText,
                      style: TextStyle(
                        fontFamily: SplashTypography.fontSpaceMono,
                        fontFamilyFallback: SplashTypography.fontFallbackMono,
                        fontSize: 7.6,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.4,
                        shadows: _textShadows,
                      ),
                    ),
                  ),
                  if (hasSong) ...[
                    Container(
                      width: double.infinity,
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      color: Colors.white.withValues(alpha: 0.18),
                      child: Row(
                        children: [
                          const Text(
                            '♫',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9.0,
                              shadows: _textShadows,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              songDisplay!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: SplashTypography.fontSpaceMono,
                                fontFamilyFallback:
                                    SplashTypography.fontFallbackMono,
                                fontSize: 6.8,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                shadows: _textShadows,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
