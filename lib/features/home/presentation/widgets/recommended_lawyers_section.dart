import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/features/home/presentation/widgets/recommended_lawyer_card.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/lawyer_status.dart';
import 'package:shaxsiy_advokat_v2/models/lawyer.dart';

class RecommendedLawyersSection extends StatelessWidget {
  const RecommendedLawyersSection({
    super.key,
    required this.lawyers,
    this.isLoading = false,
    this.onViewAll,
    this.onLawyerTap,
  });

  final List<Lawyer> lawyers;
  final bool isLoading;
  final VoidCallback? onViewAll;
  final ValueChanged<Lawyer>? onLawyerTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: HomeLayout.screenPadding),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Tavsiya etilgan advokatlar',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: HomeColors.titleText,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onViewAll,
                child: const Text(
                  'Barchasi',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.burgundy,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: HomeColors.burgundy,
                ),
              ),
            ),
          )
        else if (lawyers.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(
              horizontal: HomeLayout.screenPadding,
            ),
            child: Text(
              LawyerMessages.noApprovedLawyers,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: HomeColors.mutedText,
                height: 1.4,
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: HomeLayout.screenPadding),
            itemCount: lawyers.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final lawyer = lawyers[index];
              return RecommendedLawyerCard(
                lawyer: lawyer,
                onTap: onLawyerTap == null ? null : () => onLawyerTap!(lawyer),
              );
            },
          ),
      ],
    );
  }
}
