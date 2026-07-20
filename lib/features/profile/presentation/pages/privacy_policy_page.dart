import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeColors.background,
      appBar: AppBar(
        backgroundColor: HomeColors.background,
        elevation: 0,
        title: const Text(
          'Maxfiylik siyosati',
          style: TextStyle(
            color: HomeColors.titleText,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: HomeColors.titleText),
      ),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Text(
          'Shaxsiy Advokat ilovasi foydalanuvchi ma\'lumotlarini '
          'O\'zbekiston qonunchiligiga muvofiq himoya qiladi. '
          'Telefon raqami, profil ma\'lumotlari va murojaatlar faqat '
          'xizmat ko\'rsatish maqsadida ishlatiladi.',
          style: TextStyle(
            fontSize: 14,
            height: 1.5,
            color: HomeColors.subtitleText,
          ),
        ),
      ),
    );
  }
}
