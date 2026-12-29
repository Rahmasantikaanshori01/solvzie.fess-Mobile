import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/features/auth/login_screen.dart';
import 'package:mobile/features/home/home_screen.dart';
import 'package:mobile/features/inbox/repository/message_repository.dart';
import 'package:mobile/features/inbox/screens/inbox_screen.dart';
import 'package:mobile/features/inbox/services/story_export_service.dart';
import 'package:mobile/features/links/screens/links_screen.dart';
import 'package:mobile/features/moment/repository/moment_repository.dart';
import 'package:mobile/features/ngl_create/repository/ngl_repository.dart';
import 'package:mobile/features/ngl_create/screens/buat_ngl_screen.dart';
import 'package:mobile/features/ngl_create/services/image_picker_service.dart';
import 'package:mobile/features/ngl_create/state/ngl_create_controller.dart';
import 'package:mobile/features/premium/repository/membership_repository.dart';
import 'package:mobile/features/profile/repository/account_repository.dart';
import 'package:mobile/features/profile/screens/profile_screen.dart';
import 'package:mobile/features/profile/state/profile_notifier.dart';
import 'package:mobile/features/shell/widgets/app_bottom_nav.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Main application shell preserving state across the 4 primary tabs
/// (Beranda, Link, Inbox, Profil) via [IndexedStack].
class MainShell extends StatefulWidget {
  static const String routeName = '/main-shell';

  final String username;
  final NglRepository? repository;
  final MessageRepository? messageRepository;
  final AccountRepository? accountRepository;
  final MembershipRepository? membershipRepository;
  final MomentRepository? momentRepository;
  final SharedPreferences? preferences;
  final ImagePickerService? imagePickerService;
  final StoryExportService? storyExportService;
  final Future<Directory> Function()? documentsDirectoryProvider;
  final int initialTab;

  const MainShell({
    super.key,
    required this.username,
    this.repository,
    this.messageRepository,
    this.accountRepository,
    this.membershipRepository,
    this.momentRepository,
    this.preferences,
    this.imagePickerService,
    this.storyExportService,
    this.documentsDirectoryProvider,
    this.initialTab = 0,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  late int _currentIndex;
  late final PageController _pageController;
  int? _animatingTargetPage;

  NglRepository get _repository =>
      widget.repository ?? MockNglRepository.instance;

  MessageRepository get _messageRepository {
    if (widget.messageRepository != null) return widget.messageRepository!;
    final repo = _repository;
    if (repo is MockNglRepository) {
      return repo.defaultMessageRepository;
    }
    return MockMessageRepository.instance;
  }

  AccountRepository get _accountRepository =>
      widget.accountRepository ?? MockAccountRepository.instance;

  MomentRepository get _momentRepository =>
      widget.momentRepository ?? LocalMomentRepository.instance;

  String get _activeOwnerId {
    final acc = _accountRepository.account;
    if (acc.id.isNotEmpty) return acc.id;
    return _activeUsername;
  }

  String get _activeUsername {
    if (_accountRepository.isSignedIn &&
        _accountRepository.account.username.isNotEmpty) {
      return _accountRepository.account.username;
    }
    return widget.username;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _currentIndex = widget.initialTab.clamp(0, 3);
    _pageController = PageController(initialPage: _currentIndex);
    if (widget.accountRepository == null &&
        _accountRepository is MockAccountRepository) {
      (_accountRepository as MockAccountRepository).initFromLogin(
        widget.username,
      );
    }
    if (_accountRepository.isRemote) {
      _syncAllData();
    } else {
      _restorePersistedAvatar();
    }
    _momentRepository.bindAccount(_activeOwnerId);
  }

  @override
  void dispose() {
    _pageController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _accountRepository.isRemote) {
      _syncAllData();
    }
  }

  Future<void> _syncAllData() async {
    try {
      await Future.wait([
        _accountRepository.refreshProfile(),
        _messageRepository.refresh(),
        _repository.refresh(),
        if (widget.membershipRepository != null)
          widget.membershipRepository!.refreshMembership(),
      ]);
    } catch (_) {}
  }

  Future<void> _syncTab(int index) async {
    if (!_accountRepository.isRemote) return;
    try {
      switch (index) {
        case 0:
          await _syncAllData();
          break;
        case 1:
          await Future.wait([
            _repository.refresh(),
            _messageRepository.refresh(),
          ]);
          break;
        case 2:
          await _messageRepository.refresh();
          break;
        case 3:
          await _accountRepository.refreshProfile();
          break;
      }
    } catch (_) {}
  }

  Future<void> _restorePersistedAvatar() async {
    if (_accountRepository.isRemote) return;
    final prefs = widget.preferences ?? await SharedPreferences.getInstance();
    if (!mounted) return;
    final acc = _accountRepository.account;
    final key =
        '$kProfileAvatarPathPrefPrefix${acc.id.isNotEmpty ? acc.id : 'default'}';
    final storedPath = prefs.getString(key);
    if (storedPath == null || storedPath.isEmpty) return;
    if (!kIsWeb && !File(storedPath).existsSync()) {
      await prefs.remove(key);
      return;
    }
    if (acc.avatarPath != storedPath) {
      await _accountRepository.updateAvatar(avatarPath: storedPath);
    }
  }

  void _onPageChanged(int index) {
    if (_animatingTargetPage != null) {
      if (index == _animatingTargetPage) {
        _animatingTargetPage = null;
      }
      return;
    }
    if (_currentIndex != index) {
      setState(() => _currentIndex = index);
      _syncTab(index);
    }
  }

  void _selectTab(int index) {
    if (index < 0 || index > 3) return;
    if (_currentIndex != index) {
      setState(() => _currentIndex = index);
      if (_pageController.hasClients) {
        _animatingTargetPage = index;
        _pageController
            .animateToPage(
              index,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
            )
            .whenComplete(() {
              if (!mounted) return;
              if (_animatingTargetPage == index) {
                _animatingTargetPage = null;
              }
              final settledPage = _pageController.hasClients
                  ? _pageController.page?.round()
                  : null;
              if (_animatingTargetPage == null &&
                  settledPage != null &&
                  settledPage != _currentIndex) {
                setState(() => _currentIndex = settledPage);
                _syncTab(settledPage);
              }
            });
      }
      _syncTab(index);
    } else if (_accountRepository.isRemote) {
      _syncTab(index);
    }
  }

  Future<void> _openCreateNgl() async {
    final controller = NglCreateController(
      repository: _repository,
      imagePickerService:
          widget.imagePickerService ?? DefaultImagePickerService(),
      membershipRepository: widget.membershipRepository,
      username: _activeUsername,
    );

    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (context) => BuatNglScreen(controller: controller),
      ),
    );

    if (controller.isSaved && mounted) {
      setState(() => _currentIndex = 1);
      if (_pageController.hasClients) {
        _animatingTargetPage = null;
        _pageController.jumpToPage(1);
      }
    }
    controller.dispose();
  }

  void _handleLogout() {
    if (_accountRepository.isRemote) {
      _repository.clearSessionCache();
      _messageRepository.clearSessionCache();
    }
    widget.membershipRepository?.clearSessionCache();
    _momentRepository.clearSessionCache();
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (context, animation, secondaryAnimation) => _LoginWrapper(
          repository: widget.repository,
          messageRepository: widget.messageRepository,
          accountRepository: _accountRepository,
          membershipRepository: widget.membershipRepository,
          momentRepository: _momentRepository,
          preferences: widget.preferences,
          imagePickerService: widget.imagePickerService,
          storyExportService: widget.storyExportService,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final double compositionWidth = size.width > 430.0 ? 430.0 : size.width;

    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentIndex != 0) {
          _selectTab(0);
        }
      },
      child: Scaffold(
        backgroundColor: SplashColors.tealDeep,
        body: Stack(
          children: [
            ListenableBuilder(
              listenable: _accountRepository,
              builder: (context, _) {
                final username = _activeUsername;
                return PageView(
                  controller: _pageController,
                  physics: const ClampingScrollPhysics(),
                  onPageChanged: _onPageChanged,
                  children: [
                    HomeScreen(
                      username: username,
                      avatarPath: _accountRepository.account.avatarPath,
                      avatarUrl: _accountRepository.account.avatarUrl,
                      repository: _repository,
                      messageRepository: _messageRepository,
                      membershipRepository: widget.membershipRepository,
                      momentRepository: _momentRepository,
                      ownerId: _activeOwnerId,
                      showBottomNav: false,
                      onCreateNgl: _openCreateNgl,
                      onMomentSaved: () => _selectTab(1),
                      onOpenLinksTab: () => _selectTab(1),
                      onOpenProfileTab: () => _selectTab(3),
                    ),
                    LinksScreen(
                      repository: _repository,
                      messageRepository: _messageRepository,
                      momentRepository: _momentRepository,
                      membershipRepository: widget.membershipRepository,
                      imagePickerService: widget.imagePickerService,
                      username: username,
                      onCreateNgl: _openCreateNgl,
                    ),
                    InboxScreen(
                      username: username,
                      messageRepository: _messageRepository,
                      nglRepository: _repository,
                      storyExportService: widget.storyExportService,
                    ),
                    ProfileScreen(
                      username: username,
                      accountRepository: _accountRepository,
                      membershipRepository: widget.membershipRepository,
                      preferences: widget.preferences,
                      imagePickerService: widget.imagePickerService,
                      documentsDirectoryProvider:
                          widget.documentsDirectoryProvider,
                      onLogout: _handleLogout,
                    ),
                  ],
                );
              },
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Center(
                child: SizedBox(
                  width: compositionWidth,
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                      child: ListenableBuilder(
                        listenable: _messageRepository,
                        builder: (context, _) => AppBottomNav(
                          selected: _currentIndex,
                          unreadCount: _messageRepository.unreadCount,
                          onTap: _selectTab,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Private wrapper that re-instantiates LoginScreen after logout while keeping
/// the shared repository instances intact.
class _LoginWrapper extends StatelessWidget {
  final NglRepository? repository;
  final MessageRepository? messageRepository;
  final AccountRepository accountRepository;
  final MembershipRepository? membershipRepository;
  final MomentRepository? momentRepository;
  final SharedPreferences? preferences;
  final ImagePickerService? imagePickerService;
  final StoryExportService? storyExportService;

  const _LoginWrapper({
    this.repository,
    this.messageRepository,
    required this.accountRepository,
    this.membershipRepository,
    this.momentRepository,
    this.preferences,
    this.imagePickerService,
    this.storyExportService,
  });

  @override
  Widget build(BuildContext context) {
    return LoginScreen(
      accountRepository: accountRepository,
      onLoginSuccess: (username) {
        membershipRepository?.clearSessionCache();
        membershipRepository?.refreshMembership();
        momentRepository?.clearSessionCache();
        momentRepository?.bindAccount(
          accountRepository.account.id.isNotEmpty
              ? accountRepository.account.id
              : username,
        );
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            settings: const RouteSettings(name: MainShell.routeName),
            transitionDuration: const Duration(milliseconds: 300),
            pageBuilder: (context, animation, secondaryAnimation) => MainShell(
              username: username.isNotEmpty ? username : 'solvera',
              repository: repository,
              messageRepository: messageRepository,
              accountRepository: accountRepository,
              membershipRepository: membershipRepository,
              momentRepository: momentRepository,
              preferences: preferences,
              imagePickerService: imagePickerService,
              storyExportService: storyExportService,
            ),
            transitionsBuilder: (
              context,
              animation,
              secondaryAnimation,
              child,
            ) => FadeTransition(opacity: animation, child: child),
          ),
        );
      },
    );
  }
}
