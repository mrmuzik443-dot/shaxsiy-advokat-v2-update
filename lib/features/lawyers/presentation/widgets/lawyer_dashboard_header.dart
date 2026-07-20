import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';

class LawyerDashboardHeader extends StatelessWidget {
  const LawyerDashboardHeader({
    super.key,
    required this.lawyerName,
    this.isLoading = false,
    this.unreadNotificationCount = 0,
    this.onNotificationTap,
  });

  final String lawyerName;
  final bool isLoading;
  final int unreadNotificationCount;
  final VoidCallback? onNotificationTap;

  String get _displayName {
    final trimmed = lawyerName.trim();
    if (trimmed.isEmpty) return trimmed;
    return trimmed[0].toUpperCase() + trimmed.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        HomeLayout.screenPadding,
        topInset + 10,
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
                const Text(
                  'Assalomu alaykum,',
                  style: TextStyle(
                    fontSize: 12,
                    color: HomeColors.subtitleText,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                if (isLoading)
                  const SizedBox(
                    height: 24,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SizedBox(
                        width: 18,
                        height: 18,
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
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: HomeColors.titleText,
                      height: 1.15,
                      fontFamily: 'Georgia',
                    ),
                  ),
                const SizedBox(height: 3),
                const Text(
                  'Advokat',
                  style: TextStyle(
                    fontSize: 12,
                    color: HomeColors.mutedText,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: onNotificationTap,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.only(top: 2, left: 4, bottom: 4),
              child: SizedBox(
                width: 28,
                height: 28,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Positioned(
                      left: 0,
                      top: 2,
                      child: Icon(
                        Icons.notifications_none_rounded,
                        color: HomeColors.burgundy,
                        size: 24,
                      ),
                    ),
                    Positioned(
                      top: 0,
                      right: 0,
                      child: unreadNotificationCount > 0
                          ? Container(
                              constraints: const BoxConstraints(
                                minWidth: 16,
                                minHeight: 16,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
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
                            )
                          : const SizedBox.shrink(),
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
