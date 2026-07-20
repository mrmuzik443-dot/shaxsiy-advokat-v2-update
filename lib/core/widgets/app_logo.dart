import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/app_colors.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 140,
    this.iconSize = 64,
  });

  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.burgundy,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.burgundy.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Icon(
        Icons.gavel_rounded,
        size: iconSize,
        color: AppColors.gold,
      ),
    );
  }
}
