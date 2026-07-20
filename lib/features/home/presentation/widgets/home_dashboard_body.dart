import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/features/home/presentation/widgets/ai_legal_assistant_card.dart';
import 'package:shaxsiy_advokat_v2/features/home/presentation/widgets/home_greeting_header.dart';
import 'package:shaxsiy_advokat_v2/features/home/presentation/widgets/home_support_banner.dart';
import 'package:shaxsiy_advokat_v2/features/home/presentation/widgets/job_posting_card.dart';
import 'package:shaxsiy_advokat_v2/features/home/presentation/widgets/lawyers_discovery_card.dart';

class HomeDashboardBody extends StatelessWidget {
  const HomeDashboardBody({
    super.key,
    required this.userName,
    this.isUserNameLoading = false,
    this.unreadNotificationCount = 0,
    this.onNotificationTap,
    this.onAiChatTap,
    this.onPostJobTap,
    this.onBrowseLawyersTap,
    this.onSupportTap,
  });

  final String userName;
  final bool isUserNameLoading;
  final int unreadNotificationCount;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onAiChatTap;
  final VoidCallback? onPostJobTap;
  final VoidCallback? onBrowseLawyersTap;
  final VoidCallback? onSupportTap;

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
            HomeGreetingHeader(
              userName: userName,
              isUserNameLoading: isUserNameLoading,
              unreadNotificationCount: unreadNotificationCount,
              onNotificationTap: onNotificationTap,
            ),
            const SizedBox(height: HomeLayout.headerToContentSpacing),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: HomeLayout.screenPadding,
              ),
              child: AiLegalAssistantCard(onStartChat: onAiChatTap),
            ),
            const SizedBox(height: HomeLayout.cardSpacing),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: HomeLayout.screenPadding,
              ),
              child: JobPostingCard(onPostJob: onPostJobTap),
            ),
            const SizedBox(height: HomeLayout.cardSpacing),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: HomeLayout.screenPadding,
              ),
              child: LawyersDiscoveryCard(onBrowseLawyers: onBrowseLawyersTap),
            ),
            const SizedBox(height: HomeLayout.sectionSpacing),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: HomeLayout.screenPadding,
              ),
              child: HomeSupportBanner(onTap: onSupportTap ?? onAiChatTap),
            ),
          ],
        ),
      ),
    );
  }
}
