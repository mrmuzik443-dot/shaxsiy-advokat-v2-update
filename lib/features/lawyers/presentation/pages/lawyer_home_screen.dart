import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/navigation/app_exit.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/presentation/pages/ai_assistant_page.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/firestore_user_repository.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/pages/cabinet_page.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/firestore_lawyer_repository.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_profile.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyer_calendar_page.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyer_profile_wizard_page.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/utils/lawyer_profile_completion.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/lawyer_bottom_nav.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/lawyer_dashboard_body.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/lawyer_locked_feature_sheet.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyer_notifications_page.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyer_profile_page.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyer_profile_tab_page.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/presentation/pages/lawyer_all_requests_page.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/repositories/firestore_notification_repository.dart';

class LawyerHomeScreen extends StatefulWidget {
  const LawyerHomeScreen({super.key});

  @override
  State<LawyerHomeScreen> createState() => _LawyerHomeScreenState();
}

class _LawyerHomeScreenState extends State<LawyerHomeScreen> {
  final _userRepository = FirestoreUserRepository();
  final _lawyerRepository = FirestoreLawyerRepository();
  final _notificationRepository = FirestoreNotificationRepository();

  LawyerTab _currentTab = LawyerTab.home;

  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const LawyerNotificationsPage(),
      ),
    );
  }

  void _openAllRequests() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const LawyerAllRequestsPage(),
      ),
    );
  }

  void _openPublicProfile() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LawyerProfilePage(lawyerId: uid, selfView: true),
      ),
    );
  }

  Future<void> _openProfileWizard(LawyerProfile profile) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => LawyerProfileWizardPage(
          firstName: profile.firstName,
          lastName: profile.lastName,
          phone: profile.phone,
        ),
      ),
    );
  }

  void _showLockedFeatureSheet(LawyerProfile? profile) {
    if (profile == null) return;

    final isReady = LawyerProfileCompletion.isReadyForVerification(profile);
    LawyerLockedFeatureSheet.show(
      context,
      description: isReady
          ? 'Profilingiz tayyor. Admin tasdiqlaganidan so\'ng barcha '
              'imkoniyatlar ochiladi.'
          : 'Profilingizni kamida 80% to\'ldiring.',
      onCompleteProfile: () => _openProfileWizard(profile),
    );
  }

  void _onTabSelected(LawyerTab tab, {required bool isLimitedMode}) {
    if (isLimitedMode && tab != LawyerTab.home) {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      _lawyerRepository.getLawyerProfile(uid).then((profile) {
        if (!mounted) return;
        _showLockedFeatureSheet(profile);
      });
      return;
    }

    setState(() => _currentTab = tab);
  }

  String _statusLabel(LawyerProfile? profile) {
    if (profile == null) return 'Tekshiruv kutilmoqda';
    if (profile.isApproved) return 'Tasdiqlangan';
    if (LawyerProfileCompletion.isReadyForVerification(profile)) {
      return 'Admin tasdiqlashi kutilmoqda';
    }
    return 'Tekshiruv kutilmoqda';
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    // Lawyer Home is an application root: Android back must minimize the
    // app, never pop to a previous route and never re-navigate to Login.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) AppExit.minimizeApp();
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
        child: StreamBuilder(
          stream: uid == null ? null : _lawyerRepository.watchLawyerProfile(uid),
          builder: (context, lawyerSnapshot) {
            final lawyerProfile = lawyerSnapshot.data;
            final isLimitedMode =
                LawyerProfileCompletion.isLimitedMode(lawyerProfile);
            final showIncompleteAiCard =
                LawyerProfileCompletion.showIncompleteAiCard(lawyerProfile);
            final showIncompleteBanner = showIncompleteAiCard;
            final showPendingHero = showIncompleteAiCard;
            final completionProgress =
                LawyerProfileCompletion.calculate(lawyerProfile);

            return Scaffold(
              backgroundColor: HomeColors.background,
              body: ColoredBox(
                color: HomeColors.background,
                child: _buildBody(
                  lawyerProfile: lawyerProfile,
                  isLimitedMode: isLimitedMode,
                  showIncompleteAiCard: showIncompleteAiCard,
                  showIncompleteBanner: showIncompleteBanner,
                  showPendingHero: showPendingHero,
                  completionProgress: completionProgress,
                ),
              ),
              bottomNavigationBar: LawyerBottomNav(
                currentTab: _currentTab,
                onTabSelected: (tab) => _onTabSelected(
                  tab,
                  isLimitedMode: isLimitedMode,
                ),
              ),
            );
          },
        ),
      ),
      ),
    );
  }

  Widget _buildBody({
    required LawyerProfile? lawyerProfile,
    required bool isLimitedMode,
    required bool showIncompleteAiCard,
    required bool showIncompleteBanner,
    required bool showPendingHero,
    required LawyerProfileCompletionProgress completionProgress,
  }) {
    switch (_currentTab) {
      case LawyerTab.home:
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid == null) {
          return const Center(
            child: Text('Foydalanuvchi topilmadi.'),
          );
        }

        return StreamBuilder<int>(
          stream: _notificationRepository.watchUnreadCount(),
          builder: (context, unreadSnapshot) {
            final unreadCount = unreadSnapshot.data ?? 0;

            return StreamBuilder<String>(
              stream: _userRepository.watchUserFirstName(),
              builder: (context, nameSnapshot) {
                final isNameLoading =
                    nameSnapshot.connectionState == ConnectionState.waiting;
                final lawyerName = isNameLoading
                    ? ''
                    : (lawyerProfile?.fullName.trim().isNotEmpty == true
                        ? lawyerProfile!.fullName
                        : (nameSnapshot.data ?? 'Advokat'));

                return LawyerDashboardBody(
                  lawyerName: lawyerName,
                  lawyerId: uid,
                  lawyerProfile: lawyerProfile,
                  isLawyerNameLoading: isNameLoading,
                  unreadNotificationCount: unreadCount,
                  isLimitedMode: isLimitedMode,
                  showIncompleteAiCard: showIncompleteAiCard,
                  showIncompleteBanner: showIncompleteBanner,
                  showPendingHero: showPendingHero,
                  completionProgress: completionProgress,
                  statusLabel: _statusLabel(lawyerProfile),
                  onCompleteProfileTap: lawyerProfile == null
                      ? null
                      : () => _openProfileWizard(lawyerProfile),
                  onLockedFeatureTap: lawyerProfile == null
                      ? null
                      : () => _showLockedFeatureSheet(lawyerProfile),
                  onNotificationTap: _openNotifications,
                  onAiChatTap: () {
                    if (isLimitedMode) {
                      _showLockedFeatureSheet(lawyerProfile);
                      return;
                    }
                    setState(() => _currentTab = LawyerTab.ai);
                  },
                  onViewAllAgendaTap: () {
                    if (isLimitedMode) {
                      _showLockedFeatureSheet(lawyerProfile);
                      return;
                    }
                    setState(() => _currentTab = LawyerTab.calendar);
                  },
                  onViewProfileTap: _openPublicProfile,
                  onViewAllRequestsTap: _openAllRequests,
                  onActiveCasesTap: () =>
                      setState(() => _currentTab = LawyerTab.cabinet),
                  onNewRequestsTap: _openAllRequests,
                  onTodayPlansTap: () =>
                      setState(() => _currentTab = LawyerTab.calendar),
                  onIncomeTap: () =>
                      setState(() => _currentTab = LawyerTab.cabinet),
                );
              },
            );
          },
        );
      case LawyerTab.cabinet:
        return const CabinetPage();
      case LawyerTab.ai:
        return AiAssistantPage(
          onBack: () => setState(() => _currentTab = LawyerTab.home),
        );
      case LawyerTab.calendar:
        return const LawyerCalendarPage();
      case LawyerTab.profile:
        return LawyerProfileTabPage(
          onBack: () => setState(() => _currentTab = LawyerTab.home),
        );
    }
  }
}
