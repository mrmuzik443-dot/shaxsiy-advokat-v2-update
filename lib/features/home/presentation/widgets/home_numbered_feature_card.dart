import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';

enum HomeNumberedCardVariant { maroon, cream }

class HomeNumberedFeatureCard extends StatelessWidget {
  const HomeNumberedFeatureCard({
    super.key,
    required this.number,
    required this.variant,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.features,
    this.onPressed,
    this.decorativeIcon,
    this.emphasizedFeatureIndex,
  });

  final String number;
  final HomeNumberedCardVariant variant;
  final IconData icon;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final List<String> features;
  final VoidCallback? onPressed;
  final IconData? decorativeIcon;
  final int? emphasizedFeatureIndex;

  bool get _isMaroon => variant == HomeNumberedCardVariant.maroon;

  @override
  Widget build(BuildContext context) {
    final bgColor = _isMaroon ? HomeColors.burgundy : HomeColors.cardSurface;
    final titleColor = _isMaroon ? Colors.white : HomeColors.titleText;
    final subtitleColor =
        _isMaroon ? Colors.white.withValues(alpha: 0.88) : HomeColors.subtitleText;
    final numberColor = _isMaroon
        ? Colors.white.withValues(alpha: 0.18)
        : HomeColors.burgundy.withValues(alpha: 0.12);

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: HomeLayout.numberedCardMinHeight),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(HomeLayout.aiCardRadius),
        boxShadow: [
          BoxShadow(
            color: (_isMaroon ? HomeColors.burgundy : Colors.black)
                .withValues(alpha: _isMaroon ? 0.22 : 0.06),
            blurRadius: _isMaroon ? 14 : 18,
            offset: Offset(0, _isMaroon ? 6 : 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(HomeLayout.aiCardRadius),
        child: Stack(
          children: [
            if (decorativeIcon != null)
              Positioned(
                right: -8,
                bottom: -12,
                child: Icon(
                  decorativeIcon,
                  size: 88,
                  color: (_isMaroon ? Colors.white : HomeColors.burgundy)
                      .withValues(alpha: 0.06),
                ),
              ),
            Positioned(
              top: 14,
              right: 16,
              child: Text(
                number,
                style: TextStyle(
                  fontSize: 52,
                  fontWeight: FontWeight.w200,
                  color: numberColor,
                  height: 1,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: HomeLayout.aiIconSize,
                    height: HomeLayout.aiIconSize,
                    decoration: const BoxDecoration(
                      color: HomeColors.gold,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: Colors.white, size: HomeLayout.aiIconGlyphSize),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 11,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                color: titleColor,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              subtitle,
                              style: TextStyle(
                                color: subtitleColor,
                                fontSize: 12,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _ActionButton(
                              label: buttonLabel,
                              isMaroon: _isMaroon,
                              onPressed: onPressed,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 10,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var i = 0; i < features.length; i++) ...[
                              if (i > 0) const SizedBox(height: 5),
                              _FeatureBullet(
                                text: features[i],
                                isMaroon: _isMaroon,
                                emphasized: emphasizedFeatureIndex == i,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureBullet extends StatelessWidget {
  const _FeatureBullet({
    required this.text,
    required this.isMaroon,
    this.emphasized = false,
  });

  final String text;
  final bool isMaroon;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final textColor = isMaroon
        ? Colors.white.withValues(alpha: 0.92)
        : (emphasized ? HomeColors.burgundy : HomeColors.subtitleText);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(Icons.check_rounded, size: 14, color: HomeColors.gold),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: textColor,
              fontSize: 10.5,
              fontWeight: emphasized ? FontWeight.w700 : FontWeight.w500,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.isMaroon,
    this.onPressed,
  });

  final String label;
  final bool isMaroon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    if (isMaroon) {
      return OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: HomeColors.gold,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          minimumSize: const Size(0, HomeLayout.aiButtonHeight),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          side: const BorderSide(color: HomeColors.gold, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(HomeLayout.buttonRadius),
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
      );
    }

    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: HomeColors.burgundy,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        minimumSize: const Size(0, HomeLayout.aiButtonHeight),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HomeLayout.buttonRadius),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}
