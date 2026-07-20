import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';

abstract final class WizardShared {
  static const practiceAreas = [
    'Fuqarolik',
    'Jinoyat',
    'Iqtisodiy',
    'Ma\'muriy',
    'Mediator',
  ];

  static const languageOptions = ['O\'zbek', 'Rus', 'Ingliz'];

  static String formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day.$month.${date.year}';
  }

  static InputDecoration fieldDecoration({
    String? label,
    String? hint,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(
        color: HomeColors.burgundy,
        fontWeight: FontWeight.w600,
      ),
      hintText: hint,
      hintStyle: const TextStyle(color: HomeColors.mutedText, fontSize: 15),
      filled: true,
      fillColor: HomeColors.cardSurface,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
        borderSide: BorderSide(color: HomeColors.burgundy.withValues(alpha: 0.1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
        borderSide: BorderSide(color: HomeColors.burgundy.withValues(alpha: 0.1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
        borderSide: const BorderSide(color: HomeColors.burgundy, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
        borderSide: const BorderSide(color: Colors.red),
      ),
    );
  }

  static Widget sectionTitle(String title, {String? subtitle}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: HomeColors.titleText,
            height: 1.2,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 14,
              color: HomeColors.subtitleText,
              height: 1.45,
            ),
          ),
        ],
      ],
    );
  }

  static Widget premiumCard({required Widget child, EdgeInsets? padding}) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(HomeLayout.premiumCardPadding),
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  static Widget blockLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: HomeColors.burgundy,
      ),
    );
  }

  static Future<DateTime?> pickDate(
    BuildContext context, {
    DateTime? initial,
    DateTime? firstDate,
    DateTime? lastDate,
  }) {
    return showDatePicker(
      context: context,
      initialDate: initial ?? DateTime(1990),
      firstDate: firstDate ?? DateTime(1940),
      lastDate: lastDate ?? DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: HomeColors.burgundy,
              onPrimary: Colors.white,
              surface: HomeColors.cardSurface,
              onSurface: HomeColors.titleText,
            ),
          ),
          child: child!,
        );
      },
    );
  }
}

class WizardDatePickerField extends StatelessWidget {
  const WizardDatePickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final DateTime? firstDate;
  final DateTime? lastDate;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WizardShared.blockLabel(label),
        const SizedBox(height: 8),
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
            onTap: () async {
              final picked = await WizardShared.pickDate(
                context,
                initial: value,
                firstDate: firstDate,
                lastDate: lastDate,
              );
              if (picked != null) onChanged(picked);
            },
            child: Ink(
              decoration: BoxDecoration(
                color: HomeColors.cardSurface,
                borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
                border: Border.all(
                  color: HomeColors.burgundy.withValues(alpha: 0.1),
                ),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      size: 20,
                      color: HomeColors.burgundy,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        value != null
                            ? WizardShared.formatDate(value!)
                            : 'Sanani tanlang',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: value != null
                              ? HomeColors.titleText
                              : HomeColors.mutedText,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: HomeColors.mutedText.withValues(alpha: 0.8),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class WizardNumberStepper extends StatelessWidget {
  const WizardNumberStepper({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 50,
    this.suffix,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WizardShared.blockLabel(label),
        const SizedBox(height: 8),
        WizardShared.premiumCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              IconButton(
                onPressed: value > min ? () => onChanged(value - 1) : null,
                icon: const Icon(Icons.remove_circle_outline_rounded),
                color: HomeColors.burgundy,
              ),
              Expanded(
                child: Text(
                  '$value${suffix != null ? ' $suffix' : ''}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: HomeColors.titleText,
                  ),
                ),
              ),
              IconButton(
                onPressed: value < max ? () => onChanged(value + 1) : null,
                icon: const Icon(Icons.add_circle_outline_rounded),
                color: HomeColors.burgundy,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class WizardProgressHeader extends StatelessWidget {
  const WizardProgressHeader({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.progress,
    this.onBack,
  });

  final int currentStep;
  final int totalSteps;
  final double progress;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                color: HomeColors.burgundy,
              ),
              const Spacer(),
              Text(
                '$currentStep / $totalSteps',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: HomeColors.burgundy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: value,
                    minHeight: 8,
                    backgroundColor: HomeColors.burgundy.withValues(alpha: 0.08),
                    color: HomeColors.gold,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
