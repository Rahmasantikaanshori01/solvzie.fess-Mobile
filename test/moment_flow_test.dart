import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/inbox/repository/message_repository.dart';
import 'package:mobile/features/links/screens/links_screen.dart';
import 'package:mobile/features/moment/models/moment_models.dart';
import 'package:mobile/features/moment/moment_create_screen.dart';
import 'package:mobile/features/moment/repository/moment_repository.dart';
import 'package:mobile/features/moment/screens/moment_inbox_screen.dart';
import 'package:mobile/features/ngl_create/models/ngl_draft.dart';
import 'package:mobile/features/ngl_create/repository/ngl_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
        await repo.addMoment(card1);
        await repo.addMoment(card2);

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

        await repo.markWishRead('card-1', 'w1');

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
      'LinksScreen renders Kartu Ucapan and Menfess together and chevron opens MomentInboxScreen',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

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
        await momentRepo.addMoment(
          MomentCardItem(
            id: 'card-ultah',
            ownerId: 'user_a',
            occasionIndex: 0,
            recipient: 'Raka',
            title: 'Selamat ulang tahun!',
            slug: 'raka-ultah',
            createdAt: DateTime.now(),
          ),
        );
        await momentRepo.addWish(
          'card-ultah',
          MomentWish(
            id: 'w1',
            momentId: 'card-ultah',
            text: 'Happy birthday Raka!',
            createdAt: DateTime.now().subtract(const Duration(minutes: 8)),
          ),
        );
        await momentRepo.addWish(
          'card-ultah',
          MomentWish(
            id: 'w2',
            momentId: 'card-ultah',
            sender: 'Naya',
            text: 'Panjang umur dan sehat selalu!',
            isRead: true,
            createdAt: DateTime.now().subtract(const Duration(minutes: 20)),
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

        // Both types coexist in the same LinksScreen list
        expect(find.text('fess kelas 12'), findsOneWidget);
        expect(find.text('Raka'), findsOneWidget);
        expect(find.text('Ulang tahun'), findsOneWidget);
        expect(find.text('solvzie.fess/momen/raka-ultah'), findsOneWidget);
        expect(find.text('2 ucapan · 1 belum dibaca'), findsOneWidget);

        // Messages remain strictly separated from Menfess/Songfess Inbox
        expect(msgRepo.inboxMessageCount, 0);

        // Tap right chevron -> opens dedicated MomentInboxScreen
        await tester.tap(find.byTooltip('Lihat ucapan Raka'));
        await tester.pumpAndSettle();

        expect(find.byType(MomentInboxScreen), findsOneWidget);
        expect(find.text('UCAPAN'), findsOneWidget);
        expect(find.text('ULANG TAHUN'), findsOneWidget);
        expect(find.text('Happy birthday Raka!'), findsOneWidget);
        expect(find.text('Panjang umur dan sehat selalu!'), findsOneWidget);

        // Switch to Belum dibaca filter
        await tester.tap(find.text('Belum dibaca'));
        await tester.pumpAndSettle();
        expect(find.text('Happy birthday Raka!'), findsOneWidget);
        expect(find.text('Panjang umur dan sehat selalu!'), findsNothing);

        // Open wish -> marks it read persistently
        await tester.tap(find.text('Happy birthday Raka!'));
        await tester.pumpAndSettle();
        expect(find.text('DETAIL UCAPAN'), findsOneWidget);
        expect(momentRepo.findById('card-ultah')!.unreadWishCount, 0);

        // Go back -> Belum dibaca tab is now empty
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();
        expect(
          find.text('Tidak ada ucapan yang belum dibaca.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'MomentCreateScreen saves card into MomentRepository and pops true',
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
      },
    );
  });
}
