import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_profile.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/utils/lawyer_profile_completion.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/lawyer_ai_assistant_card.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/lawyer_dashboard_header.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/lawyer_profile_card.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/lawyer_profile_completion_checklist.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/lawyer_profile_incomplete_ai_card.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/lawyer_profile_incomplete_banner.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/lawyer_quick_stats_section.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/lawyer_today_agenda_section.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/presentation/widgets/lawyer_incoming_requests_section.dart';

class LawyerDashboardBody extends StatelessWidget {
  const LawyerDashboardBody({
    super.key,
    required this.lawyerName,
    required this.lawyerId,
    this.lawyerProfile,
    this.isLawyerNameLoading = false,
    this.unreadNotificationCount = 0,
    this.isLimitedMode = false,
    this.showIncompleteAiCard = false,
    this.showIncompleteBanner = false,
    this.showPendingHero = false,
    this.completionProgress = const LawyerProfileCompletionProgress(
      items: [],
      percent: 0,
    ),
    this.statusLabel = 'Tekshiruv kutilmoqda',
    this.onCompleteProfileTap,
    this.onLockedFeatureTap,
    this.onNotificationTap,
    this.onAiChatTap,
    this.onViewAllAgendaTap,
    this.onViewProfileTap,
    this.onViewAllRequestsTap,
    this.onActiveCasesTap,
    this.onNewRequestsTap,
    this.onTodayPlansTap,
    this.onIncomeTap,
  });

  final String lawyerName;
  final String lawyerId;
  final LawyerProfile? lawyerProfile;
  final bool isLawyerNameLoading;
  final int unreadNotificationCount;
  final bool isLimitedMode;
  final bool showIncompleteAiCard;
  final bool showIncompleteBanner;
  final bool showPendingHero;
  final LawyerProfileCompletionProgress completionProgress;
  final String statusLabel;
  final VoidCallback? onCompleteProfileTap;
  final VoidCallback? onLockedFeatureTap;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onAiChatTap;
  final VoidCallback? onViewAllAgendaTap;
  final VoidCallback? onViewProfileTap;
  final VoidCallback? onViewAllRequestsTap;
  final VoidCallback? onActiveCasesTap;
  final VoidCallback? onNewRequestsTap;
  final VoidCallback? onTodayPlansTap;
  final VoidCallback? onIncomeTap;

  void _handleLockedTap(VoidCallback? action) {
    if (isLimitedMode) {
      onLockedFeatureTap?.call();
      return;
    }
    action?.call();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: HomeColors.background,
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: HomeLayout.scrollBottomPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LawyerDashboardHeader(
              lawyerName: lawyerName,
              isLoading: isLawyerNameLoading,
              unreadNotificationCount: unreadNotificationCount,
              onNotificationTap: () => _handleLockedTap(onNotificationTap),
            ),
            if (showIncompleteBanner) ...[
              const SizedBox(height: HomeLayout.cardSpacing),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: HomeLayout.screenPadding,
                ),
                child: LawyerProfileIncompleteBanner(
                  onCompleteProfileTap: onCompleteProfileTap ?? () {},
                ),
              ),
            ],
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: HomeLayout.screenPadding,
              ),
              child: LawyerProfileCard(
                lawyerName: lawyerName,
                lawyerProfile: lawyerProfile,
                isLoading: isLawyerNameLoading,
                isLimitedMode: showPendingHero,
                completionPercent: completionProgress.percent,
                statusLabel: statusLabel,
                onViewProfile: () => _handleLockedTap(onViewProfileTap),
              ),
            ),
            if (showIncompleteBanner) ...[
              const SizedBox(height: HomeLayout.sectionSpacing),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: HomeLayout.screenPadding,
                ),
                child: LawyerProfileCompletionChecklist(
                  progress: completionProgress,
                ),
              ),
            ],
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: HomeLayout.screenPadding,
              ),
              child: LawyerQuickStatsSection(
                isLocked: isLimitedMode,
                onLockedTap: onLockedFeatureTap,
                onActiveCasesTap: onActiveCasesTap,
                onNewRequestsTap: onNewRequestsTap,
                onTodayPlansTap: onTodayPlansTap,
                onIncomeTap: onIncomeTap,
              ),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: HomeLayout.screenPadding,
              ),
              child: LawyerIncomingRequestsSection(
                isLocked: isLimitedMode,
                onLockedTap: onLockedFeatureTap,
                onViewAllTap: () => _handleLockedTap(onViewAllRequestsTap),
              ),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: HomeLayout.screenPadding,
              ),
              child: LawyerTodayAgendaSection(
                lawyerId: lawyerId,
                isLocked: isLimitedMode,
                onLockedTap: onLockedFeatureTap,
                onViewAllTap: () => _handleLockedTap(onViewAllAgendaTap),
              ),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: HomeLayout.screenPadding,
              ),
              child: showIncompleteAiCard
                  ? LawyerProfileIncompleteAiCard(
                      onContinueTap: onCompleteProfileTap ?? () {},
                    )
                  : LawyerAiAssistantCard(
                      onStartChat: () => _handleLockedTap(onAiChatTap),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
