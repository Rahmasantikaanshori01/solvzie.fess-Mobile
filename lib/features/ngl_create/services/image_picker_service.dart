import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

/// Representation of a template or profile image chosen by the user.
/// Supports both Uint8List (works in Web & Mobile) and optional file path (mobile only).
class PickedTemplateImage {
  final String id;
  final Uint8List bytes;
  final String? path;
  final String name;

  const PickedTemplateImage({
    required this.id,
    required this.bytes,
    this.path,
    required this.name,
  });
}

/// Interface for picking images to enable unit/widget test mocking.
abstract class ImagePickerService {
  Future<PickedTemplateImage?> pickTemplateImage();

  Future<PickedTemplateImage?> pickMomentTemplateImage({BuildContext? context});

  Future<PickedTemplateImage?> pickProfileImage({
    required ImageSource source,
    BuildContext? context,
  });
}

/// Default implementation using `image_picker` and `image_cropper`.
class DefaultImagePickerService implements ImagePickerService {
  final ImagePicker _picker = ImagePicker();
  final ImageCropper _cropper = ImageCropper();

  @override
  Future<PickedTemplateImage?> pickTemplateImage() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1080,
        maxHeight: 1920,
        imageQuality: 85,
      );
      if (file == null) return null;

      final bytes = await file.readAsBytes();
      // Maximum 5 MB check
      if (bytes.lengthInBytes > 5 * 1024 * 1024) {
        throw Exception('Ukuran file melebihi 5 MB');
      }

      return PickedTemplateImage(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        bytes: bytes,
        path: kIsWeb ? null : file.path,
        name: file.name,
      );
    } catch (e) {
      debugPrint('DefaultImagePickerService error: $e');
      rethrow;
    }
  }

  @override
  Future<PickedTemplateImage?> pickMomentTemplateImage({
    BuildContext? context,
  }) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 90,
      );
      if (picked == null) return null;

      final CroppedFile? cropped = await _cropper.cropImage(
        sourcePath: picked.path,
        aspectRatio: const CropAspectRatio(ratioX: 9, ratioY: 16),
        maxWidth: 1080,
        maxHeight: 1920,
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 85,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Potong Latar 9:16',
            lockAspectRatio: true,
          ),
          IOSUiSettings(
            title: 'Potong Latar 9:16',
            aspectRatioLockEnabled: true,
            resetAspectRatioEnabled: false,
          ),
        ],
      );
      if (cropped == null) return null;

      final bytes = await cropped.readAsBytes();
      if (bytes.lengthInBytes > 5 * 1024 * 1024) {
        throw Exception('Ukuran file melebihi 5 MB');
      }
      return PickedTemplateImage(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        bytes: bytes,
        path: kIsWeb ? null : cropped.path,
        name: picked.name.isEmpty ? 'moment-template.jpg' : picked.name,
      );
    } catch (e) {
      debugPrint('DefaultImagePickerService.pickMomentTemplateImage error: $e');
      rethrow;
    }
  }

  @override
  Future<PickedTemplateImage?> pickProfileImage({
    required ImageSource source,
    BuildContext? context,
  }) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 90,
      );
      if (picked == null) return null;

      final CroppedFile? cropped = await _cropper.cropImage(
        sourcePath: picked.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        maxWidth: 512,
        maxHeight: 512,
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 80,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Potong Foto Profil',
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: true,
          ),
          IOSUiSettings(
            title: 'Potong Foto Profil',
            aspectRatioLockEnabled: true,
            resetAspectRatioEnabled: false,
          ),
        ],
      );
      if (cropped == null) return null;

      final bytes = await cropped.readAsBytes();
      return PickedTemplateImage(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        bytes: bytes,
        path: kIsWeb ? null : cropped.path,
        name: 'avatar.jpg',
      );
    } catch (e) {
      debugPrint('DefaultImagePickerService.pickProfileImage error: $e');
      rethrow;
    }
  }
}

/// Fake implementation for automated testing.
class FakeImagePickerService implements ImagePickerService {
  PickedTemplateImage? nextResult;
  PickedTemplateImage? nextProfileResult;
  bool shouldThrow = false;
  int pickCallCount = 0;
  int profilePickCallCount = 0;
  ImageSource? lastProfileSource;

  FakeImagePickerService({
    this.nextResult,
    this.nextProfileResult,
    this.shouldThrow = false,
  });

  @override
  Future<PickedTemplateImage?> pickTemplateImage() async {
    pickCallCount++;
    if (shouldThrow) {
      throw Exception('Simulated picker error');
    }
    return nextResult;
  }

  @override
  Future<PickedTemplateImage?> pickMomentTemplateImage({
    BuildContext? context,
  }) async {
    return pickTemplateImage();
  }

  @override
  Future<PickedTemplateImage?> pickProfileImage({
    required ImageSource source,
    BuildContext? context,
  }) async {
    profilePickCallCount++;
    lastProfileSource = source;
    if (shouldThrow) {
      throw Exception('Simulated profile picker error');
    }
    return nextProfileResult;
  }
}
