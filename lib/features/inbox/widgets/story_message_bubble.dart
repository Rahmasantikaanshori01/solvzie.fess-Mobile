import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';
import 'package:mobile/features/inbox/models/song_request.dart';

/// Story message bubble rendered inside [PhonePreview] and [StoryExportCanvas].
///
/// Follows the exact `glass` variant of `MessageBubble` in
/// `DesignMobileNew/src/components.tsx` and `DesignMobileNew/src/index.css`:
/// - Outer container: `bg-white/65`, `backdrop-blur-md` (`sigma: 12`),
///   `2px solid white`, `border-radius: 17px`, hard drop shadow
///   `0 5px 0 rgba(30, 27, 58, 0.25)`.
/// - Header row: `bg-white/35`, `#D9D9E1 -> #F4F3F7` avatar circle with
///   `#AAA4B5` silhouette, and `#1E1B3A` ink text.
/// - Body: transparent over `bg-white/65`, `Space Mono 700`, `#1E1B3A` ink,
///   clamped to 5 lines (`line-clamp-5`).
class StoryMessageBubble extends StatelessWidget {
  final String username;
  final String messageText;
  final SongRequestData? songRequest;
  final double widthFactor;

  const StoryMessageBubble({
    super.key,
    required this.username,
    required this.messageText,
    this.songRequest,
    this.widthFactor = 0.80,
  });

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: SplashColors.white, width: 2.0),
          boxShadow: const [
            BoxShadow(
              color: Color(0x401E1B3A), // rgba(30, 27, 58, 0.25)
              offset: Offset(0, 5),
              blurRadius: 0,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: ColoredBox(
              color: Colors.white.withValues(alpha: 0.65),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header (.message-from with !bg-white/35)
                  Container(
                    width: double.infinity,
                    color: Colors.white.withValues(alpha: 0.35),
                    padding: const EdgeInsets.all(7.5),
                    child: Row(
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFFD9D9E1), Color(0xFFF4F3F7)],
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.person,
                              size: 14,
                              color: Color(0xFFAAA4B5),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '@$username',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: SplashTypography.fontFredoka,
                                  fontFamilyFallback:
                                      SplashTypography.fontFallbackSans,
                                  fontSize: 9.0,
                                  fontWeight: FontWeight.w700,
                                  color: SplashColors.ink,
                                  height: 1.2,
                                ),
                              ),
                              const Text(
                                'kirimi aku pesan anonim!',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: SplashTypography.fontFredoka,
                                  fontFamilyFallback:
                                      SplashTypography.fontFallbackSans,
                                  fontSize: 8.0,
                                  fontWeight: FontWeight.w400,
                                  color: SplashColors.ink,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Body (.message-body with !bg-transparent and line-clamp-5)
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.fromLTRB(
                      9,
                      9.5,
                      9,
                      songRequest != null ? 7.5 : 9.5,
                    ),
                    child: Text(
                      messageText,
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: SplashTypography.fontSpaceMono,
                        fontFamilyFallback: SplashTypography.fontFallbackMono,
                        fontSize: 9.0,
                        fontWeight: FontWeight.w700,
                        color: SplashColors.ink,
                        height: 1.5,
                      ),
                    ),
                  ),
                  if (songRequest != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(7, 0, 7, 7),
                      child: _StorySongCard(song: songRequest!),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact semi-transparent lavender/pink song card embedded inside the
/// frosted-glass [StoryMessageBubble] for Story preview & 1080x1920 export.
class _StorySongCard extends StatelessWidget {
  final SongRequestData song;

  const _StorySongCard({required this.song});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xBFF7EDFF), // soft lavender ~75% opacity
            Color(0xADFCECF7), // soft pink-lavender ~68% opacity
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.65),
          width: 0.9,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF733AD2), Color(0xFF345DBD)],
              ),
            ),
            child: const Center(
              child: Icon(
                Icons.music_note_rounded,
                size: 13.5,
                color: SplashColors.white,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Lagu buat kamu',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: SplashTypography.fontSpaceMono,
                    fontFamilyFallback: SplashTypography.fontFallbackMono,
                    fontSize: 5.3,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF4C3A64),
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 0.8),
                Text(
                  song.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: SplashTypography.fontFredoka,
                    fontFamilyFallback: SplashTypography.fontFallbackSans,
                    fontSize: 8.0,
                    fontWeight: FontWeight.w700,
                    color: SplashColors.ink,
                    height: 1.15,
                  ),
                ),
                if (song.artist.trim().isNotEmpty)
                  Text(
                    song.artist.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: SplashTypography.fontInter,
                      fontFamilyFallback: SplashTypography.fontFallbackSans,
                      fontSize: 6.3,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF46355B),
                      height: 1.18,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          const Icon(
            Icons.music_note_rounded,
            size: 12,
            color: Color(0xFF6433B0),
          ),
        ],
      ),
    );
  }
}
