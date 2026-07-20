import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/features/home/presentation/widgets/home_numbered_feature_card.dart';

class AiLegalAssistantCard extends StatelessWidget {
  const AiLegalAssistantCard({super.key, this.onStartChat});

  final VoidCallback? onStartChat;

  @override
  Widget build(BuildContext context) {
    return HomeNumberedFeatureCard(
      number: '01',
      variant: HomeNumberedCardVariant.maroon,
      icon: Icons.smart_toy_rounded,
      decorativeIcon: Icons.smart_toy_outlined,
      title: 'AI Yuridik yordamchi',
      subtitle: 'Huquqiy savollaringizga darhol professional javob oling.',
      buttonLabel: 'AI bilan suhbatni boshlash',
      onPressed: onStartChat,
      features: const [
        '24/7 onlayn javob',
        'Tez va aniq tushuntirish',
        'Qonunlar va sud amaliyoti asosida javoblar',
        'Hujjatlar bo\'yicha tahlil va tavsiyalar',
      ],
    );
  }
}
