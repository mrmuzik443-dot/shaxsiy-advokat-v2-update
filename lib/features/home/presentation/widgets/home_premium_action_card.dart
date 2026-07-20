import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';

class HomePremiumActionCard extends StatelessWidget {
  const HomePremiumActionCard({
    super.key,
    required this.title,
    required this.description,
    required this.buttonLabel,
    this.onPressed,
  });

  final String title;
  final String description;
  final String buttonLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: HomeLayout.premiumCardHeight,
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: HomeColors.titleText,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: HomeColors.mutedText.withValues(alpha: 0.95),
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: HomeLayout.premiumCardContentGap),
          Container(
            width: HomeLayout.premiumCardDividerWidth,
            height: HomeLayout.premiumCardDividerHeight,
            color: HomeColors.gold.withValues(alpha: 0.55),
          ),
          const SizedBox(width: HomeLayout.premiumCardContentGap),
          Material(
            color: HomeColors.burgundy,
            borderRadius: BorderRadius.circular(HomeLayout.buttonRadius),
            child: InkWell(
              onTap: onPressed,
              borderRadius: BorderRadius.circular(HomeLayout.buttonRadius),
              child: SizedBox(
                width: HomeLayout.jobButtonWidth,
                height: HomeLayout.jobButtonHeight,
                child: Center(
                  child: Text(
                    buttonLabel,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      height: 1.15,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
