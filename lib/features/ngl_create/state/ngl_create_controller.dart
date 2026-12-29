import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile/features/ngl_create/models/ngl_draft.dart';
import 'package:mobile/features/ngl_create/models/pattern_templates.dart';
import 'package:mobile/features/ngl_create/repository/ngl_repository.dart';
import 'package:mobile/features/ngl_create/services/image_picker_service.dart';
import 'package:mobile/features/premium/repository/membership_repository.dart';

enum LinkStatus {
  empty,
  checking,
  available,
  taken,
  invalid,
}

enum NglFormMode {
  create,
  editDesign,
  editLink,
}

class NglCreateController extends ChangeNotifier {
  final NglRepository repository;
  final ImagePickerService imagePickerService;
  final MembershipRepository? membershipRepository;
  final String username;
  final NglFormMode mode;
  final NglItem? editingNgl;

  NglCreateController({
    required this.repository,
    required this.imagePickerService,
    this.membershipRepository,
    required this.username,
    this.mode = NglFormMode.create,
    this.editingNgl,
  }) {
    if (editingNgl != null) {
      _loadFromEditingNgl(editingNgl!);
    }
  }

  MembershipRepository get resolvedMembershipRepository =>
      membershipRepository ?? MockMembershipRepository.instance;

  String _name = '';
  String _slug = '';
  bool _manuallyEditedSlug = false;
  LinkStatus _linkStatus = LinkStatus.empty;
  Timer? _debounceTimer;

  // Uploaded template photos (max 5)
  final List<PickedTemplateImage> _photos = [];

  // Selected template (live for both gallery & preview)
  BackgroundType _draftBackgroundType = BackgroundType.gradient;
  int? _draftPhotoIndex;

  // Color preset, pattern template & bubble position
  GradientPreset _gradientKey = GradientPreset.candySunset;
  PatternTemplate? _patternTemplate;
  BubblePosition _bubblePosition = BubblePosition.tengah;
  bool _isSaved = false;

  // Getters
  String get name => _name;
  String get slug => _slug;
  LinkStatus get linkStatus => _linkStatus;
  List<PickedTemplateImage> get photos => List.unmodifiable(_photos);
  BackgroundType get draftBackgroundType => _draftBackgroundType;
  int? get draftPhotoIndex => _draftPhotoIndex;
  GradientPreset get gradientKey => _gradientKey;
  PatternTemplate? get patternTemplate => _patternTemplate;
  BubblePosition get bubblePosition => _bubblePosition;
  bool get isSaved => _isSaved;

  void _loadFromEditingNgl(NglItem ngl) {
    _name = ngl.name;
    _slug = ngl.slug;
    _manuallyEditedSlug = true;
    _linkStatus = LinkStatus.available;
    _photos.clear();
    _gradientKey = ngl.gradientKey;
    _bubblePosition = ngl.bubblePosition;
    if (ngl.backgroundType == BackgroundType.photo && ngl.photoBytes != null) {
      _photos.add(
        PickedTemplateImage(
          id: ngl.id,
          bytes: ngl.photoBytes!,
          path: ngl.photoPath,
          name: ngl.name,
        ),
      );
      _draftBackgroundType = BackgroundType.photo;
      _draftPhotoIndex = 0;
      _patternTemplate = null;
    } else if (ngl.backgroundType == BackgroundType.pattern &&
        ngl.patternTemplate != null) {
      _draftBackgroundType = BackgroundType.pattern;
      _patternTemplate = ngl.patternTemplate;
      _draftPhotoIndex = null;
    } else {
      _draftBackgroundType = BackgroundType.gradient;
      _draftPhotoIndex = null;
      _patternTemplate = null;
    }
  }

  void markSaved() {
    _isSaved = true;
  }

  bool get isCanProceed =>
      _name.trim().isNotEmpty &&
      _linkStatus == LinkStatus.available &&
      (_draftBackgroundType == BackgroundType.gradient ||
          (_draftBackgroundType == BackgroundType.pattern &&
              _patternTemplate != null) ||
          (_draftPhotoIndex != null && _draftPhotoIndex! < _photos.length));

  bool get isCanSaveLink =>
      _name.trim().isNotEmpty && _linkStatus == LinkStatus.available;

  bool get isSlugChanged {
    if (editingNgl == null) return false;
    return _slug.trim().toLowerCase() != editingNgl!.slug.trim().toLowerCase();
  }

  bool get hasDesignChanges {
    final original = editingNgl;
    if (original == null) return false;
    if (_draftBackgroundType != original.backgroundType) return true;
    if (_gradientKey != original.gradientKey) return true;
    if (_patternTemplate != original.patternTemplate) return true;
    if (_bubblePosition != original.bubblePosition) return true;
    if (_draftBackgroundType == BackgroundType.photo) {
      final currentBytes = draftPhoto?.bytes;
      if (!identical(currentBytes, original.photoBytes)) {
        return true;
      }
    }
    return false;
  }

  PickedTemplateImage? get draftPhoto {
    if (_draftBackgroundType == BackgroundType.photo &&
        _draftPhotoIndex != null &&
        _draftPhotoIndex! < _photos.length) {
      return _photos[_draftPhotoIndex!];
    }
    return null;
  }

  void setName(String val) {
    _name = val;
    if (!_manuallyEditedSlug) {
      _slug = _slugify(val);
    }
    _triggerLinkCheck();
    notifyListeners();
  }

  void setSlug(String val) {
    _slug = val.trim().toLowerCase();
    _manuallyEditedSlug = true;
    _triggerLinkCheck();
    notifyListeners();
  }

  void _triggerLinkCheck() {
    _debounceTimer?.cancel();
    final candidate = _slug.trim();
    if (candidate.isEmpty) {
      _linkStatus = LinkStatus.empty;
      return;
    }

    // Format regex: huruf kecil, angka, dot, hyphen, underscore (3-24 karakter)
    final formatValid = RegExp(r'^[a-z0-9._-]{3,24}$').hasMatch(candidate);
    if (!formatValid) {
      _linkStatus = LinkStatus.invalid;
      return;
    }

    _linkStatus = LinkStatus.checking;
    final String? excludeId =
        mode == NglFormMode.editLink ? editingNgl?.id : null;
    // Debounce 400 ms sesuai spesifikasi
    _debounceTimer = Timer(const Duration(milliseconds: 400), () async {
      try {
        final available = await repository.isSlugAvailable(
          candidate,
          excludeNglId: excludeId,
        );
        _linkStatus = available ? LinkStatus.available : LinkStatus.taken;
      } catch (e) {
        _linkStatus = LinkStatus.invalid;
      }
      notifyListeners();
    });
  }

  String _slugify(String text) {
    return text
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[^a-z0-9\s-_]'), '')
        .replaceAll(RegExp(r'[\s_]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
  }

  void selectGradient() {
    _draftBackgroundType = BackgroundType.gradient;
    _draftPhotoIndex = null;
    _patternTemplate = null;
    notifyListeners();
  }

  void selectPattern(PatternTemplate template) {
    _draftBackgroundType = BackgroundType.pattern;
    _patternTemplate = template;
    _draftPhotoIndex = null;
    notifyListeners();
  }

  void selectPhoto(int index) {
    if (index >= 0 && index < _photos.length) {
      _draftBackgroundType = BackgroundType.photo;
      _draftPhotoIndex = index;
      _patternTemplate = null;
      notifyListeners();
    }
  }

  Future<bool> pickAndAddPhoto() async {
    if (_photos.length >= 5) {
      return false;
    }
    final image = await imagePickerService.pickTemplateImage();
    if (image == null) return false;

    _photos.add(image);
    _draftBackgroundType = BackgroundType.photo;
    _draftPhotoIndex = _photos.length - 1;
    _patternTemplate = null;
    notifyListeners();
    return true;
  }

  Future<bool> replaceCurrentPhoto() async {
    if (_draftBackgroundType != BackgroundType.photo ||
        _draftPhotoIndex == null ||
        _draftPhotoIndex! >= _photos.length) {
      return false; // // TODO(design): perilaku saat gradasi
    }
    final image = await imagePickerService.pickTemplateImage();
    if (image == null) return false;

    _photos[_draftPhotoIndex!] = image;
    notifyListeners();
    return true;
  }

  bool deleteCurrentPhoto() {
    if (_draftBackgroundType != BackgroundType.photo ||
        _draftPhotoIndex == null ||
        _draftPhotoIndex! >= _photos.length) {
      return false;
    }

    final removedIndex = _draftPhotoIndex!;
    _photos.removeAt(removedIndex);

    // Reset pilihan ke Gradasi acak
    _draftBackgroundType = BackgroundType.gradient;
    _draftPhotoIndex = null;
    _patternTemplate = null;

    notifyListeners();
    return true;
  }

  bool setGradientPreset(GradientPreset preset) {
    // Pilihan warna HANYA berfungsi jika template terpilih adalah Gradasi acak/warna bawaan.
    // Jika template terpilih adalah FOTO atau POLA EKSKLUSIF: tidak mengubah apa pun.
    if (_draftBackgroundType != BackgroundType.gradient) {
      return false;
    }
    _gradientKey = preset;
    notifyListeners();
    return true;
  }

  void setBubblePosition(BubblePosition pos) {
    _bubblePosition = pos;
    notifyListeners();
  }

  void applyDraftToPreview() {
    notifyListeners();
  }

  NglItem buildNglItem() {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final photo = draftPhoto;
    final cleanSlug = _slug.trim();

    return NglItem(
      id: id,
      name: _name.trim(),
      slug: cleanSlug,
      link: 'https://solvzie.fess/@$cleanSlug',
      type: 'Menfess',
      backgroundType: _draftBackgroundType,
      photoPath: photo?.path,
      photoBytes: photo?.bytes,
      gradientKey: _gradientKey,
      patternTemplate:
          _draftBackgroundType == BackgroundType.pattern ? _patternTemplate : null,
      bubblePosition: _bubblePosition,
      active: true,
      deleted: false,
      messageCount: 0,
      newMessageCount: 0,
    );
  }

  NglItem buildUpdatedDesignItem() {
    final original = editingNgl!;
    final photo = draftPhoto;
    return NglItem(
      id: original.id,
      name: original.name,
      slug: original.slug,
      link: original.link,
      type: original.type,
      backgroundType: _draftBackgroundType,
      photoPath: _draftBackgroundType == BackgroundType.photo ? photo?.path : null,
      photoBytes: _draftBackgroundType == BackgroundType.photo ? photo?.bytes : null,
      gradientKey: _gradientKey,
      patternTemplate:
          _draftBackgroundType == BackgroundType.pattern ? _patternTemplate : null,
      bubblePosition: _bubblePosition,
      active: original.active,
      deleted: original.deleted,
      messageCount: original.messageCount,
      newMessageCount: original.newMessageCount,
    );
  }

  NglItem buildUpdatedLinkItem() {
    final original = editingNgl!;
    final cleanSlug = _slug.trim().toLowerCase();
    return original.copyWith(
      name: _name.trim(),
      slug: cleanSlug,
      link: 'https://solvzie.fess/@$cleanSlug',
    );
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}
