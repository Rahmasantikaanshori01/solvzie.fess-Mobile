import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/inbox/screens/inbox_screen.dart';
import 'package:mobile/features/inbox/widgets/message_row_card.dart';
import 'package:mobile/features/links/screens/links_screen.dart';
import 'package:mobile/features/ngl_create/repository/ngl_repository.dart';
import 'package:mobile/features/profile/repository/account_repository.dart';
import 'package:mobile/features/profile/screens/profile_screen.dart';
import 'package:mobile/features/shell/main_shell.dart';
import 'package:mobile/features/shell/widgets/app_bottom_nav.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late MockNglRepository nglRepo;
  late MockAccountRepository accountRepo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    nglRepo = MockNglRepository.instance..resetToDefaults();
    nglRepo.defaultMessageRepository.resetToDefaults();
    accountRepo = MockAccountRepository.isolated(
      username: 'solvera',
      email: 'solvera@solvzie.fess',
      password: 'password123',
    );
  });

  Future<void> pumpShell(WidgetTester tester, {int initialTab = 0}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      MaterialApp(
        home: MainShell(
          username: 'solvera',
          repository: nglRepo,
          messageRepository: nglRepo.defaultMessageRepository,
          accountRepository: accountRepo,
          preferences: prefs,
          initialTab: initialTab,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> swipeLeft(WidgetTester tester, {double? y}) async {
    if (y != null) {
      await tester.flingFrom(
        Offset(320, y),
        const Offset(-280, 0),
        1000,
      );
    } else {
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    }
    await tester.pumpAndSettle();
  }

  Future<void> swipeRight(WidgetTester tester, {double? y}) async {
    if (y != null) {
      await tester.flingFrom(
        Offset(70, y),
        const Offset(280, 0),
        1000,
      );
    } else {
      await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
    }
    await tester.pumpAndSettle();
  }

  int currentPage(WidgetTester tester) {
    final pageView = tester.widget<PageView>(find.byType(PageView));
    return pageView.controller!.page!.round();
  }

  int selectedNav(WidgetTester tester) {
    return tester.widget<AppBottomNav>(find.byType(AppBottomNav)).selected;
  }

  group('MainShell horizontal swipe navigation', () {
    testWidgets(
      'Swiping left/right navigates sequentially and clamps at first and last tab',
      (tester) async {
        await pumpShell(tester);

        expect(currentPage(tester), 0);
        expect(selectedNav(tester), 0);

        // Edge clamp on tab 0: swiping right stays on Beranda.
        await swipeRight(tester);
        expect(currentPage(tester), 0);
        expect(selectedNav(tester), 0);

        // 0 -> 1 (Link)
        await swipeLeft(tester);
        expect(currentPage(tester), 1);
        expect(selectedNav(tester), 1);
        expect(find.byType(LinksScreen), findsOneWidget);

        // 1 -> 2 (Inbox)
        await swipeLeft(tester);
        expect(currentPage(tester), 2);
        expect(selectedNav(tester), 2);
        expect(find.byType(InboxScreen), findsOneWidget);

        // 2 -> 3 (Profil)
        await swipeLeft(tester);
        expect(currentPage(tester), 3);
        expect(selectedNav(tester), 3);
        expect(find.byType(ProfileScreen), findsOneWidget);

        // Edge clamp on tab 3: swiping left stays on Profil.
        await swipeLeft(tester);
        expect(currentPage(tester), 3);
        expect(selectedNav(tester), 3);

        // Swipe back right: 3 -> 2 -> 1 -> 0
        await swipeRight(tester);
        expect(currentPage(tester), 2);
        expect(selectedNav(tester), 2);

        await swipeRight(tester);
        expect(currentPage(tester), 1);
        expect(selectedNav(tester), 1);

        await swipeRight(tester);
        expect(currentPage(tester), 0);
        expect(selectedNav(tester), 0);
      },
    );

    testWidgets(
      'Tapping bottom nav animates PageView and syncs with subsequent swipes',
      (tester) async {
        await pumpShell(tester);

        // Tap Profil (tab 3) directly from Beranda (tab 0).
        await tester.tap(find.text('Profil'));
        await tester.pumpAndSettle();

        expect(currentPage(tester), 3);
        expect(selectedNav(tester), 3);
        expect(find.byType(ProfileScreen), findsOneWidget);

        // Swipe right from Profil moves cleanly to Inbox (tab 2).
        await swipeRight(tester);
        expect(currentPage(tester), 2);
        expect(selectedNav(tester), 2);

        // Tap Beranda (tab 0).
        await tester.tap(find.text('Beranda'));
        await tester.pumpAndSettle();

        expect(currentPage(tester), 0);
        expect(selectedNav(tester), 0);
      },
    );

    testWidgets(
      'Tab state is preserved when swiping away and back',
      (tester) async {
        await pumpShell(tester, initialTab: 2);

        // On Inbox tab: select "Belum dibaca" filter (shows 2 unread items).
        await tester.tap(find.text('Belum dibaca'));
        await tester.pump();
        expect(find.byType(MessageRowCard), findsNWidgets(2));

        // Swipe left to Profil and edit username draft inside Edit profil.
        await swipeLeft(tester);
        expect(selectedNav(tester), 3);
        await tester.ensureVisible(find.text('Edit profil'));
        await tester.tap(find.text('Edit profil'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextField, 'username kamu'),
          'draft_name',
        );
        await tester.pump();

        // Swipe back to Beranda, then return to Inbox and Profil.
        await swipeRight(tester, y: 180);
        await swipeRight(tester, y: 180);
        await swipeRight(tester, y: 180);
        expect(selectedNav(tester), 0);

        await tester.tap(find.text('Inbox'));
        await tester.pumpAndSettle();
        expect(find.byType(MessageRowCard), findsNWidgets(2));

        await swipeLeft(tester);
        await tester.pumpAndSettle();
        expect(find.text('draft_name'), findsOneWidget);
      },
    );

    testWidgets(
      'Back action from non-home tab returns to Beranda',
      (tester) async {
        await pumpShell(tester, initialTab: 2);
        expect(selectedNav(tester), 2);

        final NavigatorState navigator = tester.state(find.byType(Navigator));
        await navigator.maybePop();
        await tester.pumpAndSettle();

        expect(currentPage(tester), 0);
        expect(selectedNav(tester), 0);
      },
    );
  });
}
