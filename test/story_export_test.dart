import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/config/app_config.dart';
import 'package:mobile/features/inbox/models/message_item.dart';
import 'package:mobile/features/inbox/repository/message_repository.dart';
import 'package:mobile/features/inbox/screens/story_screen.dart';
import 'package:mobile/features/inbox/services/story_export_service.dart';
import 'package:mobile/features/inbox/widgets/story_export_canvas.dart';
import 'package:mobile/features/inbox/widgets/story_message_bubble.dart';
import 'package:mobile/features/inbox/widgets/story_watermark.dart';
import 'package:mobile/features/ngl_create/models/ngl_draft.dart';
import 'package:mobile/features/ngl_create/repository/ngl_repository.dart';
import 'package:mobile/features/ngl_create/services/image_picker_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('StoryExportCanvas exports an exact 1080x1920 PNG (9:16 @ 3.0x)', (
    tester,
  ) async {
    final boundaryKey = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: OverflowBox(
              minWidth: StoryExportCanvas.logicalWidth,
              maxWidth: StoryExportCanvas.logicalWidth,
              minHeight: StoryExportCanvas.logicalHeight,
              maxHeight: StoryExportCanvas.logicalHeight,
              child: RepaintBoundary(
                key: boundaryKey,
                child: const StoryExportCanvas(
                  backgroundType: BackgroundType.gradient,
                  gradientKey: GradientPreset.candySunset,
                  bubblePosition: BubblePosition.tengah,
                  child: StoryMessageBubble(
                    username: 'raka',
                    messageText: 'semangat ujiannya ya!',
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final Uint8List pngBytes =
        await tester.runAsync(() async {
          return const DefaultStoryExportService().capturePreview(boundaryKey);
        }) ??
        Uint8List(0);

    expect(pngBytes, isNotEmpty);

    // Read PNG IHDR dimensions directly from bytes (offsets 16..23 big-endian)
    final byteData = ByteData.sublistView(pngBytes);
    final int width = byteData.getUint32(16);
    final int height = byteData.getUint32(20);

    expect(width, 1080);
    expect(height, 1920);

    // Also decode via dart:ui to ensure valid PNG image
    final ui.Image decoded = await tester.runAsync(() async {
      return decodeImageFromList(pngBytes);
    }) as ui.Image;
    expect(decoded.width, 1080);
    expect(decoded.height, 1920);
    decoded.dispose();
  });

  testWidgets(
    'Frosted-glass StoryMessageBubble renders & exports 1080x1920 on gradient, dark gradient, and photo',
    (tester) async {
      // Generate a 4x4 dark-teal PNG for photo background testing
      final photoBytes = await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        canvas.drawRect(
          const Rect.fromLTWH(0, 0, 4, 4),
          Paint()..color = const Color(0xFF1E3A5F),
        );
        final pic = recorder.endRecording();
        final img = await pic.toImage(4, 4);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        img.dispose();
        return data!.buffer.asUint8List();
      }) as Uint8List;

      final cases =
          <
            ({
              String label,
              BackgroundType bgType,
              GradientPreset gradient,
              PickedTemplateImage? photo,
            })
          >[
            (
              label: 'candySunset gradient',
              bgType: BackgroundType.gradient,
              gradient: GradientPreset.candySunset,
              photo: null,
            ),
            (
              label: 'purplePop gradient',
              bgType: BackgroundType.gradient,
              gradient: GradientPreset.purplePop,
              photo: null,
            ),
            (
              label: 'photo background',
              bgType: BackgroundType.photo,
              gradient: GradientPreset.candySunset,
              photo: PickedTemplateImage(
                id: 'test-photo',
                bytes: photoBytes,
                name: 'test.png',
              ),
            ),
          ];

      for (final c in cases) {
        final boundaryKey = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: OverflowBox(
                  minWidth: StoryExportCanvas.logicalWidth,
                  maxWidth: StoryExportCanvas.logicalWidth,
                  minHeight: StoryExportCanvas.logicalHeight,
                  maxHeight: StoryExportCanvas.logicalHeight,
                  child: RepaintBoundary(
                    key: boundaryKey,
                    child: StoryExportCanvas(
                      backgroundType: c.bgType,
                      photo: c.photo,
                      gradientKey: c.gradient,
                      bubblePosition: BubblePosition.tengah,
                      child: const StoryMessageBubble(
                        username: 'raka',
                        messageText: 'semangat ujiannya ya!',
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          await precacheImage(
            const AssetImage(StoryWatermark.logoAssetPath),
            tester.element(find.byType(StoryExportCanvas)),
          );
          if (c.photo != null) {
            await precacheImage(
              MemoryImage(c.photo!.bytes),
              tester.element(find.byType(StoryExportCanvas)),
            );
          }
        });
        await tester.pumpAndSettle();

        final pngBytes =
            await tester.runAsync(() async {
              return const DefaultStoryExportService().capturePreview(
                boundaryKey,
              );
            }) ??
            Uint8List(0);

        expect(pngBytes, isNotEmpty, reason: 'Failed for ${c.label}');

        final ui.Image decoded = await tester.runAsync(() async {
          return decodeImageFromList(pngBytes);
        }) as ui.Image;
        expect(decoded.width, 1080, reason: 'Width mismatch for ${c.label}');
        expect(decoded.height, 1920, reason: 'Height mismatch for ${c.label}');

        // Sample a pixel inside the glass bubble's right-side padding (730, 860)
        // away from the white text to confirm BackdropFilter + translucent
        // gradient lets the background tint bleed through.
        final rgba = await tester.runAsync(() async {
          return decoded.toByteData(format: ui.ImageByteFormat.rawRgba);
        }) as ByteData;
        final offset = (860 * 1080 + 730) * 4;
        final r = rgba.getUint8(offset);
        final g = rgba.getUint8(offset + 1);
        final b = rgba.getUint8(offset + 2);
        final a = rgba.getUint8(offset + 3);
        decoded.dispose();

        expect(a, 255, reason: 'Opaque exported pixel for ${c.label}');
        // Must NOT be solid white (255,255,255) — background tint bleeds through
        expect(
          r == 255 && g == 255 && b == 255,
          isFalse,
          reason:
              'Bubble is not solid white on ${c.label} (got rgba($r,$g,$b,$a))',
        );
      }
    },
  );

  test('shareStory sends temp PNG path and AppConfig.facebookAppId to native channel', () async {
    final tempDir = await Directory.systemTemp.createTemp('solvzie_story_test');
    addTearDown(() => tempDir.delete(recursive: true));

    const pathProviderChannel = MethodChannel(
      'plugins.flutter.io/path_provider',
    );
    const instagramChannel = MethodChannel('com.solvzie.fess/instagram_story');

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (call) async {
          if (call.method == 'getTemporaryDirectory') {
            return tempDir.path;
          }
          return null;
        });

    String? receivedMethod;
    Map<Object?, Object?>? receivedArgs;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(instagramChannel, (call) async {
          receivedMethod = call.method;
          receivedArgs = call.arguments as Map<Object?, Object?>?;
          return true;
        });

    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathProviderChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(instagramChannel, null);
    });

    final result = await const DefaultStoryExportService().shareStory(
      Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]),
      fileName: 'solvzie-story-test',
    );

    expect(result.success, isTrue);
    expect(result.message, 'Membuka Instagram Story...');
    expect(receivedMethod, 'shareToInstagramStory');
    expect(receivedArgs?['facebookAppId'], AppConfig.facebookAppId);
    final filePath = receivedArgs?['filePath'] as String?;
    expect(filePath, isNotNull);
    expect(filePath!.endsWith('solvzie-story-test.png'), isTrue);
    expect(File(filePath).existsSync(), isTrue);
  });

  test('shareStory handles INSTAGRAM_NOT_INSTALLED cleanly', () async {
    final tempDir = await Directory.systemTemp.createTemp(
      'solvzie_story_fallback',
    );
    addTearDown(() => tempDir.delete(recursive: true));

    const pathProviderChannel = MethodChannel(
      'plugins.flutter.io/path_provider',
    );
    const instagramChannel = MethodChannel('com.solvzie.fess/instagram_story');

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (call) async {
          if (call.method == 'getTemporaryDirectory') {
            return tempDir.path;
          }
          return null;
        });

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(instagramChannel, (call) async {
          throw PlatformException(
            code: 'INSTAGRAM_NOT_INSTALLED',
            message: 'Instagram belum terpasang.',
          );
        });

    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathProviderChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(instagramChannel, null);
    });

    final result = await const DefaultStoryExportService().shareStory(
      Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]),
      fileName: 'solvzie-story-missing-ig',
    );

    // On unit test VM without share_plus native plugin, falls back cleanly with
    // "Instagram belum terpasang".
    expect(result.success, isFalse);
    expect(result.message, 'Instagram belum terpasang');
  });

  testWidgets(
    'StoryMessageBubble with SongRequestData renders semi-transparent song card and exports 1080x1920 PNG',
    (tester) async {
      final boundaryKey = GlobalKey();
      const song = SongRequestData(
        title: 'Lagu Contoh',
        artist: 'Artis Contoh',
        youtubeMusicUrl: 'https://music.youtube.com/watch?v=E7kHvjvU6JY',
      );

      // 1. Plain bubble without songRequest stays completely unchanged
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StoryMessageBubble(
              username: 'raka',
              messageText: 'pesan biasa tanpa lagu',
            ),
          ),
        ),
      );
      expect(find.text('Lagu buat kamu'), findsNothing);
      expect(find.byIcon(Icons.music_note_rounded), findsNothing);

      // 2. Song bubble renders inside StoryExportCanvas and exports 1080x1920 PNG
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: OverflowBox(
                minWidth: StoryExportCanvas.logicalWidth,
                maxWidth: StoryExportCanvas.logicalWidth,
                minHeight: StoryExportCanvas.logicalHeight,
                maxHeight: StoryExportCanvas.logicalHeight,
                child: RepaintBoundary(
                  key: boundaryKey,
                  child: const StoryExportCanvas(
                    backgroundType: BackgroundType.gradient,
                    gradientKey: GradientPreset.candySunset,
                    bubblePosition: BubblePosition.tengah,
                    child: StoryMessageBubble(
                      username: 'raka',
                      messageText: 'lagu ini ngingetin aku sama waktu class meeting kemarin',
                      songRequest: song,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lagu buat kamu'), findsOneWidget);
      expect(find.text('Lagu Contoh'), findsOneWidget);
      expect(find.text('Artis Contoh'), findsOneWidget);
      expect(find.byIcon(Icons.music_note_rounded), findsNWidgets(2));
      expect(find.textContaining('https://music.youtube.com'), findsNothing);
      expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
      expect(find.byIcon(Icons.pause_rounded), findsNothing);

      final pngBytes =
          await tester.runAsync(() async {
            return const DefaultStoryExportService().capturePreview(
              boundaryKey,
            );
          }) ??
          Uint8List(0);

      expect(pngBytes, isNotEmpty);
      final ui.Image decoded = await tester.runAsync(() async {
        return decodeImageFromList(pngBytes);
      }) as ui.Image;
      expect(decoded.width, 1080);
      expect(decoded.height, 1920);
      decoded.dispose();
    },
  );

  testWidgets(
    'StoryScreen passes songRequest to both Preview and export RepaintBoundary without overflow',
    (tester) async {
      final nglRepo = MockNglRepository.instance;
      nglRepo.resetToDefaults();
      final msgRepo = MockMessageRepository.empty();
      await msgRepo.addMessage(
        MessageItem(
          id: 'story-song-1',
          nglId: 'mock-1',
          nglName: 'fess kelas 12',
          text: 'lagu ini ngingetin aku sama waktu class meeting kemarin',
          songRequest: const SongRequestData(
            title: 'Hati-Hati di Jalan',
            artist: 'Tulus',
            youtubeMusicUrl: 'https://music.youtube.com/watch?v=E7kHvjvU6JY',
          ),
          createdAt: DateTime.now(),
        ),
      );

      for (final size in const [
        Size(360, 640),
        Size(390, 844),
        Size(430, 932),
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            home: StoryScreen(
              key: ValueKey(size),
              messageId: 'story-song-1',
              username: 'RahmaSantika',
              messageRepository: msgRepo,
              nglRepository: nglRepo,
              storyExportService: FakeStoryExportService(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Both offscreen export canvas AND visible PhonePreview render the song card
        expect(find.text('Lagu buat kamu'), findsNWidgets(2));
        expect(find.text('Hati-Hati di Jalan'), findsNWidgets(2));
        expect(find.text('Tulus'), findsNWidgets(2));
        expect(find.textContaining('https://music.youtube.com'), findsNothing);
        expect(find.text('Bagikan ke Instagram Story'), findsOneWidget);
        expect(find.text('Simpan'), findsOneWidget);
        expect(find.text('Sudah dipost'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'StoryScreen $size');
      }

      addTearDown(tester.view.reset);
    },
  );

  testWidgets(
    'StoryMessageBubble with SongRequestData renders semi-transparent song card and exports 1080x1920 PNG',
    (tester) async {
      final boundaryKey = GlobalKey();
      const song = SongRequestData(
        title: 'Lagu Contoh',
        artist: 'Artis Contoh',
        youtubeMusicUrl: 'https://music.youtube.com/watch?v=E7kHvjvU6JY',
      );

      // 1. Plain bubble without songRequest stays completely unchanged
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StoryMessageBubble(
              username: 'raka',
              messageText: 'pesan biasa tanpa lagu',
            ),
          ),
        ),
      );
      expect(find.text('Lagu buat kamu'), findsNothing);
      expect(find.byIcon(Icons.music_note_rounded), findsNothing);

      // 2. Song bubble renders inside StoryExportCanvas and exports 1080x1920 PNG
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: OverflowBox(
                minWidth: StoryExportCanvas.logicalWidth,
                maxWidth: StoryExportCanvas.logicalWidth,
                minHeight: StoryExportCanvas.logicalHeight,
                maxHeight: StoryExportCanvas.logicalHeight,
                child: RepaintBoundary(
                  key: boundaryKey,
                  child: const StoryExportCanvas(
                    backgroundType: BackgroundType.gradient,
                    gradientKey: GradientPreset.candySunset,
                    bubblePosition: BubblePosition.tengah,
                    child: StoryMessageBubble(
                      username: 'raka',
                      messageText: 'lagu ini ngingetin aku sama waktu class meeting kemarin',
                      songRequest: song,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lagu buat kamu'), findsOneWidget);
      expect(find.text('Lagu Contoh'), findsOneWidget);
      expect(find.text('Artis Contoh'), findsOneWidget);
      expect(find.byIcon(Icons.music_note_rounded), findsNWidgets(2));
      expect(find.textContaining('https://music.youtube.com'), findsNothing);
      expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
      expect(find.byIcon(Icons.pause_rounded), findsNothing);

      // Verify DesignMobileNew MessageBubble tokens: ink text, 5-line clamp
      final bodyText = tester.widget<Text>(
        find.text('lagu ini ngingetin aku sama waktu class meeting kemarin'),
      );
      expect(bodyText.style?.color, const Color(0xFF1E1B3A));
      expect(bodyText.maxLines, 5);
      expect(bodyText.overflow, TextOverflow.ellipsis);

      final pngBytes =
          await tester.runAsync(() async {
            return const DefaultStoryExportService().capturePreview(
              boundaryKey,
            );
          }) ??
          Uint8List(0);

      expect(pngBytes, isNotEmpty);
      final ui.Image decoded = await tester.runAsync(() async {
        return decodeImageFromList(pngBytes);
      }) as ui.Image;
      expect(decoded.width, 1080);
      expect(decoded.height, 1920);
      decoded.dispose();
    },
  );

  testWidgets(
    'StoryScreen passes songRequest to both Preview and export RepaintBoundary without overflow',
    (tester) async {
      final nglRepo = MockNglRepository.instance;
      nglRepo.resetToDefaults();
      final msgRepo = MockMessageRepository.empty();
      await msgRepo.addMessage(
        MessageItem(
          id: 'story-song-1',
          nglId: 'mock-1',
          nglName: 'fess kelas 12',
          text: 'lagu ini ngingetin aku sama waktu class meeting kemarin',
          songRequest: const SongRequestData(
            title: 'Hati-Hati di Jalan',
            artist: 'Tulus',
            youtubeMusicUrl: 'https://music.youtube.com/watch?v=E7kHvjvU6JY',
          ),
          createdAt: DateTime.now(),
        ),
      );

      for (final size in const [
        Size(360, 640),
        Size(390, 844),
        Size(430, 932),
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            home: StoryScreen(
              key: ValueKey(size),
              messageId: 'story-song-1',
              username: 'RahmaSantika',
              messageRepository: msgRepo,
              nglRepository: nglRepo,
              storyExportService: FakeStoryExportService(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Both offscreen export canvas AND visible PhonePreview render the song card
        expect(find.text('Lagu buat kamu'), findsNWidgets(2));
        expect(find.text('Hati-Hati di Jalan'), findsNWidgets(2));
        expect(find.text('Tulus'), findsNWidgets(2));
        expect(find.textContaining('https://music.youtube.com'), findsNothing);
        expect(find.text('Bagikan ke Instagram Story'), findsOneWidget);
        expect(find.text('Simpan'), findsOneWidget);
        expect(find.text('Sudah dipost'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'StoryScreen $size');
      }

      addTearDown(tester.view.reset);
    },
  );
}
