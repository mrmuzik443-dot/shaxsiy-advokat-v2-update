import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';

enum LawyerTab { home, cabinet, ai, calendar, profile }

class LawyerBottomNav extends StatelessWidget {
  const LawyerBottomNav({
    super.key,
    required this.currentTab,
    required this.onTabSelected,
  });

  final LawyerTab currentTab;
  final ValueChanged<LawyerTab> onTabSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: HomeLayout.navStackHeight,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Container(
            height: HomeLayout.navBarHeight,
            decoration: BoxDecoration(
              color: HomeColors.cardSurface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    _NavItem(
                      icon: Icons.home_rounded,
                      label: 'Bosh sahifa',
                      selected: currentTab == LawyerTab.home,
                      onTap: () => onTabSelected(LawyerTab.home),
                    ),
                    _NavItem(
                      icon: Icons.work_outline_rounded,
                      label: 'Kabinet',
                      selected: currentTab == LawyerTab.cabinet,
                      onTap: () => onTabSelected(LawyerTab.cabinet),
                    ),
                    const SizedBox(width: HomeLayout.navFabSize),
                    _NavItem(
                      icon: Icons.calendar_month_outlined,
                      label: 'Kalendar',
                      selected: currentTab == LawyerTab.calendar,
                      onTap: () => onTabSelected(LawyerTab.calendar),
                    ),
                    _NavItem(
                      icon: Icons.person_outline_rounded,
                      label: 'Profil',
                      selected: currentTab == LawyerTab.profile,
                      onTap: () => onTabSelected(LawyerTab.profile),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            child: _CenterAiButton(
              selected: currentTab == LawyerTab.ai,
              onTap: () => onTabSelected(LawyerTab.ai),
            ),
          ),
        ],
      ),
    );
  }
}

class _CenterAiButton extends StatelessWidget {
  const _CenterAiButton({
    required this.selected,
    required this.onTap,
  });

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomeColors.burgundy,
      elevation: 6,
      shadowColor: HomeColors.burgundy.withValues(alpha: 0.35),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: HomeLayout.navFabSize,
          height: HomeLayout.navFabSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? HomeColors.gold : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: const Icon(
            Icons.auto_awesome_rounded,
            color: Colors.white,
            size: 26,
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? HomeColors.burgundy : HomeColors.navInactive;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: HomeLayout.navIconSize),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
