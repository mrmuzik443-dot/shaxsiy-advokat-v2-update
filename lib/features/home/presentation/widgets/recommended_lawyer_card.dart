import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/models/lawyer.dart';

class RecommendedLawyerCard extends StatelessWidget {
  const RecommendedLawyerCard({
    super.key,
    required this.lawyer,
    this.onTap,
  });

  final Lawyer lawyer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomeColors.cardSurface,
      borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
      elevation: 0.5,
      shadowColor: Colors.black.withValues(alpha: 0.05),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
        child: Padding(
          padding: const EdgeInsets.all(HomeLayout.lawyerCardPadding),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: HomeLayout.lawyerAvatarSize,
                height: HomeLayout.lawyerAvatarSize,
                decoration: const BoxDecoration(
                  color: HomeColors.avatarBackground,
                  shape: BoxShape.circle,
                ),
                clipBehavior: Clip.antiAlias,
                child: lawyer.hasPhoto
                    ? Image.network(
                        lawyer.photoUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => const Icon(
                          Icons.person_rounded,
                          color: HomeColors.burgundy,
                          size: 26,
                        ),
                      )
                    : const Icon(
                        Icons.person_rounded,
                        color: HomeColors.burgundy,
                        size: 26,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 4,
                            runSpacing: 2,
                            children: [
                              Text(
                                lawyer.fullName,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: HomeColors.titleText,
                                  height: 1.2,
                                ),
                              ),
                              if (lawyer.isVerified)
                                const Icon(
                                  Icons.verified_rounded,
                                  color: HomeColors.gold,
                                  size: 14,
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          lawyer.formattedPrice,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: HomeColors.burgundy,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      lawyer.specialization,
                      style: const TextStyle(
                        fontSize: 11,
                        color: HomeColors.mutedText,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: HomeColors.gold,
                          size: 14,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          lawyer.ratingLabel,
                          style: const TextStyle(
                            fontSize: 11,
                            color: HomeColors.mutedText,
                            height: 1.2,
                          ),
                        ),
                        if (lawyer.showReviewCount)
                          Text(
                            ' (${lawyer.reviewCount})',
                            style: const TextStyle(
                              fontSize: 11,
                              color: HomeColors.mutedText,
                              height: 1.2,
                            ),
                          ),
                        Text(
                          ' · ${lawyer.experienceYears} yil tajriba',
                          style: const TextStyle(
                            fontSize: 11,
                            color: HomeColors.mutedText,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
