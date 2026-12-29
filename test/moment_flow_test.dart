import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/inbox/services/story_export_service.dart';
import 'package:mobile/features/links/screens/links_screen.dart';
import 'package:mobile/features/moment/models/moment_models.dart';
import 'package:mobile/features/moment/moment_create_screen.dart';
import 'package:mobile/features/moment/repository/moment_repository.dart';
import 'package:mobile/features/moment/screens/moment_inbox_screen.dart';
import 'package:mobile/features/moment/widgets/moment_card_canvas.dart';
import 'package:mobile/features/ngl_create/models/ngl_draft.dart';
import 'package:mobile/features/ngl_create/repository/ngl_repository.dart';
import 'package:mobile/features/inbox/repository/message_repository.dart';
import 'package:mobile/features/premium/widgets/premium_locked_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeStoryExportService implements StoryExportService {
  int captureCalls = 0;
  int shareCalls = 0;
  String? sharedFileName;
  String? sharedCaption;
  int saveCalls = 0;

  @override
  Future<Uint8List> capturePreview(GlobalKey boundaryKey) async {
    captureCalls++;
    return Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]);
  }

  @override
  Future<StoryExportResult> saveToGallery(
    Uint8List pngBytes, {
    required String fileName,
  }) async {
    saveCalls++;
    return const StoryExportResult(
      success: true,
      message: 'Story disimpan ke galeri.',
    );
  }

  @override
  Future<StoryExportResult> shareStory(
    Uint8List pngBytes, {
    required String fileName,
    String? caption,
  }) async {
    shareCalls++;
    sharedFileName = fileName;
    sharedCaption = caption;
    return const StoryExportResult(
      success: true,
      message: 'Membuka menu bagikan...',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Kartu Ucapan end-to-end flow', () {
    test(
      'persists per account, isolates accounts, and separates wishes per card',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        final repo = LocalMomentRepository(preferences: prefs);
        await repo.bindAccount('user_a');

        final card1 = MomentCardItem(
          id: 'card-1',
          ownerId: 'user_a',
          occasionIndex: 0,
          recipient: 'Raka',
          title: 'Selamat ulang tahun!',
          slug: 'raka-ultah',
          createdAt: DateTime(2026, 12, 28, 10, 0),
        );
        final card2 = MomentCardItem(
          id: 'card-2',
          ownerId: 'user_a',
          occasionIndex: 1,
          recipient: 'Dinda',
          title: 'Selamat lulus!',
          slug: 'dinda-lulus',
          createdAt: DateTime(2026, 12, 28, 10, 5),
        );
        await repo.createCard(card1);
        await repo.createCard(card2);

        expect((await repo.listCards()).length, 2);
        expect(await repo.checkSlugAvailable('raka-ultah'), isFalse);
        expect(await repo.checkSlugAvailable('baru-banget'), isTrue);

        await repo.addWish(
          'card-1',
          MomentWish(
            id: 'w1',
            momentId: 'card-1',
            text: 'Semoga semua mimpimu tercapai tahun ini!',
            createdAt: DateTime.now().subtract(const Duration(minutes: 8)),
          ),
        );
        await repo.addWish(
          'card-2',
          MomentWish(
            id: 'w2',
            momentId: 'card-2',
            sender: 'Alya',
            text: 'Selamat lulus Dinda!',
            createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
          ),
        );

        await repo.markRead('card-1', 'w1');
        expect((await repo.listWishes('card-1')).length, 1);

        // Re-create repository to simulate app restart
        final restarted = LocalMomentRepository(preferences: prefs);
        await restarted.bindAccount('user_a');
        expect(restarted.moments.length, 2);
        expect(restarted.findById('card-1')!.unreadWishCount, 0);
        expect(restarted.findById('card-2')!.unreadWishCount, 1);

        // Account isolation check
        restarted.clearSessionCache();
        await restarted.bindAccount('user_b');
        expect(restarted.moments, isEmpty);
      },
    );

    testWidgets(
      'LinksScreen opens MomentInboxScreen -> Detail -> Story export -> Archive',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storyService = _FakeStoryExportService();

        final nglRepo = MockNglRepository.empty();
        await nglRepo.addNgl(
          const NglItem(
            id: 'ngl-1',
            name: 'fess kelas 12',
            slug: 'fess-kelas-12',
            link: 'https://solvzie.fess/@fess-kelas-12',
          ),
        );
        final msgRepo = MockMessageRepository.empty();
        final momentRepo = LocalMomentRepository(preferences: prefs);
        await momentRepo.bindAccount('user_a');
        await momentRepo.createCard(
          MomentCardItem(
            id: 'card-ultah',
            ownerId: 'user_a',
            occasionIndex: 0,
            recipient: 'Raka',
            title: 'Selamat ulang tahun!',
            slug: 'raka-ultah',
            createdAt: DateTime.now(),
            wishes: [
              MomentWish(
                id: 'w1',
                momentId: 'card-ultah',
                text: 'Happy birthday Raka!',
                createdAt: DateTime.now().subtract(const Duration(minutes: 8)),
              ),
              MomentWish(
                id: 'w2',
                momentId: 'card-ultah',
                sender: 'Naya',
                text: 'Panjang umur dan sehat selalu!',
                isRead: true,
                createdAt: DateTime.now().subtract(const Duration(minutes: 20)),
              ),
            ],
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: LinksScreen(
                repository: nglRepo,
                messageRepository: msgRepo,
                momentRepository: momentRepo,
                username: 'user_a',
                onCreateNgl: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('fess kelas 12'), findsOneWidget);
        expect(find.text('Raka'), findsOneWidget);
        expect(find.text('2 ucapan · 1 belum dibaca'), findsOneWidget);
        expect(msgRepo.inboxMessageCount, 0);

        // Open MomentInboxScreen directly to inject fake StoryExportService
        await tester.pumpWidget(
          MaterialApp(
            home: MomentInboxScreen(
              momentId: 'card-ultah',
              repository: momentRepo,
              storyExportService: storyService,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('UCAPAN'), findsOneWidget);
        expect(find.text('Happy birthday Raka!'), findsOneWidget);

        // Switch to Belum dibaca filter
        await tester.tap(find.text('Belum dibaca'));
        await tester.pumpAndSettle();
        expect(find.text('Happy birthday Raka!'), findsOneWidget);
        expect(find.text('Panjang umur dan sehat selalu!'), findsNothing);

        // Open wish -> Detail renders MomentCardPreviewCanvas + Buat story
        await tester.tap(find.text('Happy birthday Raka!'));
        await tester.pumpAndSettle();
        expect(find.text('DETAIL UCAPAN'), findsOneWidget);
        expect(find.byType(MomentCardPreviewCanvas), findsOneWidget);
        expect(find.text('Buat story'), findsOneWidget);
        expect(momentRepo.findById('card-ultah')!.unreadWishCount, 0);

        // Enter Story screen & trigger share
        await tester.tap(find.text('Buat story'));
        await tester.pumpAndSettle();
        expect(find.text('STORY MOMEN'), findsOneWidget);

        await tester.tap(find.text('Bagikan ke Instagram Story'));
        await tester.pumpAndSettle();
        expect(storyService.captureCalls, 1);
        expect(storyService.shareCalls, 1);
        expect(storyService.sharedFileName, 'raka-ultah-story.png');

        // Back to detail & archive
        await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
        await tester.pumpAndSettle();
        expect(find.text('DETAIL UCAPAN'), findsOneWidget);
        await tester.tap(find.text('Arsipkan'));
        await tester.pumpAndSettle();
        expect(momentRepo.findById('card-ultah')!.activeWishCount, 1);
      },
    );

    testWidgets('requirePremium shows locked dialog for non-premium user', (
      tester,
    ) async {
      bool granted = false;
      bool viewedPremium = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => requirePremium(
                  context,
                  isPremium: false,
                  onGranted: () => granted = true,
                  onViewPremium: () => viewedPremium = true,
                ),
                child: const Text('Cek'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Cek'));
      await tester.pumpAndSettle();
      expect(granted, isFalse);
      expect(find.text('Fitur premium'), findsOneWidget);
      await tester.tap(find.text('Lihat Premium'));
      await tester.pumpAndSettle();
      expect(viewedPremium, isTrue);
    });

    testWidgets(
      'MomentCreateScreen saves card into MomentRepository with sample wishes and pops true',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final momentRepo = LocalMomentRepository(preferences: prefs);
        await momentRepo.bindAccount('user_a');
        bool? poppedResult;

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    poppedResult = await Navigator.of(context).push<bool>(
                      MaterialPageRoute<bool>(
                        builder: (_) => MomentCreateScreen(
                          momentRepository: momentRepo,
                          ownerId: 'user_a',
                        ),
                      ),
                    );
                  },
                  child: const Text('Buka'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'Raka');
        await tester.pump();
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Simpan Kartu'));
        await tester.pumpAndSettle();

        expect(poppedResult, isTrue);
        expect(momentRepo.moments.length, 1);
        expect(momentRepo.moments.first.recipient, 'Raka');
        expect(momentRepo.moments.first.slug, 'raka');
        expect(momentRepo.moments.first.wishes, isNotEmpty);
      },
    );
  });
}
