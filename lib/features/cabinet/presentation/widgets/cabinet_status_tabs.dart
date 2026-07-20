import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/models/cabinet_case_tab.dart';

class CabinetStatusTabs extends StatelessWidget {
  const CabinetStatusTabs({
    super.key,
    required this.selectedTab,
    required this.counts,
    required this.onTabSelected,
  });

  final CabinetCaseTab selectedTab;
  final Map<CabinetCaseTab, int> counts;
  final ValueChanged<CabinetCaseTab> onTabSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: CabinetCaseTab.values.map((tab) {
          final selected = tab == selectedTab;
          final count = counts[tab] ?? 0;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Material(
              color: selected ? HomeColors.burgundy : HomeColors.cardSurface,
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                onTap: () => onTabSelected(tab),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: selected
                          ? HomeColors.burgundy
                          : HomeColors.burgundy.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Text(
                    '${tab.label} ($count)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : HomeColors.titleText,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
