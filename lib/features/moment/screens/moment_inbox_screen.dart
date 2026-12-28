import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';
import 'package:mobile/features/moment/models/moment_models.dart';
import 'package:mobile/features/moment/repository/moment_repository.dart';
import 'package:mobile/features/moment/widgets/moment_artwork.dart';
import 'package:mobile/features/premium/screens/premium_screen.dart';

/// Dedicated "UCAPAN" screen for wishes sent to a single [MomentCardItem].
/// Completely isolated from Menfess & Songfess Inbox.
/// Ported from `MomentInbox` in `DesignMobileNew/src/MomentCard.tsx`.
class MomentInboxScreen extends StatefulWidget {
  final String momentId;
  final MomentRepository repository;

  const MomentInboxScreen({
    super.key,
    required this.momentId,
    required this.repository,
  });

  @override
  State<MomentInboxScreen> createState() => _MomentInboxScreenState();
}

class _MomentInboxScreenState extends State<MomentInboxScreen> {
  bool _unreadOnly = false;
  String? _selectedWishId;

  String _formatElapsed(DateTime createdAt) {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    return '${diff.inDays} hari lalu';
  }

  void _handleBack() {
    if (_selectedWishId != null) {
      setState(() => _selectedWishId = null);
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compositionWidth = screenWidth > 430.0 ? 430.0 : screenWidth;

    return Scaffold(
      backgroundColor: SplashColors.tealDeep,
      body: Center(
        child: SizedBox(
          width: compositionWidth,
          height: double.infinity,
          child: DecoratedBox(
            decoration: const BoxDecoration(color: Color(0xFF1B5F78)),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const Positioned.fill(
                  child: CustomPaint(painter: PremiumGridPainter()),
                ),
                SafeArea(
                  bottom: false,
                  child: ListenableBuilder(
                    listenable: widget.repository,
                    builder: (context, _) {
                      final item = widget.repository.findById(widget.momentId);
                      if (item == null) {
                        return _buildNotFound();
                      }

                      final occasion = item.occasion;
                      final activeWishes = item.activeWishes;
                      final selectedWish = _selectedWishId == null
                          ? null
                          : activeWishes
                                .where((w) => w.id == _selectedWishId)
                                .firstOrNull;

                      if (selectedWish != null) {
                        return _buildDetailView(item, selectedWish, occasion);
                      }

                      final visible = _unreadOnly
                          ? activeWishes.where((w) => !w.isRead).toList()
                          : activeWishes;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildHeader(title: 'UCAPAN', badge: occasion.name),
                          Expanded(
                            child: SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              padding: EdgeInsets.fromLTRB(
                                16,
                                6,
                                16,
                                24 + MediaQuery.paddingOf(context).bottom,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text.rich(
                                    TextSpan(
                                      children: [
                                        const TextSpan(text: 'Ucapan untuk '),
                                        TextSpan(
                                          text: item.recipient,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const TextSpan(text: '.'),
                                      ],
                                    ),
                                    style: const TextStyle(
                                      fontFamily: SplashTypography.fontInter,
                                      fontFamilyFallback:
                                          SplashTypography.fontFallbackSans,
                                      fontSize: 14,
                                      color: SplashColors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 14),

                                  // Filter tabs: Semua / Belum dibaca
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _FilterTabButton(
                                          label: 'Semua',
                                          selected: !_unreadOnly,
                                          onTap: () => setState(
                                            () => _unreadOnly = false,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _FilterTabButton(
                                          label: 'Belum dibaca',
                                          selected: _unreadOnly,
                                          onTap: () => setState(
                                            () => _unreadOnly = true,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),

                                  if (visible.isEmpty)
                                    Container(
                                      padding: const EdgeInsets.all(20),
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
                                      child: Text(
                                        _unreadOnly
                                            ? 'Tidak ada ucapan yang belum dibaca.'
                                            : 'Belum ada ucapan.',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontFamily:
                                              SplashTypography.fontInter,
                                          fontFamilyFallback:
                                              SplashTypography.fontFallbackSans,
                                          fontSize: 14,
                                          color: SplashColors.ink,
                                        ),
                                      ),
                                    )
                                  else
                                    for (
                                      var i = 0;
                                      i < visible.length;
                                      i++
                                    ) ...[
                                      _WishListCard(
                                        wish: visible[i],
                                        occasionIndex: item.occasionIndex,
                                        occasionColor: occasion.colorA,
                                        timeLabel: _formatElapsed(
                                          visible[i].createdAt,
                                        ),
                                        onTap: () async {
                                          await widget.repository.markWishRead(
                                            item.id,
                                            visible[i].id,
                                          );
                                          if (!mounted) return;
                                          setState(
                                            () =>
                                                _selectedWishId = visible[i].id,
                                          );
                                        },
                                      ),
                                      if (i < visible.length - 1)
                                        const SizedBox(height: 12),
                                    ],
                                ],
                              ),
                            ),
                          ),
                        ],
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

  Widget _buildDetailView(
    MomentCardItem item,
    MomentWish wish,
    MomentOccasion occasion,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(title: 'DETAIL UCAPAN'),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              decoration: BoxDecoration(
                color: SplashColors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: SplashColors.magenta, width: 3),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0xFF123F57),
                    offset: Offset(0, 5),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '“',
                    style: TextStyle(
                      fontFamily: SplashTypography.fontFredoka,
                      fontFamilyFallback: SplashTypography.fontFallbackSans,
                      fontSize: 64,
                      height: 0.85,
                      color: Color(0xFF8C24A0),
                    ),
                  ),
                  Text(
                    wish.text,
                    style: const TextStyle(
                      fontFamily: SplashTypography.fontFredoka,
                      fontFamilyFallback: SplashTypography.fontFallbackSans,
                      fontSize: 24,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                      color: SplashColors.ink,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Dari: ${wish.displaySender}',
                    style: const TextStyle(
                      fontFamily: SplashTypography.fontInter,
                      fontFamilyFallback: SplashTypography.fontFallbackSans,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: SplashColors.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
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
                        fontFamilyFallback: SplashTypography.fontFallbackMono,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: SplashColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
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
          child: SizedBox(
            height: 48,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFFE9DFFF),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0xFF513076),
                    offset: Offset(0, 4),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  onTap: () async {
                    await widget.repository.archiveWish(item.id, wish.id);
                    if (!mounted) return;
                    setState(() => _selectedWishId = null);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        backgroundColor: SplashColors.tealDark,
                        content: Text('Ucapan diarsipkan.'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(999),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.archive_outlined,
                        color: Color(0xFF482263),
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Arsipkan',
                        style: TextStyle(
                          fontFamily: SplashTypography.fontFredoka,
                          fontFamilyFallback: SplashTypography.fontFallbackSans,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF482263),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader({required String title, String? badge}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: _handleBack,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFF154F65),
                shape: BoxShape.circle,
                border: Border.all(
                  color: SplashColors.white.withValues(alpha: 0.8),
                  width: 2,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0xFF103C50),
                    offset: Offset(0, 3),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: SplashColors.white,
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Transform.rotate(
                  angle: -0.017,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontFamily: SplashTypography.fontFredoka,
                        fontFamilyFallback: SplashTypography.fontFallbackSans,
                        fontSize: 38,
                        height: 1.0,
                        letterSpacing: -0.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF8DF0BC),
                        shadows: [
                          Shadow(
                            offset: Offset(0, 2),
                            color: Color(0xFF4CC38A),
                          ),
                          Shadow(
                            offset: Offset(0, 5),
                            color: Color(0xFF21765F),
                          ),
                          Shadow(
                            offset: Offset(0, 7),
                            color: Color(0xFF154454),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (badge != null) ...[
                  const SizedBox(height: 8),
                  Transform.rotate(
                    angle: -0.052,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF8C24A0),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: SplashColors.white,
                          width: 1.2,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFF52206E),
                            offset: Offset(0, 2),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Text(
                        badge.toUpperCase(),
                        style: const TextStyle(
                          fontFamily: SplashTypography.fontSpaceMono,
                          fontFamilyFallback: SplashTypography.fontFallbackMono,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: SplashColors.white,
                        ),
                      ),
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

  Widget _buildNotFound() {
    return Column(
      children: [
        _buildHeader(title: 'UCAPAN'),
        const Expanded(
          child: Center(
            child: Text(
              'Kartu ucapan tidak ditemukan.',
              style: TextStyle(color: SplashColors.white, fontSize: 15),
            ),
          ),
        ),
      ],
    );
  }
}

class _FilterTabButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Material(
        color: selected ? const Color(0xFF6433B0) : SplashColors.white,
        shape: const StadiumBorder(
          side: BorderSide(color: SplashColors.white, width: 2),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: SplashTypography.fontFredoka,
                fontFamilyFallback: SplashTypography.fontFallbackSans,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: selected ? SplashColors.white : const Color(0xFF5426A1),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WishListCard extends StatelessWidget {
  final MomentWish wish;
  final int occasionIndex;
  final Color occasionColor;
  final String timeLabel;
  final VoidCallback onTap;

  const _WishListCard({
    required this.wish,
    required this.occasionIndex,
    required this.occasionColor,
    required this.timeLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: SplashColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SplashColors.magenta, width: 3),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFF123F57),
            offset: Offset(0, 5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(21),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(21),
          child: Container(
            constraints: const BoxConstraints(minHeight: 88),
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: occasionColor,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: MomentDecoIcon(
                      occasionIndex: occasionIndex,
                      size: 26,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              'Dari: ${wish.displaySender}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: SplashTypography.fontFredoka,
                                fontFamilyFallback:
                                    SplashTypography.fontFallbackSans,
                                fontSize: 17,
                                height: 1.15,
                                fontWeight: FontWeight.w700,
                                color: SplashColors.ink,
                              ),
                            ),
                          ),
                          if (!wish.isRead) ...[
                            const SizedBox(width: 8),
                            Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                color: Color(0xFFDF48A4),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        wish.text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: SplashTypography.fontInter,
                          fontFamilyFallback: SplashTypography.fontFallbackSans,
                          fontSize: 13.5,
                          height: 1.35,
                          color: Color(0xFF53436A),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        timeLabel,
                        style: const TextStyle(
                          fontFamily: SplashTypography.fontSpaceMono,
                          fontFamilyFallback: SplashTypography.fontFallbackMono,
                          fontSize: 11.5,
                          color: Color(0xFF53436A),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
