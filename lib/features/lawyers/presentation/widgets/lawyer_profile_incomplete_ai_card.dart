import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';

class LawyerProfileIncompleteAiCard extends StatelessWidget {
  const LawyerProfileIncompleteAiCard({
    super.key,
    required this.onContinueTap,
  });

  final VoidCallback onContinueTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(HomeLayout.aiCardPadding),
      decoration: BoxDecoration(
        color: HomeColors.burgundy,
        borderRadius: BorderRadius.circular(HomeLayout.aiCardRadius),
        boxShadow: [
          BoxShadow(
            color: HomeColors.burgundy.withValues(alpha: 0.22),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: HomeLayout.aiIconSize,
                height: HomeLayout.aiIconSize,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.edit_note_rounded,
                  color: HomeColors.gold,
                  size: HomeLayout.aiIconGlyphSize,
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  'Cheklangan rejim',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Profilingizni yakunlang',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Administrator tekshiruviga yuborish uchun qolgan '
            'ma\'lumotlarni kiriting.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 12,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: SizedBox(
              height: HomeLayout.aiButtonHeight,
              child: OutlinedButton(
                onPressed: onContinueTap,
                style: OutlinedButton.styleFrom(
                  foregroundColor: HomeColors.gold,
                  padding: const EdgeInsets.symmetric(
                    horizontal: HomeLayout.aiButtonHorizontalPadding,
                  ),
                  minimumSize: const Size(0, HomeLayout.aiButtonHeight),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  side: const BorderSide(color: HomeColors.gold, width: 1),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(HomeLayout.buttonRadius),
                  ),
                ),
                child: const Text(
                  'Davom etish',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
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
