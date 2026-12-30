import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/inbox/models/message_item.dart';
import 'package:mobile/features/inbox/repository/api_message_repository.dart';
import 'package:mobile/features/inbox/repository/message_repository.dart';
import 'package:mobile/features/inbox/screens/inbox_screen.dart';
import 'package:mobile/features/inbox/screens/pesan_screen.dart';
import 'package:mobile/features/inbox/widgets/song_request_widgets.dart';
import 'package:mobile/features/ngl_create/repository/ngl_repository.dart';

void main() {
  group('SongRequest parser & ApiMessageRepository.fromJson', () {
    test(
      'prefers structured song_request metadata and strips matching trailer',
      () {
        final item = ApiMessageRepository.fromJson({
          'id': 42,
          'ngl_id': 7,
          'ngl_name': 'fess kelas 12',
          'content': 'lagu ini ngingetin aku sama waktu class meeting kemarin\n\nRequest Lagu (YouTube Music): Hati-Hati di Jalan — Tulus\nhttps://music.youtube.com/watch?v=E7kHvjvU6JY',
          'song_request': {
            'title': 'Hati-Hati di Jalan',
            'artist': 'Tulus',
            'album': 'Manusia',
            'duration': '4:02',
            'video_id': 'E7kHvjvU6JY',
            'youtube_music_url':
                'https://music.youtube.com/watch?v=E7kHvjvU6JY',
          },
          'is_read': false,
          'is_archived': false,
          'created_at': '2026-12-30T06:00:00.000Z',
        });

        expect(
          item.text,
          'lagu ini ngingetin aku sama waktu class meeting kemarin',
        );
        expect(item.text, isNot(contains('https://music.youtube.com')));
        expect(item.songRequest, isNotNull);
        expect(item.songRequest!.title, 'Hati-Hati di Jalan');
        expect(item.songRequest!.artist, 'Tulus');
        expect(item.songRequest!.album, 'Manusia');
        expect(item.songRequest!.duration, '4:02');
        expect(item.songRequest!.chipLabel, 'Hati-Hati di Jalan - Tulus');
      },
    );

    test(
      'parses exact legacy YouTube Music trailer when structured field absent',
      () {
        final item = ApiMessageRepository.fromJson({
          'id': 43,
          'ngl_id': 7,
          'ngl_name': 'songfess malam',
          'text': 'buat kamu yang lagi capek\n\nRequest Lagu (YouTube Music): Part I — Intro — Band X\nhttps://music.youtube.com/watch?v=abc123_XYZ9',
          'is_read': true,
          'is_archived': false,
          'created_at': '2026-12-30T05:00:00.000Z',
        });

        expect(item.text, 'buat kamu yang lagi capek');
        expect(item.songRequest, isNotNull);
        expect(item.songRequest!.title, 'Part I — Intro');
        expect(item.songRequest!.artist, 'Band X');
        expect(item.songRequest!.videoId, 'abc123_XYZ9');
        expect(
          item.songRequest!.youtubeMusicUrl,
          'https://music.youtube.com/watch?v=abc123_XYZ9',
        );
      },
    );

    test('parses exact legacy YouTube trailer without artist', () {
      final item = ApiMessageRepository.fromJson({
        'id': 44,
        'ngl_id': 7,
        'ngl_name': 'songfess',
        'content': 'dengerin ya\n\nRequest Lagu (YouTube): Instrumen Hujan\nhttps://www.youtube.com/watch?v=dQw4w9WgXcQ',
        'is_read': false,
        'is_archived': false,
        'created_at': '2026-12-30T05:00:00.000Z',
      });

      expect(item.text, 'dengerin ya');
      expect(item.songRequest, isNotNull);
      expect(item.songRequest!.title, 'Instrumen Hujan');
      expect(item.songRequest!.artist, isEmpty);
      expect(item.songRequest!.chipLabel, 'Instrumen Hujan');
    });

    test('does not misclassify plain messages containing URLs or text resembling Request Lagu', () {
      final plainWithUrl = ApiMessageRepository.fromJson({
        'id': 45,
        'ngl_id': 7,
        'ngl_name': 'fess',
        'content': 'coba cek https://music.youtube.com/watch?v=E7kHvjvU6JY deh',
        'is_read': true,
        'created_at': '2026-12-30T05:00:00.000Z',
      });
      expect(plainWithUrl.songRequest, isNull);
      expect(
        plainWithUrl.text,
        'coba cek https://music.youtube.com/watch?v=E7kHvjvU6JY deh',
      );

      final plainWithMention = ApiMessageRepository.fromJson({
        'id': 46,
        'ngl_id': 7,
        'ngl_name': 'fess',
        'content': 'aku mau Request Lagu (YouTube Music): Lagu X dong!',
        'is_read': true,
        'created_at': '2026-12-30T05:00:00.000Z',
      });
      expect(plainWithMention.songRequest, isNull);

      final trailerNotAtEnd = ApiMessageRepository.fromJson({
        'id': 47,
        'ngl_id': 7,
        'ngl_name': 'fess',
        'content': 'hai\n\nRequest Lagu (YouTube Music): Lagu X — Artis Y\nhttps://music.youtube.com/watch?v=E7kHvjvU6JY\nini teks tambahan user',
        'is_read': true,
        'created_at': '2026-12-30T05:00:00.000Z',
      });
      expect(trailerNotAtEnd.songRequest, isNull);
    });
  });

  group('Inbox & PesanScreen Song Request UI', () {
    late MockNglRepository nglRepo;
    late MockMessageRepository msgRepo;

    setUp(() {
      nglRepo = MockNglRepository.instance;
      nglRepo.resetToDefaults();
      msgRepo = MockMessageRepository.empty();
    });

    testWidgets(
      'Inbox displays music badge, clean preview, and chip only for song messages',
      (tester) async {
        final now = DateTime.now();
        await msgRepo.addMessage(
          MessageItem(
            id: 'plain-unread',
            nglId: 'mock-1',
            nglName: 'fess kelas 12',
            text: 'pesan biasa yang disembunyikan saat belum dibaca',
            createdAt: now.subtract(const Duration(seconds: 30)),
            isRead: false,
          ),
        );
        await msgRepo.addMessage(
          MessageItem(
            id: 'song-unread',
            nglId: 'mock-1',
            nglName: 'fess kelas 12',
            text: 'lagu ini ngingetin aku sama waktu class meeting kemarin',
            songRequest: const SongRequestData(
              title: 'Lagu Contoh',
              artist: 'Artis Contoh',
              youtubeMusicUrl: 'https://music.youtube.com/watch?v=E7kHvjvU6JY',
            ),
            createdAt: now.subtract(const Duration(minutes: 12)),
            isRead: false,
          ),
        );
        await msgRepo.addMessage(
          MessageItem(
            id: 'song-read',
            nglId: 'mock-3',
            nglName: 'songfess malam',
            text: 'kapan bikin konten baru lagi?',
            songRequest: const SongRequestData(
              title: 'Evaluasi',
              artist: 'Hindia',
            ),
            createdAt: now.subtract(const Duration(days: 2)),
            isRead: true,
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: InboxScreen(
                username: 'solvera',
                messageRepository: msgRepo,
                nglRepository: nglRepo,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Plain unread message still hides body text
        expect(
          find.text('pesan biasa yang disembunyikan saat belum dibaca'),
          findsNothing,
        );

        // Song messages display clean preview, envelope music mark, and chip
        expect(find.byType(SongEnvelopeMark), findsNWidgets(2));
        expect(find.byType(SongRequestChip), findsNWidgets(2));
        expect(find.text('Lagu Contoh - Artis Contoh'), findsOneWidget);
        expect(find.text('Evaluasi - Hindia'), findsOneWidget);
        expect(find.textContaining('https://music.youtube.com'), findsNothing);
      },
    );

    testWidgets(
      'PesanScreen renders separate SongRequestCard without raw URL or playback buttons',
      (tester) async {
        final message = ApiMessageRepository.fromJson({
          'id': 'msg-song-detail',
          'ngl_id': 'mock-1',
          'ngl_name': 'fess kelas 12',
          'content': 'lagu ini ngingetin aku sama waktu class meeting kemarin\n\nRequest Lagu (YouTube Music): Lagu Contoh — Artis Contoh\nhttps://music.youtube.com/watch?v=E7kHvjvU6JY',
          'is_read': false,
          'is_archived': false,
          'created_at': DateTime.now()
              .subtract(const Duration(minutes: 12))
              .toIso8601String(),
        });
        await msgRepo.addMessage(message);

        for (final size in const [
          Size(360, 640),
          Size(390, 844),
          Size(430, 932),
        ]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            MaterialApp(
              home: PesanScreen(
                key: ValueKey(size),
                messageId: 'msg-song-detail',
                username: 'solvera',
                messageRepository: msgRepo,
                nglRepository: nglRepo,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.text(
              'lagu ini ngingetin aku sama waktu class meeting kemarin',
            ),
            findsOneWidget,
          );
          expect(find.byType(SongRequestCard), findsOneWidget);
          expect(find.text('Lagu buat kamu'), findsOneWidget);
          expect(find.text('Lagu Contoh'), findsOneWidget);
          expect(find.text('Artis Contoh'), findsOneWidget);
          expect(
            find.textContaining('https://music.youtube.com'),
            findsNothing,
          );
          expect(
            find.textContaining('Request Lagu (YouTube Music)'),
            findsNothing,
          );
          expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
          expect(find.byIcon(Icons.pause_rounded), findsNothing);
          expect(tester.takeException(), isNull, reason: 'PesanScreen $size');
        }
        addTearDown(tester.view.reset);
      },
    );

    testWidgets(
      'PesanScreen and Inbox handle very long song titles without overflow at 360px',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final longMsg = MessageItem(
          id: 'long-song',
          nglId: 'mock-1',
          nglName: 'fess kelas 12',
          text: 'dengerin lagu yang judulnya panjang banget ini ya',
          songRequest: const SongRequestData(
            title: 'Judul Lagu Sangat Panjang Sekali Supaya Tidak Pernah Overflow Di Layar Kecil',
            artist: 'Nama Artis Panjang Banget Feat Kolaborator Lainnya',
          ),
          createdAt: DateTime.now(),
          isRead: false,
        );
        await msgRepo.addMessage(longMsg);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: InboxScreen(
                username: 'solvera',
                messageRepository: msgRepo,
                nglRepository: nglRepo,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          MaterialApp(
            home: PesanScreen(
              messageId: 'long-song',
              username: 'solvera',
              messageRepository: msgRepo,
              nglRepository: nglRepo,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
