import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';
import 'package:mobile/features/inbox/services/story_export_service.dart';
import 'package:mobile/features/inbox/widgets/inbox_header.dart';
import 'package:mobile/features/inbox/widgets/story_export_canvas.dart';
import 'package:mobile/features/moment/models/moment_models.dart';
import 'package:mobile/features/moment/repository/moment_repository.dart';
import 'package:mobile/features/moment/widgets/moment_artwork.dart';
import 'package:mobile/features/moment/widgets/moment_card_canvas.dart';

enum _InboxView { list, detail, story }

/// Dedicated "UCAPAN" screen for wishes sent to a single [MomentCardItem],
/// including `DETAIL UCAPAN` and `STORY MOMEN` (`StoryExportService` 1080x1920).
/// Completely isolated from Menfess & Songfess Inbox.
class MomentInboxScreen extends StatefulWidget {
  final String momentId;
  final MomentRepository repository;
  final StoryExportService? storyExportService;

  const MomentInboxScreen({
    super.key,
    required this.momentId,
    required this.repository,
    this.storyExportService,
  });

  @override
  State<MomentInboxScreen> createState() => _MomentInboxScreenState();
}

class _MomentInboxScreenState extends State<MomentInboxScreen> {
  final GlobalKey _storyExportKey = GlobalKey();
  late final StoryExportService _storyExportService =
      widget.storyExportService ?? DefaultStoryExportService();

  bool _unreadOnly = false;
  String? _selectedWishId;
  _InboxView _view = _InboxView.list;
  bool _exporting = false;
  String? _storyNotice;

  String _formatElapsed(DateTime createdAt) {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    return '${diff.inDays} hari lalu';
  }

  void _handleBack() {
    if (_view == _InboxView.story) {
      setState(() {
        _storyNotice = null;
        _view = _InboxView.detail;
      });
      return;
    }
    if (_view == _InboxView.detail || _selectedWishId != null) {
      setState(() {
        _selectedWishId = null;
        _storyNotice = null;
        _view = _InboxView.list;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _exportStory({
    required MomentCardItem item,
    required bool saveOnly,
  }) async {
    if (_exporting) return;
    setState(() {
      _exporting = true;
      _storyNotice = null;
    });
    try {
      // Ensure offscreen RepaintBoundary paints visible card and watermark
      // before capturePreview rasterizes at 3.0x (1080x1920).
      WidgetsBinding.instance.scheduleFrame();
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;

      final pngBytes = await _storyExportService.capturePreview(
        _storyExportKey,
      );
      final fileName = '${item.slug}-story.png';
      if (saveOnly) {
        final result = await _storyExportService.saveToGallery(
          pngBytes,
          fileName: fileName,
        );
        if (!mounted) return;
        setState(() {
          _storyNotice = result.success
              ? result.message
              : 'Belum bisa menyimpan ke galeri. Coba izinkan akses media.';
        });
      } else {
        final result = await _storyExportService.shareStory(
          pngBytes,
          fileName: fileName,
          caption: item.displayTitle,
        );
        if (!mounted) return;
        setState(() {
          _storyNotice = result.message.isNotEmpty
              ? result.message
              : 'Pilih Instagram Story jika tersedia di menu bagikan.';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _storyNotice = 'Gambar story belum bisa dibuat. Coba lagi.';
      });
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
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
          child: InboxGridBackground(
            child: SafeArea(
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

                  if (_view == _InboxView.story && selectedWish != null) {
                    return _buildStoryView(item, selectedWish);
                  }
                  if (_view == _InboxView.detail && selectedWish != null) {
                    return _buildDetailView(item, selectedWish);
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
                              Row(
                                children: [
                                  Expanded(
                                    child: _FilterTabButton(
                                      label: 'Semua',
                                      selected: !_unreadOnly,
                                      onTap: () =>
                                          setState(() => _unreadOnly = false),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _FilterTabButton(
                                      label: 'Belum dibaca',
                                      selected: _unreadOnly,
                                      onTap: () =>
                                          setState(() => _unreadOnly = true),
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
                                      fontFamily: SplashTypography.fontInter,
                                      fontFamilyFallback:
                                          SplashTypography.fontFallbackSans,
                                      fontSize: 14,
                                      color: SplashColors.ink,
                                    ),
                                  ),
                                )
                              else
                                for (var i = 0; i < visible.length; i++) ...[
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
                                      setState(() {
                                        _selectedWishId = visible[i].id;
                                        _view = _InboxView.detail;
                                        _storyNotice = null;
                                      });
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
          ),
        ),
      ),
    );
  }

  Widget _buildDetailView(MomentCardItem item, MomentWish wish) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(title: 'DETAIL UCAPAN', topPadding: 26),
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 336),
                child: MomentCardPreviewCanvas.fromCard(item: item, wish: wish),
              ),
            ),
          ),
        ),
        _buildFooter(
          children: [
            _MomentInboxActionButton(
              label: 'Buat story',
              icon: Icons.image_outlined,
              onPressed: () => setState(() {
                _storyNotice = null;
                _view = _InboxView.story;
              }),
            ),
            const SizedBox(height: 10),
            _MomentInboxActionButton(
              label: 'Arsipkan',
              icon: Icons.archive_outlined,
              outline: true,
              onPressed: () async {
                await widget.repository.archiveWish(item.id, wish.id);
                if (!mounted) return;
                setState(() {
                  _selectedWishId = null;
                  _view = _InboxView.list;
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    backgroundColor: SplashColors.tealDark,
                    content: Text('Ucapan diarsipkan.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStoryView(MomentCardItem item, MomentWish wish) {
    return Stack(
      children: [
        // Hidden full-bleed 360x640 logical RepaintBoundary captured at 3.0x
        // -> 1080x1920 PNG via StoryExportService, matching preview 1:1.
        Positioned(
          left: -9999,
          top: -9999,
          child: SizedBox(
            width: StoryExportCanvas.logicalWidth,
            height: StoryExportCanvas.logicalHeight,
            child: OverflowBox(
              alignment: Alignment.topLeft,
              minWidth: StoryExportCanvas.logicalWidth,
              maxWidth: StoryExportCanvas.logicalWidth,
              minHeight: StoryExportCanvas.logicalHeight,
              maxHeight: StoryExportCanvas.logicalHeight,
              child: RepaintBoundary(
                key: _storyExportKey,
                child: SizedBox(
                  width: StoryExportCanvas.logicalWidth,
                  height: StoryExportCanvas.logicalHeight,
                  child: MomentCardPreviewCanvas.fromCard(
                    item: item,
                    wish: wish,
                    storyWatermarkStyle: true,
                    borderRadius: 0,
                    showBorderAndShadow: false,
                  ),
                ),
              ),
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(title: 'STORY MOMEN', topPadding: 26),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final maxW = constraints.maxWidth.clamp(0.0, 398.0);
                    final byHeight = constraints.maxHeight * (9 / 16);
                    final width = byHeight < maxW ? byHeight : maxW;
                    return Center(
                      child: SizedBox(
                        width: width > 0 ? width : 200.0,
                        child: MomentCardPreviewCanvas.fromCard(
                          item: item,
                          wish: wish,
                          storyWatermarkStyle: true,
                          borderRadius: 20,
                          showBorderAndShadow: false,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            _buildFooter(
              children: [
                if (_storyNotice != null) ...[
                  Text(
                    _storyNotice!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: SplashTypography.fontInter,
                      fontFamilyFallback: SplashTypography.fontFallbackSans,
                      fontSize: 13.5,
                      color: SplashColors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                _MomentInboxActionButton(
                  label: _exporting
                      ? 'Menyiapkan gambar…'
                      : 'Bagikan ke Instagram Story',
                  icon: Icons.share_rounded,
                  enabled: !_exporting,
                  onPressed: () => _exportStory(item: item, saveOnly: false),
                ),
                const SizedBox(height: 10),
                _MomentInboxActionButton(
                  label: 'Simpan ke Galeri',
                  icon: Icons.download_rounded,
                  outline: true,
                  enabled: !_exporting,
                  onPressed: () => _exportStory(item: item, saveOnly: true),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFooter({required List<Widget> children}) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        18 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF154F65),
        border: Border(
          top: BorderSide(color: SplashColors.white.withValues(alpha: 0.25)),
        ),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    );
  }

  Widget _buildHeader({
    required String title,
    String? badge,
    double topPadding = 18,
  }) {
    if (badge != null && badge.trim().isNotEmpty) {
      return Padding(
        padding: EdgeInsets.fromLTRB(0, topPadding - 12, 0, 0),
        child: InboxBackHeader(
          title: title,
          pill: badge.toUpperCase(),
          onBack: _handleBack,
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(18, topPadding - 6, 18, 10),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              button: true,
              label: 'Kembali',
              child: GestureDetector(
                onTap: _handleBack,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: SplashColors.white.withValues(alpha: 0.12),
                    border: Border.all(
                      color: SplashColors.white.withValues(alpha: 0.65),
                      width: 1.8,
                    ),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: SplashColors.white,
                    size: 17,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 50),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Inbox3DTitle(text: title, fontSize: 34),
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

class _MomentInboxActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool outline;
  final bool enabled;
  final VoidCallback onPressed;

  const _MomentInboxActionButton({
    required this.label,
    required this.icon,
    this.outline = false,
    this.enabled = true,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: !enabled || outline
              ? null
              : const LinearGradient(
                  begin: Alignment(-0.94, -0.34),
                  end: Alignment(0.94, 0.34),
                  colors: [Color(0xFF733AD2), Color(0xFF345DBD)],
                ),
          color: !enabled
              ? const Color(0xFFDED9E5)
              : outline
              ? const Color(0xFFE9DFFF)
              : null,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: outline
                        ? const Color(0xFF513076)
                        : const Color(0xFF302873),
                    offset: const Offset(0, 4),
                    blurRadius: 0,
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            onTap: enabled ? onPressed : null,
            borderRadius: BorderRadius.circular(999),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  color: !enabled
                      ? const Color(0xFF534B62)
                      : outline
                      ? const Color(0xFF482263)
                      : Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: SplashTypography.fontFredoka,
                      fontFamilyFallback: SplashTypography.fontFallbackSans,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: !enabled
                          ? const Color(0xFF534B62)
                          : outline
                          ? const Color(0xFF482263)
                          : Colors.white,
                    ),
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
                        wish.clampedText,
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
