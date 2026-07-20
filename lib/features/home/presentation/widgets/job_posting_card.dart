import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/features/home/presentation/widgets/home_numbered_feature_card.dart';

class JobPostingCard extends StatelessWidget {
  const JobPostingCard({super.key, this.onPostJob});

  final VoidCallback? onPostJob;

  @override
  Widget build(BuildContext context) {
    return HomeNumberedFeatureCard(
      number: '02',
      variant: HomeNumberedCardVariant.cream,
      icon: Icons.description_rounded,
      decorativeIcon: Icons.gavel_rounded,
      title: 'Yuridik ish e\'lon qilish',
      subtitle:
          'Masalangizni joylashtiring va mos advokatlar siz bilan bog\'lanadi.',
      buttonLabel: 'Ish e\'lon qilish',
      onPressed: onPostJob,
      emphasizedFeatureIndex: 1,
      features: const [
        'Masalangizni batafsil yozing',
        'O\'zingiz byudjetni belgilang (istalgan summani kiriting)',
        'Ko\'plab advokatlar taklif beradi',
        'Eng ma\'qul advokatni siz tanlaysiz',
        'Tez, oson va xavfsiz',
      ],
    );
  }
}
