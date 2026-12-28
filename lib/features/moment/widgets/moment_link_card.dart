import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';
import 'package:mobile/features/moment/models/moment_models.dart';
import 'package:mobile/features/moment/widgets/moment_artwork.dart';
import 'package:share_plus/share_plus.dart';

/// Kartu Ucapan card rendered inside the shared `LinksScreen` alongside
/// Menfess & Songfess cards. Matches `MomentLinkCard` in
/// `DesignMobileNew/src/MomentCard.tsx`.
class MomentLinkCard extends StatelessWidget {
  final MomentCardItem item;
  final VoidCallback onOpenWishes;
  final VoidCallback? onDelete;

  const MomentLinkCard({
    super.key,
    required this.item,
    required this.onOpenWishes,
    this.onDelete,
  });

  void _showToast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: SplashColors.tealDark,
        content: Row(
          children: [
            const Icon(
              Icons.check_circle_outline,
              color: SplashColors.mint,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontFamily: SplashTypography.fontFredoka,
                  fontFamilyFallback: SplashTypography.fontFallbackSans,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: SplashColors.white,
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      ),
    );
  }

  Future<void> _copyLink(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: item.publicLink));
    if (!context.mounted) return;
    _showToast(context, 'Link disalin');
  }

  Future<void> _shareLink(BuildContext context) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: '${item.displayTitle}\n${item.publicLink}',
          title: item.displayTitle,
        ),
      );
    } catch (_) {
      if (context.mounted) await _copyLink(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final occasion = item.occasion;
    final photoBytes = item.photoBytes;
    final gradColors = item.reverseGradient
        ? [occasion.colorB, occasion.colorA]
        : [occasion.colorA, occasion.colorB];

    return Container(
      decoration: BoxDecoration(
        color: SplashColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SplashColors.magenta, width: 3),
        boxShadow: const [
          BoxShadow(
            color: SplashColors.cardShadow,
            offset: Offset(0, 5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(21)),
            child: InkWell(
              onTap: onOpenWishes,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(21),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 10, 12),
                child: Row(
                  children: [
                    // Thumbnail preview
                    Container(
                      width: 56,
                      height: 76,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: gradColors,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: const Color(0xFFDED0F0),
                          width: 1.5,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12.5),
                        child: Stack(
                          fit: StackFit.expand,
                          alignment: Alignment.center,
                          children: [
                            if (item.templateMode == MomentTemplateMode.photo &&
                                photoBytes != null)
                              Image.memory(photoBytes, fit: BoxFit.cover)
                            else if (item.templateMode ==
                                MomentTemplateMode.builtin)
                              MomentOccasionTemplateBg(
                                occasionIndex: item.occasionIndex,
                                reverse: item.reverseGradient,
                              ),
                            Center(
                              child: MomentDecoIcon(
                                occasionIndex: item.occasionIndex,
                                size: 32,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Info column
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.recipient,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: SplashTypography.fontFredoka,
                              fontFamilyFallback:
                                  SplashTypography.fontFallbackSans,
                              fontSize: 17,
                              height: 1.1,
                              fontWeight: FontWeight.w700,
                              color: SplashColors.ink,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: occasion.colorA,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: Colors.white),
                            ),
                            child: Text(
                              occasion.name,
                              style: const TextStyle(
                                fontFamily: SplashTypography.fontSpaceMono,
                                fontFamilyFallback:
                                    SplashTypography.fontFallbackMono,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: SplashColors.ink,
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            item.displayLink,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: SplashTypography.fontSpaceMono,
                              fontFamilyFallback:
                                  SplashTypography.fontFallbackMono,
                              fontSize: 11,
                              color: SplashColors.ink.withValues(alpha: 0.6),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${item.activeWishCount} ucapan · ',
                                ),
                                TextSpan(
                                  text: '${item.unreadWishCount} belum dibaca',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF6433B0),
                                  ),
                                ),
                              ],
                            ),
                            style: const TextStyle(
                              fontFamily: SplashTypography.fontInter,
                              fontFamilyFallback:
                                  SplashTypography.fontFallbackSans,
                              fontSize: 12,
                              color: Color(0xFF53436A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Lihat ucapan ${item.recipient}',
                      onPressed: onOpenWishes,
                      icon: const Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF6433B0),
                        size: 26,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Divider + actions
          const Divider(height: 1, thickness: 1, color: Color(0xFFEDE4F8)),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: _CardActionButton(
                    icon: Icons.copy_rounded,
                    label: 'Salin',
                    onTap: () => _copyLink(context),
                    primary: false,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CardActionButton(
                    icon: Icons.share_rounded,
                    label: 'Bagikan',
                    onTap: () => _shareLink(context),
                    primary: true,
                  ),
                ),
                if (onDelete != null) ...[
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Hapus kartu',
                    onPressed: onDelete,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: Color(0xFF8C7D9E),
                      size: 20,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  const _CardActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      decoration: BoxDecoration(
        gradient: primary
            ? const LinearGradient(
                colors: [SplashColors.orange, SplashColors.pink],
              )
            : null,
        color: primary ? null : const Color(0xFFF3EEFC),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: primary ? Colors.white : const Color(0xFFDED0F0),
          width: 1.5,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: primary ? Colors.white : const Color(0xFF5426A1),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontFamily: SplashTypography.fontFredoka,
                  fontFamilyFallback: SplashTypography.fontFallbackSans,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: primary ? Colors.white : const Color(0xFF5426A1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
