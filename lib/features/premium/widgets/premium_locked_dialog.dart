import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';

/// Shared pill badge reading "PREMIUM" with star or lock icon.
class PremiumBadge extends StatelessWidget {
  final bool locked;

  const PremiumBadge({super.key, this.locked = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF8C24A0),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: SplashColors.white, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFF52206E),
            offset: Offset(0, 2),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            locked ? Icons.lock_rounded : Icons.star_rounded,
            size: 12,
            color: locked ? SplashColors.white : SplashColors.yellow,
          ),
          const SizedBox(width: 4),
          const Text(
            'PREMIUM',
            style: TextStyle(
              fontFamily: SplashTypography.fontSpaceMono,
              fontFamilyFallback: SplashTypography.fontFallbackMono,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: SplashColors.white,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

/// Modal dialog displayed when a user taps a locked Premium feature.
Future<void> showPremiumLockedDialog(
  BuildContext context, {
  String description =
      'Fitur ini khusus pengguna premium. Buka sekarang untuk memainkannya.',
  VoidCallback? onViewPremium,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0xBF0B4054),
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 350),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          decoration: BoxDecoration(
            color: SplashColors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: SplashColors.magenta, width: 3),
            boxShadow: const [
              BoxShadow(
                color: Color(0xFF712780),
                offset: Offset(0, 7),
                blurRadius: 0,
              ),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const Positioned(
                top: -6,
                right: 0,
                child: Icon(
                  Icons.star_rounded,
                  color: Color(0xFFF6B845),
                  size: 26,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE9DFFF),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0xFFDCC6FB),
                          offset: Offset(0, 3),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.lock_rounded,
                      color: Color(0xFF5426A1),
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Fitur premium',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: SplashTypography.fontFredoka,
                      fontFamilyFallback: SplashTypography.fontFallbackSans,
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: SplashColors.ink,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: SplashTypography.fontInter,
                      fontFamilyFallback: SplashTypography.fontFallbackSans,
                      fontSize: 13.5,
                      height: 1.45,
                      color: Color(0xFF53436A),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF733AD2), Color(0xFF345DBD)],
                        ),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: SplashColors.white, width: 2),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFF302873),
                            offset: Offset(0, 4),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () {
                            Navigator.of(dialogContext).pop();
                            onViewPremium?.call();
                          },
                          child: const Center(
                            child: Text(
                              'Lihat Premium',
                              style: TextStyle(
                                fontFamily: SplashTypography.fontFredoka,
                                fontFamilyFallback:
                                    SplashTypography.fontFallbackSans,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: SplashColors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF5426A1),
                        side: const BorderSide(
                          color: Color(0xFF6433B0),
                          width: 2,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Nanti saja',
                        style: TextStyle(
                          fontFamily: SplashTypography.fontFredoka,
                          fontFamilyFallback: SplashTypography.fontFallbackSans,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Gates [onGranted] behind [isPremium]. Shows [showPremiumLockedDialog]
/// when the active account does not have Premium access.
void requirePremium(
  BuildContext context, {
  required bool isPremium,
  required VoidCallback onGranted,
  required VoidCallback onViewPremium,
  String description =
      'Fitur ini khusus pengguna premium. Buka sekarang untuk memainkannya.',
}) {
  if (isPremium) {
    onGranted();
  } else {
    showPremiumLockedDialog(
      context,
      description: description,
      onViewPremium: onViewPremium,
    );
  }
}

/// Bottom sheet "Mau buat apa?" opened from HomeScreen's "Buat NGL baru" button.
Future<void> showHomeCreateSheet(
  BuildContext context, {
  required bool isPremium,
  required VoidCallback onCreateNgl,
  required VoidCallback onCreateMoment,
  required VoidCallback onViewPremium,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    barrierColor: const Color(0xBF0B4054),
    builder: (sheetContext) => Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: Container(
          decoration: const BoxDecoration(
            color: SplashColors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(color: SplashColors.magenta, width: 3),
              left: BorderSide(color: SplashColors.magenta, width: 3),
              right: BorderSide(color: SplashColors.magenta, width: 3),
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0xFF712780),
                offset: Offset(0, -4),
                blurRadius: 0,
              ),
            ],
          ),
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            22 + MediaQuery.paddingOf(sheetContext).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 6,
                decoration: BoxDecoration(
                  color: const Color(0xFFD7BFEF),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const SizedBox(width: 44),
                  const Expanded(
                    child: Text(
                      'Mau buat apa?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: SplashTypography.fontFredoka,
                        fontFamilyFallback: SplashTypography.fontFallbackSans,
                        fontSize: 30,
                        height: 1.1,
                        fontWeight: FontWeight.w700,
                        color: SplashColors.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup pilihan',
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Color(0xFF5426A1),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _CreateOptionTile(
                icon: Icons.chat_bubble_outline_rounded,
                iconBg: const Color(0xFFD3F7E6),
                iconColor: const Color(0xFF136047),
                title: 'Menfess & Songfess',
                description:
                    'Terima pesan anonim dan request lagu dari temanmu.',
                badge: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD3F7E6),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'GRATIS',
                    style: TextStyle(
                      fontFamily: SplashTypography.fontSpaceMono,
                      fontFamilyFallback: SplashTypography.fontFallbackMono,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF136047),
                    ),
                  ),
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  onCreateNgl();
                },
              ),
              const SizedBox(height: 12),
              Opacity(
                opacity: isPremium ? 1.0 : 0.85,
                child: _CreateOptionTile(
                  icon: Icons.card_giftcard_rounded,
                  iconBg: const Color(0xFFFBE0ED),
                  iconColor: const Color(0xFF8A2C58),
                  title: 'Kartu Momen',
                  description: 'Kartu ulang tahun atau momen spesial, teman kirim ucapan.',
                  badge: isPremium
                      ? Container(
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(
                            color: Color(0xFFD3F7E6),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 14,
                            color: Color(0xFF136047),
                          ),
                        )
                      : Transform.rotate(
                          angle: -0.08,
                          child: const PremiumBadge(locked: true),
                        ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    requirePremium(
                      context,
                      isPremium: isPremium,
                      onGranted: onCreateMoment,
                      onViewPremium: onViewPremium,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _CreateOptionTile extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String description;
  final Widget badge;
  final VoidCallback onTap;

  const _CreateOptionTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.description,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: SplashColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SplashColors.magenta, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFFEEE4F9),
            offset: Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            constraints: const BoxConstraints(minHeight: 90),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 43,
                  height: 43,
                  decoration: BoxDecoration(
                    color: iconBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: iconColor, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontFamily: SplashTypography.fontFredoka,
                              fontFamilyFallback:
                                  SplashTypography.fontFallbackSans,
                              fontSize: 19,
                              height: 1.15,
                              fontWeight: FontWeight.w700,
                              color: SplashColors.ink,
                            ),
                          ),
                          badge,
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        description,
                        style: const TextStyle(
                          fontFamily: SplashTypography.fontInter,
                          fontFamilyFallback: SplashTypography.fontFallbackSans,
                          fontSize: 13.5,
                          height: 1.32,
                          color: Color(0xFF53436A),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF6433B0),
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
