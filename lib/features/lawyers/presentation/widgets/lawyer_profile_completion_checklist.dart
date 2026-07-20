import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/utils/lawyer_profile_completion.dart';

class LawyerProfileCompletionChecklist extends StatelessWidget {
  const LawyerProfileCompletionChecklist({
    super.key,
    required this.progress,
  });

  final LawyerProfileCompletionProgress progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(HomeLayout.premiumCardPadding),
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Profil tayyorgarligi',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: HomeColors.titleText,
                  ),
                ),
              ),
              Text(
                '${progress.percent}%',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: HomeColors.burgundy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress.percent / 100,
              minHeight: 8,
              backgroundColor: HomeColors.burgundy.withValues(alpha: 0.08),
              color: HomeColors.gold,
            ),
          ),
          const SizedBox(height: 14),
          ...progress.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(
                    item.isCompleted
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 18,
                    color: item.isCompleted
                        ? HomeColors.burgundy
                        : HomeColors.navInactive,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: item.isCompleted
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: item.isCompleted
                            ? HomeColors.titleText
                            : HomeColors.mutedText,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
