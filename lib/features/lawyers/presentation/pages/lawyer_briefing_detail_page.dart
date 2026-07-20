import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';

class LawyerBriefingDetailPage extends StatelessWidget {
  const LawyerBriefingDetailPage({
    super.key,
    required this.title,
    this.description = '',
    this.timeLabel = '',
  });

  final String title;
  final String description;
  final String timeLabel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeColors.background,
      appBar: AppBar(
        backgroundColor: HomeColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: HomeColors.burgundy),
        title: Text(
          title,
          style: const TextStyle(
            color: HomeColors.titleText,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(HomeLayout.screenPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (timeLabel.isNotEmpty) ...[
              Text(
                timeLabel,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: HomeColors.burgundy,
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: HomeColors.titleText,
              ),
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 15,
                  color: HomeColors.subtitleText,
                  height: 1.45,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
