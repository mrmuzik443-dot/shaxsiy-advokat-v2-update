import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';

Future<bool?> showLogoutDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Hisobdan chiqish',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: HomeColors.titleText,
          ),
        ),
        content: const Text(
          'Hisobingizdan chiqishni xohlaysizmi?',
          style: TextStyle(color: HomeColors.subtitleText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Bekor qilish'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Chiqish'),
          ),
        ],
      );
    },
  );
}
