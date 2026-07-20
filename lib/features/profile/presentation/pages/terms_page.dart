import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';

class TermsPage extends StatelessWidget {
  const TermsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeColors.background,
      appBar: AppBar(
        backgroundColor: HomeColors.background,
        elevation: 0,
        title: const Text(
          'Terms',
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
          'Shaxsiy Advokat ilovasidan foydalanish orqali siz '
          'xizmat shartlariga rozilik bildirasiz. Ilova huquqiy '
          'maslahat berish vositasi bo\'lib, yakuniy qarorlar '
          'advokat va foydalanuvchi o\'rtasida qabul qilinadi.',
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
