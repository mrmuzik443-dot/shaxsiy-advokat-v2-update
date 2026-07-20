import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/models/legal_case.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/models/cabinet_case_tab.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/providers/cabinet_providers.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/utils/cabinet_case_filters.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/widgets/cabinet_case_card.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/widgets/cabinet_empty_state.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/widgets/cabinet_status_tabs.dart';
import 'package:shaxsiy_advokat_v2/features/case/presentation/pages/case_workspace_page.dart';

class CasesTab extends ConsumerStatefulWidget {
  const CasesTab({
    super.key,
    this.searchQuery = '',
    this.onSearchDismissRequested,
  });

  final String searchQuery;

  /// Called when the user taps a status tab while a search query is active.
  /// The parent (Cabinet screen) should clear the query and close search
  /// mode so the tapped tab's full, unfiltered list is shown.
  final VoidCallback? onSearchDismissRequested;

  @override
  ConsumerState<CasesTab> createState() => _CasesTabState();
}

class _CasesTabState extends ConsumerState<CasesTab> {
  CabinetCaseTab _selectedTab = CabinetCaseTab.active;

  void _openCaseWorkspace(BuildContext context, LegalCase legalCase) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CaseWorkspacePage(caseId: legalCase.id),
      ),
    );
  }

  // Tabs are exclusive with search: tapping one while a query is active
  // clears/closes search and switches straight to that tab's full list.
  void _selectTab(CabinetCaseTab tab) {
    setState(() => _selectedTab = tab);
    if (widget.searchQuery.trim().isNotEmpty) {
      widget.onSearchDismissRequested?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final casesAsync = ref.watch(userCasesStreamProvider);

    return casesAsync.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CabinetStatusTabs(
            selectedTab: _selectedTab,
            counts: const {},
            onTabSelected: (_) {},
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              itemCount: 3,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, _) => const _CabinetCaseCardSkeleton(),
            ),
          ),
        ],
      ),
      error: (error, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Ishlar yuklanmadi: $error',
            textAlign: TextAlign.center,
          ),
        ),
      ),
      data: (cases) {
        final counts = CabinetCaseFilters.countByTab(cases);
        final isSearching = widget.searchQuery.trim().isNotEmpty;
        // While searching, results come from EVERY case regardless of tab;
        // the tabs stop filtering until the query is cleared or a tab is
        // tapped (see [_selectTab]).
        final filteredCases = isSearching
            ? CabinetCaseFilters.searchCases(cases, widget.searchQuery)
            : CabinetCaseFilters.filterCases(cases, tab: _selectedTab);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CabinetStatusTabs(
              selectedTab: _selectedTab,
              counts: counts,
              onTabSelected: _selectTab,
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filteredCases.isEmpty
                  ? CabinetEmptyState(
                      message: isSearching
                          ? 'Qidiruv bo\'yicha ish topilmadi.'
                          : _emptyMessageForTab(_selectedTab),
                      icon: Icons.work_outline_rounded,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: filteredCases.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final legalCase = filteredCases[index];
                        return CabinetCaseCard(
                          legalCase: legalCase,
                          onOpen: () => _openCaseWorkspace(context, legalCase),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  static String _emptyMessageForTab(CabinetCaseTab tab) {
    switch (tab) {
      case CabinetCaseTab.active:
        return 'Faol ishlar mavjud emas.';
      case CabinetCaseTab.completed:
        return 'Yakunlangan ishlar mavjud emas.';
      case CabinetCaseTab.cancelled:
        return 'Bekor qilingan ishlar mavjud emas.';
    }
  }
}

class _CabinetCaseCardSkeleton extends StatelessWidget {
  const _CabinetCaseCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 220,
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
        border: Border.all(color: HomeColors.burgundy.withValues(alpha: 0.08)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 18,
              width: 90,
              decoration: BoxDecoration(
                color: HomeColors.avatarBackground,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              height: 14,
              width: 120,
              decoration: BoxDecoration(
                color: HomeColors.avatarBackground,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              height: 18,
              width: double.infinity,
              decoration: BoxDecoration(
                color: HomeColors.avatarBackground,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const Spacer(),
            Container(
              height: 44,
              width: double.infinity,
              decoration: BoxDecoration(
                color: HomeColors.avatarBackground,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
