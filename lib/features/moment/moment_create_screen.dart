import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';
import 'package:mobile/features/moment/models/moment_models.dart';
import 'package:mobile/features/moment/repository/moment_repository.dart';
import 'package:mobile/features/moment/widgets/moment_artwork.dart';
import 'package:mobile/features/ngl_create/services/image_picker_service.dart';
import 'package:mobile/features/premium/screens/premium_screen.dart';
import 'package:mobile/features/splash/widgets/fish_painter.dart';

enum _MomentStep { choose, form, preview }

/// "KARTU MOMEN" 3-step creator faithfully ported from
/// `DesignMobileNew/src/MomentCard.tsx` and `TemplateManager` in `App.tsx`.
class MomentCreateScreen extends StatefulWidget {
  final ImagePickerService? imagePickerService;
  final MomentRepository? momentRepository;
  final String ownerId;

  const MomentCreateScreen({
    super.key,
    this.imagePickerService,
    this.momentRepository,
    this.ownerId = '',
  });

  @override
  State<MomentCreateScreen> createState() => _MomentCreateScreenState();
}

class _MomentCreateScreenState extends State<MomentCreateScreen> {
  static const int _maxTemplates = 5;
  static const List<MomentOccasion> _occasions = kMomentOccasions;

  late final ImagePickerService _picker =
      widget.imagePickerService ?? DefaultImagePickerService();
  late final MomentRepository _momentRepo =
      widget.momentRepository ?? LocalMomentRepository.instance;

  _MomentStep _step = _MomentStep.choose;
  int _selectedOccasion = 0;

  late final TextEditingController _recipientCtrl = TextEditingController();
  late final TextEditingController _titleCtrl = TextEditingController(
    text: _occasions[0].defaultTitle,
  );
  late final TextEditingController _slugCtrl = TextEditingController();
  bool _customSlug = false;

  MomentTemplateMode _templateMode = MomentTemplateMode.builtin;
  int? _selectedPhotoIndex;
  final List<Uint8List> _uploadedPhotos = [];
  bool _reverseGradient = false;
  bool _pickingImage = false;
  bool _saving = false;

  @override
  void dispose() {
    _recipientCtrl.dispose();
    _titleCtrl.dispose();
    _slugCtrl.dispose();
    super.dispose();
  }

  MomentOccasion get _occasion => _occasions[_selectedOccasion];

  String _slugify(String text) {
    final lower = text.toLowerCase().trim();
    final collapsed = lower.replaceAll(RegExp(r'\s+'), '-');
    final cleaned = collapsed.replaceAll(RegExp(r'[^a-z0-9-]'), '');
    return cleaned.length > 32 ? cleaned.substring(0, 32) : cleaned;
  }

  bool get _validSlug =>
      RegExp(r'^[a-z0-9][a-z0-9-]{2,31}$').hasMatch(_slugCtrl.text.trim());

  bool get _slugTaken =>
      _slugCtrl.text.trim().isNotEmpty &&
      !_momentRepo.isSlugAvailable(_slugCtrl.text.trim());

  bool get _canPreview =>
      _recipientCtrl.text.trim().isNotEmpty &&
      _titleCtrl.text.trim().isNotEmpty &&
      _validSlug &&
      !_slugTaken;

  bool get _canDeletePhoto =>
      _templateMode == MomentTemplateMode.photo &&
      _selectedPhotoIndex != null &&
      _selectedPhotoIndex! < _uploadedPhotos.length;

  String get _displayTitle {
    final title = _titleCtrl.text.trim();
    final recipient = _recipientCtrl.text.trim();
    if (title == _occasion.defaultTitle && recipient.isNotEmpty) {
      return '${title.substring(0, title.length - 1)}, $recipient!';
    }
    return title.isEmpty ? _occasion.defaultTitle : title;
  }

  void _selectOccasion(int index) {
    if (index == _selectedOccasion) return;
    final prevDefault = _occasions[_selectedOccasion].defaultTitle;
    final nextDefault = _occasions[index].defaultTitle;
    setState(() {
      _selectedOccasion = index;
      if (_titleCtrl.text.trim() == prevDefault ||
          _titleCtrl.text.trim().isEmpty) {
        _titleCtrl.text = nextDefault;
      }
    });
  }

  Future<void> _addImage() async {
    if (_pickingImage || _uploadedPhotos.length >= _maxTemplates) return;
    setState(() => _pickingImage = true);
    try {
      final picked = await _picker.pickTemplateImage();
      if (!mounted || picked == null) return;
      setState(() {
        _uploadedPhotos.add(picked.bytes);
        _selectedPhotoIndex = _uploadedPhotos.length - 1;
        _templateMode = MomentTemplateMode.photo;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: SplashColors.tealDark,
          content: Text(
            'Gagal memuat gambar: $e',
            style: const TextStyle(color: SplashColors.white),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _pickingImage = false);
    }
  }

  Future<void> _confirmDeletePhoto() async {
    if (!_canDeletePhoto) return;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: const Color(0xB8081C26),
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: SplashColors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFE94FC4), width: 3),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xFF712780),
                  offset: Offset(0, 6),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFEE4E2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFFB42318),
                    size: 26,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Hapus foto ini dari template?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: SplashTypography.fontFredoka,
                    fontFamilyFallback: SplashTypography.fontFallbackSans,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: SplashColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Foto akan dihapus dari daftar Template saya. Pilihan kembali ke template bawaan momen.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: SplashTypography.fontInter,
                    fontFamilyFallback: SplashTypography.fontFallbackSans,
                    fontSize: 13,
                    height: 1.4,
                    color: Color(0xFF53436A),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: OutlinedButton(
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(false),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: SplashColors.ink,
                            side: const BorderSide(
                              color: Color(0xFFDED0F0),
                              width: 2,
                            ),
                            shape: const StadiumBorder(),
                          ),
                          child: const Text(
                            'Batal',
                            style: TextStyle(
                              fontFamily: SplashTypography.fontFredoka,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: FilledButton(
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(true),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFB42318),
                            shape: const StadiumBorder(),
                          ),
                          child: const Text(
                            'Hapus',
                            style: TextStyle(
                              fontFamily: SplashTypography.fontFredoka,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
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
    if (confirmed == true && _canDeletePhoto) {
      setState(() {
        _uploadedPhotos.removeAt(_selectedPhotoIndex!);
        _selectedPhotoIndex = null;
        _templateMode = MomentTemplateMode.builtin;
      });
    }
  }

  void _handleBack() {
    if (_step == _MomentStep.choose) {
      Navigator.of(context).pop();
    } else if (_step == _MomentStep.form) {
      setState(() => _step = _MomentStep.choose);
    } else {
      setState(() => _step = _MomentStep.form);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      String? photoBase64;
      if (_templateMode == MomentTemplateMode.photo &&
          _selectedPhotoIndex != null &&
          _selectedPhotoIndex! < _uploadedPhotos.length) {
        photoBase64 = base64Encode(_uploadedPhotos[_selectedPhotoIndex!]);
      }
      final item = MomentCardItem(
        id: 'm_${DateTime.now().microsecondsSinceEpoch}',
        ownerId: widget.ownerId,
        occasionIndex: _selectedOccasion,
        recipient: _recipientCtrl.text.trim(),
        title: _titleCtrl.text.trim().isEmpty
            ? _occasion.defaultTitle
            : _titleCtrl.text.trim(),
        slug: _slugCtrl.text.trim(),
        templateMode: _templateMode,
        photoBase64: photoBase64,
        reverseGradient: _reverseGradient,
        createdAt: DateTime.now(),
      );
      await _momentRepo.addMoment(item);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: SplashColors.tealDark,
          content: Text(
            'Kartu "${item.recipient}" berhasil dibuat dan muncul di halaman Link.',
            style: const TextStyle(color: SplashColors.white),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compositionWidth = screenWidth > 430.0 ? 430.0 : screenWidth;

    final String headerTitle = switch (_step) {
      _MomentStep.choose => 'KARTU MOMEN',
      _MomentStep.form => 'BUAT',
      _MomentStep.preview => 'PRATINJAU',
    };
    final String? headerBadge = switch (_step) {
      _MomentStep.choose => 'PILIH MOMEN',
      _MomentStep.form => _occasion.name,
      _MomentStep.preview => null,
    };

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
                  child: Column(
                    children: [
                      // Header
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          _step == _MomentStep.preview ? 26 : 18,
                          16,
                          12,
                        ),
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
                                    color: SplashColors.white.withValues(
                                      alpha: 0.8,
                                    ),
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
                                      child: _MomentHeaderTitle(
                                        title: headerTitle,
                                      ),
                                    ),
                                  ),
                                  if (headerBadge != null) ...[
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
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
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
                                          headerBadge.toUpperCase(),
                                          style: const TextStyle(
                                            fontFamily:
                                                SplashTypography.fontSpaceMono,
                                            fontFamilyFallback: SplashTypography
                                                .fontFallbackMono,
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
                      ),

                      // Body
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                          child: switch (_step) {
                            _MomentStep.choose => _buildChooseStep(),
                            _MomentStep.form => _buildFormStep(),
                            _MomentStep.preview => _buildPreviewStep(),
                          },
                        ),
                      ),

                      // Footer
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
                        child: switch (_step) {
                          _MomentStep.choose => _MomentActionButton(
                            label: 'Lanjut',
                            trailingIcon: Icons.chevron_right_rounded,
                            onPressed: () =>
                                setState(() => _step = _MomentStep.form),
                          ),
                          _MomentStep.form => _MomentActionButton(
                            label: 'Lanjut',
                            trailingIcon: Icons.chevron_right_rounded,
                            enabled: _canPreview,
                            onPressed: _canPreview
                                ? () => setState(
                                    () => _step = _MomentStep.preview,
                                  )
                                : null,
                          ),
                          _MomentStep.preview => _MomentActionButton(
                            label: 'Simpan Kartu',
                            leadingIcon: Icons.check_rounded,
                            onPressed: _save,
                          ),
                        },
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

  Widget _buildChooseStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 14),
          child: Text(
            'Momen apa yang mau kamu rayakan?',
            style: TextStyle(
              fontFamily: SplashTypography.fontInter,
              fontFamilyFallback: SplashTypography.fontFallbackSans,
              fontSize: 14,
              color: SplashColors.white,
            ),
          ),
        ),
        for (var i = 0; i < _occasions.length; i++) ...[
          _OccasionCard(
            index: i,
            occasion: _occasions[i],
            selected: i == _selectedOccasion,
            onTap: () => _selectOccasion(i),
          ),
          if (i < _occasions.length - 1) const SizedBox(height: 12),
        ],
        const SizedBox(height: 22),
        const Center(
          child: SizedBox(
            width: 56,
            height: 34,
            child: CustomPaint(painter: FishPainter()),
          ),
        ),
      ],
    );
  }

  Widget _buildFormStep() {
    return Container(
      padding: const EdgeInsets.all(14),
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _FieldLabel('Untuk siapa?'),
          const SizedBox(height: 5),
          TextField(
            controller: _recipientCtrl,
            maxLength: 30,
            style: _inputTextStyle,
            onChanged: (value) {
              if (!_customSlug) {
                _slugCtrl.text = _slugify(value);
              }
              setState(() {});
            },
            decoration: _inputDecoration('contoh: Raka'),
          ),
          const SizedBox(height: 12),
          const _FieldLabel('Judul kartu'),
          const SizedBox(height: 5),
          TextField(
            controller: _titleCtrl,
            maxLength: 55,
            style: _inputTextStyle,
            onChanged: (_) => setState(() {}),
            decoration: _inputDecoration(_occasion.defaultTitle),
          ),
          const SizedBox(height: 12),
          const _FieldLabel('Link kartu'),
          const SizedBox(height: 5),
          Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFBF8FF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFDED0F0), width: 2),
            ),
            child: Row(
              children: [
                const Text(
                  'solvzie.fess/momen/',
                  style: TextStyle(
                    fontFamily: SplashTypography.fontSpaceMono,
                    fontFamilyFallback: SplashTypography.fontFallbackMono,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF5426A1),
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _slugCtrl,
                    style: _inputTextStyle,
                    onChanged: (value) {
                      _customSlug = true;
                      final clean = value.toLowerCase().replaceAll(
                        RegExp(r'[^a-z0-9-]'),
                        '',
                      );
                      if (clean != value) {
                        _slugCtrl.value = TextEditingValue(
                          text: clean,
                          selection: TextSelection.collapsed(
                            offset: clean.length,
                          ),
                        );
                      }
                      setState(() {});
                    },
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: 'nama-kartu',
                      hintStyle: TextStyle(
                        fontFamily: SplashTypography.fontInter,
                        fontFamilyFallback: SplashTypography.fontFallbackSans,
                        fontSize: 14,
                        color: Color(0xFF8C829B),
                      ),
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _slugTaken
                ? 'Link sudah dipakai.'
                : _validSlug
                ? '✓ Link tersedia'
                : 'Gunakan minimal 3 huruf atau angka.',
            style: TextStyle(
              fontFamily: SplashTypography.fontInter,
              fontFamilyFallback: SplashTypography.fontFallbackSans,
              fontSize: 13,
              fontWeight: _validSlug && !_slugTaken
                  ? FontWeight.w600
                  : FontWeight.w400,
              color: _slugTaken
                  ? const Color(0xFFB42318)
                  : _validSlug
                  ? const Color(0xFF136047)
                  : const Color(0xFF53436A),
            ),
          ),
          const SizedBox(height: 14),

          // TemplateManager (ported from DesignMobileNew/src/App.tsx)
          _buildTemplateManager(),
        ],
      ),
    );
  }

  Widget _buildTemplateManager() {
    final full = _uploadedPhotos.length >= _maxTemplates;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // .template-label
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 8,
          runSpacing: 4,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  'Template saya',
                  style: TextStyle(
                    fontFamily: SplashTypography.fontInter,
                    fontFamilyFallback: SplashTypography.fontFallbackSans,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: SplashColors.ink,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0E1F7),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${_uploadedPhotos.length}/$_maxTemplates',
                    style: const TextStyle(
                      fontFamily: SplashTypography.fontInter,
                      fontFamilyFallback: SplashTypography.fontFallbackSans,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: SplashColors.ink,
                    ),
                  ),
                ),
              ],
            ),
            const Text(
              'Foto polos tanpa teks',
              style: TextStyle(
                fontFamily: SplashTypography.fontInter,
                fontFamilyFallback: SplashTypography.fontFallbackSans,
                fontSize: 9.5,
                color: Color(0xFF7E7588),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // .template-gallery (76x104 tiles, radius 16, gap 12)
        SizedBox(
          height: 112,
          child: ListView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(2, 2, 2, 6),
            children: [
              // 1. Built-in occasion template tile
              _TemplateTileFrame(
                selected: _templateMode == MomentTemplateMode.builtin,
                outlineColor: const Color(0xFF7C5CFC),
                checkBg: const Color(0xFF6433B0),
                onTap: () => setState(() {
                  _templateMode = MomentTemplateMode.builtin;
                  _reverseGradient = false;
                }),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MomentOccasionTemplateBg(occasionIndex: _selectedOccasion),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        color: const Color(0xFF281940),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3,
                          vertical: 4,
                        ),
                        child: Text(
                          'Bawaan ${_occasion.name}',
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: SplashTypography.fontFredoka,
                            fontFamilyFallback:
                                SplashTypography.fontFallbackSans,
                            fontSize: 10,
                            height: 1.05,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // 2. Gradient tile ("Gradasi acak") — tapping while selected flips direction
              _TemplateTileFrame(
                selected: _templateMode == MomentTemplateMode.gradient,
                outlineColor: SplashColors.magenta,
                showPinkRing: true,
                checkBg: SplashColors.magenta,
                onTap: () => setState(() {
                  if (_templateMode == MomentTemplateMode.gradient) {
                    _reverseGradient = !_reverseGradient;
                  } else {
                    _templateMode = MomentTemplateMode.gradient;
                  }
                }),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: _reverseGradient
                          ? const [Color(0xFFFF9A3D), Color(0xFFFF6EC7)]
                          : const [Color(0xFFFF6EC7), Color(0xFFFF9A3D)],
                    ),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: Alignment(-0.4, -0.6),
                            radius: 0.7,
                            colors: [Color(0x73FFFFFF), Color(0x00FFFFFF)],
                          ),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.all(8),
                        child: Align(
                          alignment: Alignment.bottomLeft,
                          child: Text(
                            'Gradasi acak',
                            style: TextStyle(
                              fontFamily: SplashTypography.fontFredoka,
                              fontFamilyFallback:
                                  SplashTypography.fontFallbackSans,
                              fontSize: 9.5,
                              height: 1.2,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // 3. Uploaded photo tiles
              for (var i = 0; i < _uploadedPhotos.length; i++) ...[
                _TemplateTileFrame(
                  selected:
                      _templateMode == MomentTemplateMode.photo &&
                      _selectedPhotoIndex == i,
                  outlineColor: SplashColors.magenta,
                  showPinkRing: true,
                  checkBg: SplashColors.magenta,
                  onTap: () => setState(() {
                    _templateMode = MomentTemplateMode.photo;
                    _selectedPhotoIndex = i;
                  }),
                  child: Image.memory(_uploadedPhotos[i], fit: BoxFit.cover),
                ),
                const SizedBox(width: 12),
              ],

              // 4. Dashed "Tambah gambar" tile
              Opacity(
                opacity: full ? 0.45 : 1.0,
                child: SizedBox(
                  width: 76,
                  height: 104,
                  child: DashedTileBorder(
                    color: const Color(0xFFD8C9DF),
                    radius: 16,
                    child: Material(
                      color: const Color(0xFFF8F2FB),
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        onTap: full ? null : _addImage,
                        borderRadius: BorderRadius.circular(16),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: const BoxDecoration(
                                color: SplashColors.magenta,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.add_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 4),
                              child: Text(
                                'Tambah gambar',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: SplashTypography.fontInter,
                                  fontFamilyFallback:
                                      SplashTypography.fontFallbackSans,
                                  fontSize: 9,
                                  height: 1.15,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF8439C5),
                                ),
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
          ),
        ),
        const SizedBox(height: 12),

        // .dual-buttons .template-actions
        Row(
          children: [
            Expanded(
              child: Opacity(
                opacity: full ? 0.45 : 1.0,
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment(-0.96, -0.26),
                      end: Alignment(0.96, 0.26),
                      colors: [Color(0xFFFF9A3D), Color(0xFFFF6EC7)],
                    ),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFFB94B59),
                        offset: Offset(0, 3),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      onTap: full ? null : _addImage,
                      borderRadius: BorderRadius.circular(999),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_rounded,
                            size: 19,
                            color: Colors.white,
                          ),
                          SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'Tambah gambar',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: SplashTypography.fontFredoka,
                                fontFamilyFallback:
                                    SplashTypography.fontFallbackSans,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: _canDeletePhoto
                      ? Colors.white
                      : const Color(0xFFF3F0FB),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _canDeletePhoto
                        ? const Color(0xFFB42318)
                        : const Color(0xFF767694),
                    width: 2,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x615A5A7A),
                      offset: Offset(0, 4),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    onTap: _canDeletePhoto ? _confirmDeletePhoto : null,
                    borderRadius: BorderRadius.circular(999),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: _canDeletePhoto
                              ? const Color(0xFFB42318)
                              : const Color(0xFF767694),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Hapus gambar',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: SplashTypography.fontFredoka,
                              fontFamilyFallback:
                                  SplashTypography.fontFallbackSans,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: _canDeletePhoto
                                  ? const Color(0xFFB42318)
                                  : const Color(0xFF767694),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPreviewStep() {
    final gradColors = _reverseGradient
        ? [_occasion.colorB, _occasion.colorA]
        : [_occasion.colorA, _occasion.colorB];
    final hasCustomBg = _templateMode != MomentTemplateMode.builtin;

    return Center(
      child: Container(
        width: 278,
        height: 494,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: const Alignment(-0.42, -0.9),
            end: const Alignment(0.42, 0.9),
            colors: gradColors,
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: SplashColors.white, width: 4),
          boxShadow: const [
            BoxShadow(
              color: Color(0xFF123F57),
              offset: Offset(0, 8),
              blurRadius: 0,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_templateMode == MomentTemplateMode.builtin)
                MomentOccasionTemplateBg(occasionIndex: _selectedOccasion)
              else if (_templateMode == MomentTemplateMode.photo &&
                  _selectedPhotoIndex != null &&
                  _selectedPhotoIndex! < _uploadedPhotos.length)
                Image.memory(
                  _uploadedPhotos[_selectedPhotoIndex!],
                  fit: BoxFit.cover,
                ),

              if (hasCustomBg) ...[
                Positioned(
                  top: 8,
                  left: 12,
                  child: Transform.rotate(
                    angle: -0.21,
                    child: MomentDecoIcon(
                      occasionIndex: _selectedOccasion,
                      size: 37,
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 16,
                  child: Transform.rotate(
                    angle: 0.21,
                    child: MomentCompanionSticker(
                      occasionIndex: _selectedOccasion,
                      size: 35,
                    ),
                  ),
                ),
                Positioned(
                  right: 16,
                  bottom: 56,
                  child: Transform.rotate(
                    angle: 0.21,
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      size: 21,
                      color: Color(0xFF79499B),
                    ),
                  ),
                ),
              ],

              Padding(
                padding: const EdgeInsets.fromLTRB(16, 54, 16, 20),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: SplashColors.white.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        _displayTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: SplashTypography.fontFredoka,
                          fontFamilyFallback: SplashTypography.fontFallbackSans,
                          fontSize: 22,
                          height: 1.05,
                          fontWeight: FontWeight.w700,
                          color: SplashColors.ink,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _occasion.colorB.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: SplashColors.white),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x22391F4B),
                            offset: Offset(0, 4),
                            blurRadius: 14,
                          ),
                        ],
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Dari: Anonim',
                            style: TextStyle(
                              fontFamily: SplashTypography.fontSpaceMono,
                              fontFamilyFallback:
                                  SplashTypography.fontFallbackMono,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: SplashColors.ink,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Semoga semua mimpimu tercapai tahun ini!',
                            style: TextStyle(
                              fontFamily: SplashTypography.fontInter,
                              fontFamilyFallback:
                                  SplashTypography.fontFallbackSans,
                              fontSize: 13.5,
                              height: 1.35,
                              color: SplashColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ClipOval(
                          child: Image.asset(
                            'assets/Solvzie.fess.jpeg',
                            width: 26,
                            height: 26,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'solvzie.fess',
                          style: TextStyle(
                            fontFamily: SplashTypography.fontFredoka,
                            fontFamilyFallback:
                                SplashTypography.fontFallbackSans,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: SplashColors.white,
                            shadows: [
                              Shadow(
                                offset: Offset(0, 1),
                                blurRadius: 2,
                                color: Color(0xFF281940),
                              ),
                              Shadow(
                                offset: Offset(0, 0),
                                blurRadius: 4,
                                color: Color(0xFF281940),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  TextStyle get _inputTextStyle => const TextStyle(
    fontFamily: SplashTypography.fontInter,
    fontFamilyFallback: SplashTypography.fontFallbackSans,
    fontSize: 14,
    color: SplashColors.ink,
  );

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontFamily: SplashTypography.fontInter,
        fontFamilyFallback: SplashTypography.fontFallbackSans,
        fontSize: 14,
        color: Color(0xFF8C829B),
      ),
      counterText: '',
      filled: true,
      fillColor: const Color(0xFFFBF8FF),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFDED0F0), width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFF7C5CFC), width: 2),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: SplashTypography.fontInter,
        fontFamilyFallback: SplashTypography.fontFallbackSans,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: SplashColors.ink,
      ),
    );
  }
}

class _MomentHeaderTitle extends StatelessWidget {
  final String title;

  const _MomentHeaderTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    const baseStyle = TextStyle(
      fontFamily: SplashTypography.fontFredoka,
      fontFamilyFallback: SplashTypography.fontFallbackSans,
      fontSize: 38,
      height: 1.0,
      letterSpacing: -0.5,
      fontWeight: FontWeight.w700,
      color: Color(0xFF8DF0BC),
      shadows: [
        Shadow(offset: Offset(0, 2), color: Color(0xFF4CC38A)),
        Shadow(offset: Offset(0, 5), color: Color(0xFF21765F)),
        Shadow(offset: Offset(0, 7), color: Color(0xFF154454)),
      ],
    );

    if (title != 'KARTU MOMEN') {
      return Text(title, style: baseStyle);
    }

    const pinkStyle = TextStyle(
      color: Color(0xFFF9A8C4),
      shadows: [
        Shadow(offset: Offset(0, 2), color: Color(0xFFBB5385)),
        Shadow(offset: Offset(0, 5), color: Color(0xFF803C6C)),
        Shadow(offset: Offset(0, 7), color: Color(0xFF154454)),
      ],
    );

    return const Text.rich(
      TextSpan(
        children: [
          TextSpan(text: 'K'),
          TextSpan(text: 'A', style: pinkStyle),
          TextSpan(text: 'RTU M'),
          TextSpan(text: 'O', style: pinkStyle),
          TextSpan(text: 'MEN'),
        ],
      ),
      style: baseStyle,
    );
  }
}

class _MomentActionButton extends StatelessWidget {
  final String label;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final bool enabled;
  final VoidCallback? onPressed;

  const _MomentActionButton({
    required this.label,
    this.leadingIcon,
    this.trailingIcon,
    this.enabled = true,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 48,
      decoration: BoxDecoration(
        gradient: enabled
            ? const LinearGradient(
                begin: Alignment(-0.94, -0.34),
                end: Alignment(0.94, 0.34),
                colors: [Color(0xFF733AD2), Color(0xFF345DBD)],
              )
            : null,
        color: enabled ? null : const Color(0xFFDED9E5),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: enabled
            ? const [
                BoxShadow(
                  color: Color(0xFF302873),
                  offset: Offset(0, 4),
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
              if (leadingIcon != null) ...[
                Icon(
                  leadingIcon,
                  size: 20,
                  color: enabled ? Colors.white : const Color(0xFF534B62),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontFamily: SplashTypography.fontFredoka,
                  fontFamilyFallback: SplashTypography.fontFallbackSans,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: enabled ? Colors.white : const Color(0xFF534B62),
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 4),
                Icon(
                  trailingIcon,
                  size: 22,
                  color: enabled ? Colors.white : const Color(0xFF534B62),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TemplateTileFrame extends StatelessWidget {
  final bool selected;
  final Color outlineColor;
  final Color checkBg;
  final bool showPinkRing;
  final VoidCallback onTap;
  final Widget child;

  const _TemplateTileFrame({
    required this.selected,
    required this.outlineColor,
    required this.checkBg,
    this.showPinkRing = false,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 76,
      height: 104,
      decoration: BoxDecoration(
        color: const Color(0xFFF8F2FB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected ? outlineColor : const Color(0xFFD8C9DF),
          width: selected ? 3 : 2,
        ),
        boxShadow: selected && showPinkRing
            ? const [
                BoxShadow(
                  color: Color(0xFFFFD9FA),
                  spreadRadius: 2,
                  blurRadius: 0,
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              fit: StackFit.expand,
              children: [
                child,
                if (selected)
                  Positioned(
                    top: 5,
                    right: 5,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: checkBg,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        size: 13,
                        color: Colors.white,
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

class _OccasionCard extends StatelessWidget {
  final int index;
  final MomentOccasion occasion;
  final bool selected;
  final VoidCallback onTap;

  const _OccasionCard({
    required this.index,
    required this.occasion,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: SplashColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: selected ? const Color(0xFF7C5CFC) : SplashColors.magenta,
          width: 3,
        ),
        boxShadow: [
          if (selected)
            const BoxShadow(
              color: Color(0xFFDBC7FF),
              spreadRadius: 2,
              blurRadius: 0,
            ),
          const BoxShadow(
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
            constraints: const BoxConstraints(minHeight: 76),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: occasion.colorA,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 4,
                          child: ColoredBox(color: Color(0x20462961)),
                        ),
                        MomentDecoIcon(occasionIndex: index, size: 37),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        occasion.name,
                        style: const TextStyle(
                          fontFamily: SplashTypography.fontFredoka,
                          fontFamilyFallback: SplashTypography.fontFallbackSans,
                          fontSize: 21,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          color: SplashColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        occasion.detail,
                        style: const TextStyle(
                          fontFamily: SplashTypography.fontInter,
                          fontFamilyFallback: SplashTypography.fontFallbackSans,
                          fontSize: 13.5,
                          height: 1.3,
                          color: Color(0xFF53436A),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected
                        ? const Color(0xFF6433B0)
                        : Colors.transparent,
                    border: Border.all(
                      color: selected
                          ? const Color(0xFF6433B0)
                          : const Color(0xFFA88EC4),
                      width: 2,
                    ),
                  ),
                  child: selected
                      ? const Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: SplashColors.white,
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
