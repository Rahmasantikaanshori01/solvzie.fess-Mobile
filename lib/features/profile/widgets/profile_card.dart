import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';
import 'package:mobile/features/profile/widgets/user_avatar.dart';

/// Hero card showing circular 56px avatar (photo or mint-to-blue gradient with
/// initial letter), camera badge, green online dot, "@username", "Akun bersama",
/// and email.
class ProfileCard extends StatelessWidget {
  final String username;
  final String email;
  final String? avatarPath;
  final String? avatarUrl;
  final VoidCallback? onAvatarTap;

  const ProfileCard({
    super.key,
    required this.username,
    required this.email,
    this.avatarPath,
    this.avatarUrl,
    this.onAvatarTap,
  });

  @override
  Widget build(BuildContext context) {
    final displayUsername = username.isNotEmpty ? username : 'kamu';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: SplashColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SplashColors.magenta, width: 3),
        boxShadow: const [
          BoxShadow(
            color: SplashColors.cardShadow,
            offset: Offset(0, 6),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        children: [
          _ProfileAvatar(
            username: displayUsername,
            avatarPath: avatarPath,
            avatarUrl: avatarUrl,
            onTap: onAvatarTap,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '@$displayUsername',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: SplashTypography.fontFredoka,
                    fontFamilyFallback: SplashTypography.fontFallbackSans,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: SplashColors.ink,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Akun bersama',
                  style: TextStyle(
                    fontFamily: SplashTypography.fontSpaceMono,
                    fontFamilyFallback: SplashTypography.fontFallbackMono,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: SplashColors.purple,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: SplashTypography.fontInter,
                    fontFamilyFallback: SplashTypography.fontFallbackSans,
                    fontSize: 12,
                    color: SplashColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  final String username;
  final String? avatarPath;
  final String? avatarUrl;
  final VoidCallback? onTap;

  const _ProfileAvatar({
    required this.username,
    this.avatarPath,
    this.avatarUrl,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final String initial =
        username.isNotEmpty ? username[0].toUpperCase() : '?';

    final Widget fallbackAvatar = Container(
      width: 56,
      height: 56,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [SplashColors.mint, SplashColors.blue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: const TextStyle(
          fontFamily: SplashTypography.fontFredoka,
          fontFamilyFallback: SplashTypography.fontFallbackSans,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: SplashColors.ink,
          height: 1.0,
        ),
      ),
    );

    return Semantics(
      button: onTap != null,
      label: 'Ubah foto profil',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            SizedBox(
              width: 56,
              height: 56,
              child: UserAvatar(
                size: 56,
                avatarPath: avatarPath,
                avatarUrl: avatarUrl,
                fallback: fallbackAvatar,
              ),
            ),
            // Green online dot shifted slightly left so it doesn't collide with camera badge
            Positioned(
              bottom: -1,
              right: 17,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: SplashColors.successBright,
                  shape: BoxShape.circle,
                  border: Border.all(color: SplashColors.white, width: 2),
                ),
              ),
            ),
            // Purple camera badge in bottom-right corner
            Positioned(
              bottom: -2,
              right: -2,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: const Color(0xFF7C5CFC),
                  shape: BoxShape.circle,
                  border: Border.all(color: SplashColors.white, width: 2),
                ),
                child: const Icon(
                  Icons.camera_alt_rounded,
                  color: SplashColors.white,
                  size: 11,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
