import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';

/// Action chosen from [ProfileAvatarSheet].
enum ProfileAvatarAction { gallery, camera, remove }

/// Bottom sheet styled consistently with [LinkMenuSheet] for updating or
/// removing the user's profile avatar.
class ProfileAvatarSheet {
  const ProfileAvatarSheet._();

  static Future<ProfileAvatarAction?> show({
    required BuildContext context,
    required bool hasPhoto,
  }) {
    return showModalBottomSheet<ProfileAvatarAction>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: BoxDecoration(
            color: SplashColors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: SplashColors.magenta, width: 2.5),
            boxShadow: const [
              BoxShadow(
                color: SplashColors.cardShadow,
                offset: Offset(0, 6),
                blurRadius: 0,
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: SplashColors.borderSoft,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Foto profil',
                  style: TextStyle(
                    fontFamily: SplashTypography.fontFredoka,
                    fontFamilyFallback: SplashTypography.fontFallbackSans,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: SplashColors.ink,
                  ),
                ),
                const SizedBox(height: 12),
                _AvatarSheetTile(
                  icon: Icons.photo_library_outlined,
                  label: 'Pilih dari galeri',
                  color: SplashColors.ink,
                  onTap: () => Navigator.of(sheetContext)
                      .pop(ProfileAvatarAction.gallery),
                ),
                const SizedBox(height: 4),
                _AvatarSheetTile(
                  icon: Icons.camera_alt_outlined,
                  label: 'Ambil foto',
                  color: SplashColors.ink,
                  onTap: () => Navigator.of(sheetContext)
                      .pop(ProfileAvatarAction.camera),
                ),
                if (hasPhoto) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Divider(color: SplashColors.borderSoft, height: 1),
                  ),
                  _AvatarSheetTile(
                    icon: Icons.delete_outline_rounded,
                    label: 'Hapus foto',
                    color: SplashColors.danger,
                    onTap: () => Navigator.of(sheetContext)
                        .pop(ProfileAvatarAction.remove),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AvatarSheetTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _AvatarSheetTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 46),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: SplashTypography.fontFredoka,
                    fontFamilyFallback: SplashTypography.fontFallbackSans,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
