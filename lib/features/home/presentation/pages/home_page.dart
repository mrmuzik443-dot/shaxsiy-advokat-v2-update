import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/navigation/app_exit.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/presentation/pages/ai_assistant_page.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/firestore_user_repository.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/pages/cabinet_page.dart';
import 'package:shaxsiy_advokat_v2/features/guest/guest_auth_gate.dart';
import 'package:shaxsiy_advokat_v2/features/guest/guest_auth_helper.dart';
import 'package:shaxsiy_advokat_v2/features/home/presentation/widgets/home_bottom_nav.dart';
import 'package:shaxsiy_advokat_v2/features/home/presentation/widgets/home_dashboard_body.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/firestore_lawyer_repository.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyer_profile_page.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyers_page.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/presentation/pages/legal_request_wizard_page.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/repositories/firestore_notification_repository.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/presentation/pages/client_notifications_page.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/pages/profile_page.dart';
import 'package:shaxsiy_advokat_v2/models/lawyer.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.guestMode = false,
    this.initialTab,
    this.postAuthAction,
    this.postAuthLawyerId,
    this.postAuthLawyerName,
    this.postAuthLawyerPhotoUrl,
  });

  /// When true the user browses public content without signing in.
  final bool guestMode;

  /// Resume a specific bottom-nav tab after guest auth completes.
  final HomeTab? initialTab;

  /// Immediately open the protected flow the guest originally requested.
  final GuestPendingAction? postAuthAction;
  final String? postAuthLawyerId;
  final String? postAuthLawyerName;
  final String? postAuthLawyerPhotoUrl;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _userRepository = FirestoreUserRepository();
  final _lawyerRepository = FirestoreLawyerRepository();
  final _notificationRepository = FirestoreNotificationRepository();

  late HomeTab _currentTab;

  bool get _isGuest =>
      widget.guestMode || FirebaseAuth.instance.currentUser == null;

  @override
  void initState() {
    super.initState();
    _currentTab = widget.initialTab ?? HomeTab.home;

    final action = widget.postAuthAction;
    if (action != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _resumeAfterGuestAuth(action);
      });
    }
  }

  Future<void> _resumeAfterGuestAuth(GuestPendingAction action) async {
    if (!mounted || _isGuest) return;

    switch (action) {
      case GuestPendingAction.openCabinet:
        setState(() => _currentTab = HomeTab.cabinet);
      case GuestPendingAction.openProfileTab:
        setState(() => _currentTab = HomeTab.profile);
      case GuestPendingAction.openAiChat:
        setState(() => _currentTab = HomeTab.ai);
      case GuestPendingAction.postLegalRequest:
        await _openLegalRequestForm();
      case GuestPendingAction.openNotifications:
        _openNotifications();
      case GuestPendingAction.hireLawyer:
        final lawyerId = widget.postAuthLawyerId;
        if (lawyerId != null && lawyerId.isNotEmpty) {
          await _openHireWizard(
            lawyerId: lawyerId,
            lawyerName: widget.postAuthLawyerName ?? '',
            lawyerPhotoUrl: widget.postAuthLawyerPhotoUrl ?? '',
          );
        }
      case GuestPendingAction.saveFavorite:
        break;
    }
  }

  Future<void> _openHireWizard({
    required String lawyerId,
    required String lawyerName,
    required String lawyerPhotoUrl,
  }) async {
    final submitted = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => LegalRequestWizardPage(
          targetLawyerId: lawyerId,
          targetLawyerName: lawyerName,
          targetLawyerPhotoUrl: lawyerPhotoUrl,
        ),
      ),
    );
    if (submitted == true && mounted) {
      setState(() => _currentTab = HomeTab.cabinet);
    }
  }

  Future<void> _openLawyerProfile(Lawyer lawyer) async {
    final submitted = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => LawyerProfilePage(lawyerId: lawyer.id),
      ),
    );
    if (submitted == true && mounted) {
      setState(() => _currentTab = HomeTab.cabinet);
    }
  }

  Future<void> _openLegalRequestForm() async {
    if (_isGuest) {
      final ok = await GuestAuthHelper.requireAuth(
        context,
        GuestPendingAction.postLegalRequest,
      );
      if (!ok || !mounted) return;
    }

    final published = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => const LegalRequestWizardPage(),
      ),
    );
    if (published == true && mounted) {
      setState(() => _currentTab = HomeTab.cabinet);
    }
  }

  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ClientNotificationsPage(),
      ),
    );
  }

  Future<void> _onTabSelected(HomeTab tab) async {
    if (_isGuest) {
      switch (tab) {
        case HomeTab.home:
        case HomeTab.lawyers:
        case HomeTab.ai:
          // Guests may browse Home, Lawyers, and view the AI section.
          setState(() => _currentTab = tab);
          return;
        case HomeTab.cabinet:
          await GuestAuthHelper.requireAuth(
            context,
            GuestPendingAction.openCabinet,
          );
          return;
        case HomeTab.profile:
          await GuestAuthHelper.requireAuth(
            context,
            GuestPendingAction.openProfileTab,
          );
          return;
      }
    }

    setState(() => _currentTab = tab);
  }

  void _onAiChatTap() {
    // Guests may open/view the AI section; sending a message is gated inside
    // AiAssistantPage (requires auth).
    setState(() => _currentTab = HomeTab.ai);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_currentTab != HomeTab.home) {
          setState(() => _currentTab = HomeTab.home);
          return;
        }
        AppExit.minimizeApp();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: HomeColors.background,
          statusBarIconBrightness: Brightness.dark,
          systemNavigationBarColor: HomeColors.background,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Theme(
          data: ThemeData(
            useMaterial3: true,
            scaffoldBackgroundColor: HomeColors.background,
            colorScheme: ColorScheme.fromSeed(
              seedColor: HomeColors.burgundy,
              brightness: Brightness.light,
              surface: HomeColors.cardSurface,
            ),
          ),
          child: Scaffold(
            backgroundColor: HomeColors.background,
            body: ColoredBox(
              color: HomeColors.background,
              child: _buildBody(),
            ),
            bottomNavigationBar: HomeBottomNav(
              currentTab: _currentTab,
              onTabSelected: _onTabSelected,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (_currentTab) {
      case HomeTab.home:
        if (_isGuest) {
          return StreamBuilder<int>(
            stream: _notificationRepository.watchClientUnreadCount(),
            builder: (context, unreadSnapshot) {
              final unreadCount = unreadSnapshot.data ?? 0;

              return HomeDashboardBody(
                userName: 'Mehmon',
                isUserNameLoading: false,
                unreadNotificationCount: unreadCount,
                onNotificationTap: _openNotifications,
                onAiChatTap: _onAiChatTap,
                onPostJobTap: () => GuestAuthHelper.requireAuth(
                  context,
                  GuestPendingAction.postLegalRequest,
                ),
                onBrowseLawyersTap: () =>
                    setState(() => _currentTab = HomeTab.lawyers),
                onSupportTap: _onAiChatTap,
              );
            },
          );
        }

        return StreamBuilder<int>(
          stream: _notificationRepository.watchClientUnreadCount(),
          builder: (context, unreadSnapshot) {
            final unreadCount = unreadSnapshot.data ?? 0;

            return StreamBuilder<String>(
              stream: _userRepository.watchUserFirstName(),
              builder: (context, nameSnapshot) {
                final isNameLoading =
                    nameSnapshot.connectionState == ConnectionState.waiting;

                return HomeDashboardBody(
                  userName: isNameLoading
                      ? ''
                      : (nameSnapshot.data ?? 'Foydalanuvchi'),
                  isUserNameLoading: isNameLoading,
                  unreadNotificationCount: unreadCount,
                  onNotificationTap: _openNotifications,
                  onAiChatTap: _onAiChatTap,
                  onPostJobTap: _openLegalRequestForm,
                  onBrowseLawyersTap: () =>
                      setState(() => _currentTab = HomeTab.lawyers),
                  onSupportTap: _onAiChatTap,
                );
              },
            );
          },
        );
      case HomeTab.lawyers:
        return LawyersPage(
          repository: _lawyerRepository,
          onLawyerTap: _openLawyerProfile,
          onRequestSubmitted: () =>
              setState(() => _currentTab = HomeTab.cabinet),
        );
      case HomeTab.ai:
        return AiAssistantPage(
          onBack: () => setState(() => _currentTab = HomeTab.home),
        );
      case HomeTab.cabinet:
        return const CabinetPage();
      case HomeTab.profile:
        return const ProfilePage();
    }
  }
}
