import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';

class LawyerLockedFeatureSheet {
  static Future<void> show(
    BuildContext context, {
    required VoidCallback onCompleteProfile,
    String description =
        'Platformadan to\'liq foydalanish uchun avval advokat '
            'profilingizni to\'ldiring.',
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            MediaQuery.paddingOf(context).bottom + 16,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: HomeColors.cardSurface,
              borderRadius: BorderRadius.circular(HomeLayout.aiCardRadius),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 24,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: HomeColors.navInactive.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: HomeColors.burgundy.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock_outline_rounded,
                      color: HomeColors.burgundy,
                      size: 26,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Profilingiz hali tayyor emas',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: HomeColors.titleText,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    description,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: HomeColors.subtitleText,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: HomeLayout.aiButtonHeight + 6,
                    child: FilledButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        onCompleteProfile();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: HomeColors.burgundy,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(HomeLayout.buttonRadius),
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
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: HomeLayout.aiButtonHeight + 6,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        foregroundColor: HomeColors.subtitleText,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(HomeLayout.buttonRadius),
                        ),
                      ),
                      child: const Text(
                        'Keyinroq',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
