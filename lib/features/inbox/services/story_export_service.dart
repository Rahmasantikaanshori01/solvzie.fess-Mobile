import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:gal/gal.dart';
import 'package:mobile/core/config/app_config.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Result of saving or sharing a rendered story card.
class StoryExportResult {
  final bool success;
  final String message;

  const StoryExportResult({
    required this.success,
    required this.message,
  });
}

/// Abstract service wrapping story capture, gallery saving, and Instagram Story
/// sharing so widget tests can supply a fake implementation.
abstract class StoryExportService {
  Future<Uint8List> capturePreview(GlobalKey boundaryKey);

  Future<StoryExportResult> saveToGallery(
    Uint8List pngBytes, {
    required String fileName,
  });

  Future<StoryExportResult> shareStory(
    Uint8List pngBytes, {
    required String fileName,
    String? caption,
  });
}

/// Production implementation that exports a 1080x1920 PNG (360x640 @ 3.0x),
/// shares directly to Instagram Story as a full-screen background asset, and
/// falls back cleanly to the system share sheet if Instagram is unavailable.
class DefaultStoryExportService implements StoryExportService {
  static const MethodChannel _instagramChannel =
      MethodChannel('com.solvzie.fess/instagram_story');
  static const double exportPixelRatio = 3.0;

  const DefaultStoryExportService();

  @override
  Future<Uint8List> capturePreview(GlobalKey boundaryKey) async {
    try {
      final renderObject = boundaryKey.currentContext?.findRenderObject();
      if (renderObject is RenderRepaintBoundary) {
        if (renderObject.debugNeedsPaint) {
          WidgetsBinding.instance.scheduleFrame();
          await Future.delayed(const Duration(milliseconds: 100));
        }
        final ui.Image image =
            await renderObject.toImage(pixelRatio: exportPixelRatio);
        try {
          final byteData =
              await image.toByteData(format: ui.ImageByteFormat.png);
          if (byteData != null) {
            return byteData.buffer.asUint8List();
          }
        } finally {
          image.dispose();
        }
      }
    } catch (_) {
      // Fall back to empty payload when rasterization is unavailable.
    }
    return Uint8List(0);
  }

  @override
  Future<StoryExportResult> saveToGallery(
    Uint8List pngBytes, {
    required String fileName,
  }) async {
    if (pngBytes.isEmpty) {
      return const StoryExportResult(
        success: false,
        message: 'Gagal menyiapkan gambar story.',
      );
    }

    if (kIsWeb) {
      try {
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(
                pngBytes,
                mimeType: 'image/png',
                name: '$fileName.png',
              ),
            ],
            text: 'Story solvzie.fess',
          ),
        );
        return const StoryExportResult(
          success: true,
          message: 'Siap disimpan atau dibagikan',
        );
      } catch (_) {
        return const StoryExportResult(
          success: true,
          message: 'Pratinjau story siap (simpan galeri tersedia di Android/iOS)',
        );
      }
    }

    try {
      await Gal.putImageBytes(pngBytes, name: fileName);
      return const StoryExportResult(
        success: true,
        message: 'Tersimpan di galeri',
      );
    } catch (_) {
      return const StoryExportResult(
        success: false,
        message: 'Gagal menyimpan ke galeri. Pastikan izin galeri aktif.',
      );
    }
  }

  @override
  Future<StoryExportResult> shareStory(
    Uint8List pngBytes, {
    required String fileName,
    String? caption,
  }) async {
    if (pngBytes.isEmpty) {
      return const StoryExportResult(
        success: false,
        message: 'Gagal menyiapkan gambar story.',
      );
    }

    if (kIsWeb) {
      return _shareViaSystemSheetBytes(
        pngBytes,
        fileName: fileName,
        caption: caption,
      );
    }

    final File tempFile;
    try {
      final tempDir = await getTemporaryDirectory();
      final sanitized = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      tempFile = File('${tempDir.path}/$sanitized.png');
      await tempFile.writeAsBytes(pngBytes, flush: true);
    } catch (_) {
      return _shareViaSystemSheetBytes(
        pngBytes,
        fileName: fileName,
        caption: caption,
      );
    }

    try {
      final shared = await _instagramChannel.invokeMethod<bool>(
        'shareToInstagramStory',
        <String, dynamic>{
          'filePath': tempFile.path,
          'facebookAppId': AppConfig.facebookAppId,
        },
      );
      if (shared == true) {
        return const StoryExportResult(
          success: true,
          message: 'Membuka Instagram Story...',
        );
      }
    } on PlatformException catch (e) {
      if (e.code == 'INSTAGRAM_NOT_INSTALLED') {
        return _shareFallbackAfterMissingInstagram(
          tempFile,
          fileName: fileName,
          caption: caption,
        );
      }
    } on MissingPluginException {
      return _shareFallbackAfterMissingInstagram(
        tempFile,
        fileName: fileName,
        caption: caption,
      );
    } catch (_) {
      // Fall through to system share sheet below.
    }

    return _shareFallbackAfterMissingInstagram(
      tempFile,
      fileName: fileName,
      caption: caption,
    );
  }

  Future<StoryExportResult> _shareFallbackAfterMissingInstagram(
    File file, {
    required String fileName,
    String? caption,
  }) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(
              file.path,
              mimeType: 'image/png',
              name: '$fileName.png',
            ),
          ],
          text: caption,
        ),
      );
      return const StoryExportResult(
        success: true,
        message: 'Instagram belum terpasang, membuka bagikan lainnya...',
      );
    } catch (_) {
      return const StoryExportResult(
        success: false,
        message: 'Instagram belum terpasang',
      );
    }
  }

  Future<StoryExportResult> _shareViaSystemSheetBytes(
    Uint8List pngBytes, {
    required String fileName,
    String? caption,
  }) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              pngBytes,
              mimeType: 'image/png',
              name: '$fileName.png',
            ),
          ],
          text: caption,
        ),
      );
      return const StoryExportResult(
        success: true,
        message: 'Membuka bagikan story...',
      );
    } catch (_) {
      return const StoryExportResult(
        success: false,
        message: 'Fitur bagikan tidak tersedia di perangkat ini.',
      );
    }
  }
}

/// Fake service for unit and widget testing without platform plugins.
class FakeStoryExportService implements StoryExportService {
  int saveCallCount = 0;
  int shareCallCount = 0;
  Uint8List? lastSavedBytes;
  Uint8List? lastSharedBytes;
  bool shouldSucceed = true;

  @override
  Future<Uint8List> capturePreview(GlobalKey boundaryKey) async {
    return Uint8List.fromList(const [1, 2, 3]);
  }

  @override
  Future<StoryExportResult> saveToGallery(
    Uint8List pngBytes, {
    required String fileName,
  }) async {
    saveCallCount++;
    lastSavedBytes = pngBytes;
    return StoryExportResult(
      success: shouldSucceed,
      message: shouldSucceed ? 'Tersimpan di galeri' : 'Gagal menyimpan',
    );
  }

  @override
  Future<StoryExportResult> shareStory(
    Uint8List pngBytes, {
    required String fileName,
    String? caption,
  }) async {
    shareCallCount++;
    lastSharedBytes = pngBytes;
    return StoryExportResult(
      success: shouldSucceed,
      message: shouldSucceed ? 'Membuka bagikan story...' : 'Gagal membagikan',
    );
  }
}
