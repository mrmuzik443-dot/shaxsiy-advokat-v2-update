import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/features/home/presentation/widgets/home_numbered_feature_card.dart';

class LawyersDiscoveryCard extends StatelessWidget {
  const LawyersDiscoveryCard({super.key, this.onBrowseLawyers});

  final VoidCallback? onBrowseLawyers;

  @override
  Widget build(BuildContext context) {
    return HomeNumberedFeatureCard(
      number: '03',
      variant: HomeNumberedCardVariant.maroon,
      icon: Icons.groups_rounded,
      decorativeIcon: Icons.person_rounded,
      title: 'Advokatlarni ko\'rish',
      subtitle:
          'Tajribali advokatlarni toping va o\'zingizga mos advokat bilan bog\'laning.',
      buttonLabel: 'Advokatlarni ko\'rish',
      onPressed: onBrowseLawyers,
      features: const [
        'Tajriba va mutaxassislik bo\'yicha qidiruv',
        'Reyting va mijozlar fikri',
        'Xizmatlar va narxlar bilan tanishish',
        'Bevosita bog\'lanish imkoniyati',
      ],
    );
  }
}
