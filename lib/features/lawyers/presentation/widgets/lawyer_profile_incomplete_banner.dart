import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';

class LawyerProfileIncompleteBanner extends StatelessWidget {
  const LawyerProfileIncompleteBanner({
    super.key,
    required this.onCompleteProfileTap,
  });

  final VoidCallback onCompleteProfileTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(HomeLayout.premiumCardPadding),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            HomeColors.burgundy,
            HomeColors.burgundy.withValues(alpha: 0.92),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(HomeLayout.aiCardRadius),
        boxShadow: [
          BoxShadow(
            color: HomeColors.burgundy.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Profilingiz hali yakunlanmagan',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Platformadan foydalanishni boshlash uchun advokat '
            'ma\'lumotlarini to\'ldiring.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.center,
            child: SizedBox(
              height: HomeLayout.aiButtonHeight,
              child: ElevatedButton(
                onPressed: onCompleteProfileTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: HomeColors.gold,
                  foregroundColor: HomeColors.burgundy,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Ma\'lumotlarni to\'ldirish',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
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
