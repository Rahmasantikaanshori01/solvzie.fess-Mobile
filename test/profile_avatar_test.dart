import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile/features/ngl_create/repository/ngl_repository.dart';
import 'package:mobile/features/ngl_create/services/image_picker_service.dart';
import 'package:mobile/features/profile/repository/account_repository.dart';
import 'package:mobile/features/profile/screens/profile_screen.dart';
import 'package:mobile/features/shell/main_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 1x1 PNG bytes for testing avatar display and file persistence.
final Uint8List _kTestPngBytes = Uint8List.fromList(<int>[
  137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 1, 0,
  0, 0, 1, 8, 6, 0, 0, 0, 31, 21, 196, 137, 0, 0, 0, 13, 73, 68, 65, 84, 120,
  156, 99, 248, 207, 192, 80, 15, 0, 4, 133, 1, 128, 132, 169, 140, 21, 0, 0,
  0, 0, 73, 69, 78, 68, 174, 66, 96, 130,
]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory docsDir;
  late MockAccountRepository accountRepo;
  late MockNglRepository nglRepo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    docsDir = await Directory.systemTemp.createTemp('solvzie_avatar_test');
    const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (call) async {
      if (call.method == 'getApplicationDocumentsDirectory') {
        return docsDir.path;
      }
      return null;
    });

    accountRepo = MockAccountRepository.isolated(
      username: 'jihan',
      email: 'jihan@solvzie.fess',
      password: 'pass123',
    );
    nglRepo = MockNglRepository.instance..resetToDefaults();
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      null,
    );
    if (docsDir.existsSync()) {
      try {
        await docsDir.delete(recursive: true);
      } catch (_) {}
    }
  });

  testWidgets(
      'Profile avatar: gallery, camera, persistence, Home sync, and remove',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final prefs = await SharedPreferences.getInstance();
    // Point ProfileNotifier / tests to temp docsDir via path_provider_platform_interface
    // Actually we can test ProfileNotifier directly with documentsDirectoryProvider
    // AND test MainShell/ProfileScreen with real path_provider (which resolves on Windows)!
    final fakePicker = FakeImagePickerService(
      nextProfileResult: PickedTemplateImage(
        id: 'avatar-1',
        bytes: _kTestPngBytes,
        name: 'avatar.jpg',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: MainShell(
          username: 'jihan',
          repository: nglRepo,
          accountRepository: accountRepo,
          preferences: prefs,
          imagePickerService: fakePicker,
          documentsDirectoryProvider: () async => docsDir,
          initialTab: 3,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Initially shows 'J' and no 'Hapus foto' in sheet
    expect(find.text('J'), findsWidgets);
    await tester.tap(find.bySemanticsLabel('Ubah foto profil'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih dari galeri'), findsOneWidget);
    expect(find.text('Ambil foto'), findsOneWidget);
    expect(find.text('Hapus foto'), findsNothing);

    // Pick from gallery
    await tester.tap(find.text('Pilih dari galeri'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();

    expect(fakePicker.profilePickCallCount, 1);
    expect(fakePicker.lastProfileSource, ImageSource.gallery);
    expect(accountRepo.account.avatarPath, isNotNull);
    expect(File(accountRepo.account.avatarPath!).existsSync(), isTrue);
    expect(find.text('Foto profil diperbarui'), findsOneWidget);

    // Switch to Beranda tab -> HomeScreen also renders the saved photo
    await tester.tap(find.text('Beranda'));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsWidgets);

    // Simulate app restart with fresh repository instance + same SharedPreferences
    final restartedRepo = MockAccountRepository.isolated(
      username: 'jihan',
      email: 'jihan@solvzie.fess',
      password: 'pass123',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp(
        home: ProfileScreen(
          username: 'jihan',
          accountRepository: restartedRepo,
          preferences: prefs,
          imagePickerService: fakePicker,
          documentsDirectoryProvider: () async => docsDir,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(restartedRepo.account.avatarPath, isNotNull);
    expect(find.byType(Image), findsOneWidget);

    // Open sheet again -> 'Hapus foto' is now visible, test camera option first
    await tester.tap(find.bySemanticsLabel('Ubah foto profil'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus foto'), findsOneWidget);
    await tester.tap(find.text('Ambil foto'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    expect(fakePicker.lastProfileSource, ImageSource.camera);

    // Remove photo -> returns to initial 'J'
    await tester.tap(find.bySemanticsLabel('Ubah foto profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus foto'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();

    expect(restartedRepo.account.avatarPath                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 , isNull);
    expect(find.text('J'), findsOneWidget);
    expect(find.text('Foto profil dihapus'), findsOneWidget);
  });

  testWidgets('Profile avatar handles cancel and permission/picker error cleanly',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final prefs = await SharedPreferences.getInstance();
    // Point ProfileNotifier / tests to temp docsDir via path_provider_platform_interface
    // Actually we can test ProfileNotifier directly with documentsDirectoryProvider
    // AND test MainShell/ProfileScreen with real path_provider (which resolves on Windows)!
    final fakePicker = FakeImagePickerService(nextProfileResult: null);

    await tester.pumpWidget(
      MaterialApp(
        home: ProfileScreen(
          username: 'jihan',
          accountRepository: accountRepo,
          preferences: prefs,
          imagePickerService: fakePicker,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Cancel -> no crash, no error toast, avatar stays 'J'
    await tester.tap(find.bySemanticsLabel('Ubah foto profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih dari galeri'));
    await tester.pumpAndSettle();
    expect(accountRepo.account.avatarPath, isNull);
    expect(find.text('Izin akses ditolak atau gagal memilih foto'), findsNothing);

    // Error -> shows error toast cleanly
    fakePicker.shouldThrow = true;
    await tester.tap(find.bySemanticsLabel('Ubah foto profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ambil foto'));
    await tester.pumpAndSettle();
    expect(find.text('Izin akses ditolak atau gagal memilih foto'), findsOneWidget);
  });
}
