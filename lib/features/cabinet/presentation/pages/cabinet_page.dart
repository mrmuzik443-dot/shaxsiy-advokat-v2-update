import 'package:flutter/material.dart';

import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';

import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/widgets/tabs/cases_tab.dart';

class CabinetPage extends StatefulWidget {
  const CabinetPage({super.key});

  @override
  State<CabinetPage> createState() => _CabinetPageState();
}

class _CabinetPageState extends State<CabinetPage> {
  bool _showSearch = false;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    if (_showSearch) {
      _closeSearch();
    } else {
      setState(() => _showSearch = true);
    }
  }

  /// Exit search mode and restore the full list of whichever tab is
  /// currently selected: clear the query, drop keyboard focus/hide the
  /// keyboard, and close the search bar. The tab selection itself (owned by
  /// [CasesTab]) is left untouched.
  void _closeSearch() {
    if (!_showSearch && _searchQuery.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _showSearch = false;
      _searchController.clear();
      _searchQuery = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return PopScope(
      // While search is active, the Android back button closes search instead
      // of leaving the Cabinet. When search is inactive, back behaves normally.
      canPop: !_showSearch,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _closeSearch();
      },
      child: Scaffold(
        backgroundColor: HomeColors.background,
        body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              HomeLayout.screenPadding,
              topInset + 12,
              HomeLayout.screenPadding,
              0,
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Shaxsiy kabinet',
                    style: TextStyle(
                      color: HomeColors.titleText,
                      fontWeight: FontWeight.bold,
                      fontSize: 24,
                    ),
                  ),
                ),
                Material(
                  color: HomeColors.cardSurface,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: _toggleSearch,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: HomeColors.burgundy.withValues(alpha: 0.12),
                        ),
                      ),
                      child: Icon(
                        _showSearch
                            ? Icons.close_rounded
                            : Icons.search_rounded,
                        color: HomeColors.mutedText,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_showSearch) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: HomeLayout.screenPadding,
              ),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: InputDecoration(
                  hintText: 'Ish nomi, kategoriya yoki advokat bo\'yicha qidirish...',
                  hintStyle: const TextStyle(
                    color: HomeColors.mutedText,
                    fontSize: 14,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: HomeColors.mutedText,
                    size: 20,
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                          icon: const Icon(
                            Icons.close_rounded,
                            color: HomeColors.mutedText,
                            size: 18,
                          ),
                        )
                      : null,
                  filled: true,
                  fillColor: HomeColors.cardSurface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: HomeColors.burgundy.withValues(alpha: 0.12),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: HomeColors.burgundy.withValues(alpha: 0.12),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: HomeColors.burgundy),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Expanded(
            child: CasesTab(
              searchQuery: _searchQuery,
              onSearchDismissRequested: _closeSearch,
            ),
          ),
          ],
        ),
      ),
    );
  }
}
