import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/features/app_update/data/services/force_update_service.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_flow_logger.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_repository.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/models/user_document.dart';
import 'package:shaxsiy_advokat_v2/features/auth/presentation/navigation/post_auth_navigation.dart';
import 'package:shaxsiy_advokat_v2/features/home/presentation/pages/home_page.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/repositories/firestore_notification_repository.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  static const Color _backgroundColor = Color(0xFF5B0F1D);
  static const Color _goldColor = Color(0xFFD4A843);
  static const Color _logoCircleColor = Color(0xFF6E1525);

  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;

  final _authRepository = AuthRepository();
  final _postAuthNavigation = PostAuthNavigation();
  final _forceUpdateService = ForceUpdateService();
  final _notificationRepository = FirestoreNotificationRepository();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn,
    );

    _scaleAnimation = Tween<double>(begin: 0.75, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
      ),
    );

    _controller.forward();
    _navigateAfterSplash();
  }

  Future<void> _navigateAfterSplash() async {
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) {
      AuthFlowLogger.logDecision(
        'splash.navigate',
        allowed: false,
        reason: 'SplashPage not mounted',
      );
      return;
    }

    final currentUser = await _resolveAuthUser();
    UserDocument? userDoc;
    if (currentUser != null) {
      userDoc = await _authRepository.getCurrentUserDocument();
      if (!mounted) return;
    }

    final phone = _resolvePhone(
      authPhone: currentUser?.phoneNumber,
      profilePhone: userDoc?.phone,
    );
    debugPrint('FORCE_UPDATE: splash resolvedPhone=$phone');

    // Update check only syncs the notification badge; navigation always continues.
    debugPrint('FORCE_UPDATE: splash calling evaluate()');
    final updateDecision = await _forceUpdateService.evaluate(
      authenticatedPhone: phone,
    );
    if (!mounted) return;
    debugPrint(
      'FORCE_UPDATE: splash evaluate returned '
      'mustUpdate=${updateDecision.mustUpdate} '
      'configNull=${updateDecision.config == null} '
      'installedVersion=${updateDecision.installedVersion}',
    );
    final updateConfig = updateDecision.config;
    if (updateConfig != null) {
      await _notificationRepository.syncAppUpdateNotification(
        shouldNotify: updateDecision.mustUpdate,
        latestVersion: updateConfig.latestVersion,
        downloadUrl: updateConfig.downloadUrl,
        role: userDoc?.role ?? '',
      );
      if (!mounted) return;
    }

    AuthFlowLogger.logCurrentUser('splash.beforeRoute');
    if (currentUser == null) {
      AuthFlowLogger.log('splash -> pushReplacement HomePage(guestMode: true)');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(
          builder: (_) => const HomePage(guestMode: true),
        ),
      );
      return;
    }

    AuthFlowLogger.log('splash -> session restore via PostAuthNavigation');
    await _postAuthNavigation.navigate(
      context,
      user: userDoc,
      skipForceUpdate: true,
    );
  }

  /// Ensures Auth persistence has restored before reading phone.
  Future<User?> _resolveAuthUser() async {
    final existing = FirebaseAuth.instance.currentUser;
    if (existing != null) return existing;
    try {
      return await FirebaseAuth.instance
          .authStateChanges()
          .first
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      return FirebaseAuth.instance.currentUser;
    }
  }

  /// Auth uses E.164; Firestore profiles store 9-digit local — both normalize OK.
  String? _resolvePhone({String? authPhone, String? profilePhone}) {
    final auth = authPhone?.trim() ?? '';
    if (auth.isNotEmpty) return auth;
    final profile = profilePhone?.trim() ?? '';
    if (profile.isNotEmpty) return profile;
    return null;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: child,
              ),
            );
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: _logoCircleColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.gavel_rounded,
                  size: 56,
                  color: _goldColor,
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'SHAXSIY ADVOKAT',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Premium Law Firm & Legal Tech',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _goldColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
