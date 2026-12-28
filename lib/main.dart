import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/network/api_client.dart';
import 'features/auth/login_screen.dart';
import 'features/inbox/repository/api_message_repository.dart';
import 'features/moment/repository/moment_repository.dart';
import 'features/ngl_create/repository/api_ngl_repository.dart';
import 'features/premium/repository/api_membership_repository.dart';
import 'features/profile/repository/api_account_repository.dart';
import 'features/shell/main_shell.dart';
import 'features/splash/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  late final ApiClient _apiClient;
  late final ApiAccountRepository _accountRepository;
  late final ApiMessageRepository _messageRepository;
  late final ApiNglRepository _nglRepository;
  late final ApiMembershipRepository _membershipRepository;
  late final LocalMomentRepository _momentRepository;
  late final Future<bool> _sessionFuture;

  @override
  void initState() {
    super.initState();
    _apiClient = ApiClient();
    _accountRepository = ApiAccountRepository(client: _apiClient);
    _messageRepository = ApiMessageRepository(client: _apiClient);
    _nglRepository = ApiNglRepository(
      client: _apiClient,
      messageRepository: _messageRepository,
    );
    _membershipRepository = ApiMembershipRepository(client: _apiClient);
    _momentRepository = LocalMomentRepository();

    _apiClient.onSessionExpired = () {
      _nglRepository.clearSessionCache();
      _messageRepository.clearSessionCache();
      _membershipRepository.clearSessionCache();
      _momentRepository.clearSessionCache();
      _accountRepository.clearLocalSession();
      if (!mounted) return;
      _navigatorKey.currentState?.pushAndRemoveUntil(
        _fadeRoute(builder: (_) => _buildLoginScreen()),
        (route) => false,
      );
    };

    _sessionFuture = _accountRepository.restoreSession().then((restored) async {
      if (restored) {
        await Future.wait([
          _membershipRepository.refreshMembership(),
          _momentRepository.bindAccount(
            _accountRepository.account.id.isNotEmpty
                ? _accountRepository.account.id
                : _accountRepository.account.username,
          ),
        ]);
      } else {
        _membershipRepository.clearSessionCache();
        _momentRepository.clearSessionCache();
      }
      return restored;
    });
  }

  @override
  void dispose() {
    _momentRepository.dispose();
    _membershipRepository.dispose();
    _nglRepository.dispose();
    _messageRepository.dispose();
    _accountRepository.dispose();
    super.dispose();
  }

  Widget _buildMainShell(String username) {
    return MainShell(
      username: username.isNotEmpty ? username : 'solvera',
      repository: _nglRepository,
      messageRepository: _messageRepository,
      accountRepository: _accountRepository,
      membershipRepository: _membershipRepository,
      momentRepository: _momentRepository,
    );
  }

  Widget _buildLoginScreen() {
    return LoginScreen(
      accountRepository: _accountRepository,
      onLoginSuccess: (username) {
        _membershipRepository.clearSessionCache();
        _membershipRepository.refreshMembership();
        _momentRepository.clearSessionCache();
        _momentRepository.bindAccount(
          _accountRepository.account.id.isNotEmpty
              ? _accountRepository.account.id
              : username,
        );
        _navigatorKey.currentState?.pushReplacement(
          PageRouteBuilder(
            settings: const RouteSettings(name: MainShell.routeName),
            transitionDuration: const Duration(milliseconds: 300),
            pageBuilder: (context, animation, secondaryAnimation) =>
                _buildMainShell(username),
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

  Route<void> _fadeRoute({required WidgetBuilder builder}) {
    return PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (context, animation, secondaryAnimation) => builder(context),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.95, end: 1.0).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        );
      },
    );
  }

  Future<void> _handleSplashFinished() async {
    final restored = await _sessionFuture;
    if (!mounted) return;
    final nav = _navigatorKey.currentState;
    if (nav == null) return;

    if (restored && _accountRepository.isSignedIn) {
      nav.pushReplacement(
        PageRouteBuilder(
          settings: const RouteSettings(name: MainShell.routeName),
          transitionDuration: const Duration(milliseconds: 350),
          pageBuilder: (context, animation, secondaryAnimation) =>
              _buildMainShell(_accountRepository.account.username),
          transitionsBuilder: (context, animation, secondaryAnimation, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
      return;
    }

    nav.pushReplacement(_fadeRoute(builder: (_) => _buildLoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Solvzie.fess',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF155E75)),
        useMaterial3: true,
      ),
      home: SplashScreen(onFinished: _handleSplashFinished),
    );
  }
}
