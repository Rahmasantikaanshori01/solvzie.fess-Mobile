import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';
import 'package:mobile/features/inbox/models/song_request.dart';

/// Compact lavender pill chip rendered beneath the message preview on Inbox cards
/// when a message carries a [SongRequestData] attachment.
///
/// Mirrors the Figma Inbox screenshot and `DesignMobileNew/src/App.tsx`.
class SongRequestChip extends StatelessWidget {
  final SongRequestData song;

  const SongRequestChip({super.key, required this.song});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: double.infinity),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE9DFFF),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.music_note_rounded,
            size: 14,
            color: Color(0xFF5426A1),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              song.chipLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: SplashTypography.fontInter,
                fontFamilyFallback: SplashTypography.fontFallbackSans,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF5426A1),
                height: 1.15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Separate song request card rendered inside the message container on
/// Detail Pesan (`PesanScreen`).
///
/// Matches the Figma Detail Pesan screenshot and `SongInfo` in
/// `DesignMobileNew/src/App.tsx` without audio playback, video, or raw URLs.
class SongRequestCard extends StatelessWidget {
  final SongRequestData song;

  const SongRequestCard({super.key, required this.song});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF5EDFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDFC8F8), width: 1.2),
      ),
      child: Row(
        children: [
          // 48x48 rounded gradient music cover square
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF733AD2), Color(0xFF345DBD)],
              ),
            ),
            child: const Center(
              child: Icon(
                Icons.music_note_rounded,
                size: 24,
                color: SplashColors.white,
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Metadata block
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
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF53436A),
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  song.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: SplashTypography.fontFredoka,
                    fontFamilyFallback: SplashTypography.fontFallbackSans,
                    fontSize: 17.5,
                    fontWeight: FontWeight.w700,
                    color: SplashColors.ink,
                    height: 1.18,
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
                      fontSize: 13.5,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF53436A),
                      height: 1.25,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Right decorative music icon
          const Icon(
            Icons.music_note_rounded,
            size: 20,
            color: Color(0xFF6433B0),
          ),
        ],
      ),
    );
  }
}

/// Circular music badge anchored at the bottom-right corner of the Inbox
/// envelope icon when a message includes a song request.
class SongEnvelopeMark extends StatelessWidget {
  const SongEnvelopeMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: SplashColors.inboxPurple,
        shape: BoxShape.circle,
        border: Border.all(color: SplashColors.white, width: 2.0),
      ),
      child: const Center(
        child: Icon(
          Icons.music_note_rounded,
          size: 12,
          color: SplashColors.white,
        ),
      ),
    );
  }
}
