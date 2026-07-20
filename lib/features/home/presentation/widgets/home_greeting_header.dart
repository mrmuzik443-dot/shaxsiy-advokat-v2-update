import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/core/utils/greeting_helper.dart';

class HomeGreetingHeader extends StatelessWidget {
  const HomeGreetingHeader({
    super.key,
    required this.userName,
    this.isUserNameLoading = false,
    this.unreadNotificationCount = 0,
    this.onNotificationTap,
  });

  final String userName;
  final bool isUserNameLoading;
  final int unreadNotificationCount;
  final VoidCallback? onNotificationTap;

  String get _displayName {
    final trimmed = userName.trim();
    if (trimmed.isEmpty) return trimmed;
    return trimmed[0].toUpperCase() + trimmed.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        HomeLayout.screenPadding,
        topInset + HomeLayout.headerTopPadding,
        HomeLayout.screenPadding,
        0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  GreetingHelper.timeBasedGreeting(),
                  style: const TextStyle(
                    fontSize: 13,
                    color: HomeColors.subtitleText,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                if (isUserNameLoading)
                  const SizedBox(
                    height: 28,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: HomeColors.burgundy,
                        ),
                      ),
                    ),
                  )
                else
                  Text(
                    _displayName,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: HomeColors.titleText,
                      height: 1.15,
                    ),
                  ),
                const SizedBox(height: 4),
                const Text(
                  'Huquqiy masalalaringiz uchun ishonchli yordam.',
                  style: TextStyle(
                    fontSize: 12,
                    color: HomeColors.mutedText,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Material(
            color: HomeColors.cardSurface,
            shape: const CircleBorder(),
            elevation: 1,
            shadowColor: Colors.black.withValues(alpha: 0.06),
            child: InkWell(
              onTap: onNotificationTap,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: HomeLayout.notificationSize,
                height: HomeLayout.notificationSize,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    const Icon(
                      Icons.notifications_none_rounded,
                      color: HomeColors.burgundy,
                      size: 20,
                    ),
                    if (unreadNotificationCount > 0)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE53935),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            unreadNotificationCount > 99
                                ? '99+'
                                : '$unreadNotificationCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              height: 1,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
