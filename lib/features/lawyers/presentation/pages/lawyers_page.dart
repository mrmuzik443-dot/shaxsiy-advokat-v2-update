import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';

import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';

import 'package:shaxsiy_advokat_v2/features/guest/guest_auth_gate.dart';

import 'package:shaxsiy_advokat_v2/features/guest/guest_auth_helper.dart';

import 'package:shaxsiy_advokat_v2/features/lawyers/data/firestore_lawyer_repository.dart';

import 'package:shaxsiy_advokat_v2/features/lawyers/data/lawyer_status.dart';

import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/models/lawyers_sort_option.dart';

import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyer_profile_page.dart';

import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/providers/lawyers_directory_provider.dart';

import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/lawyer_list_card.dart';

import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/lawyers_filter_chips_row.dart';

import 'package:shaxsiy_advokat_v2/features/legal_request/presentation/pages/legal_request_wizard_page.dart';

import 'package:shaxsiy_advokat_v2/models/lawyer.dart';



class LawyersPage extends ConsumerWidget {

  const LawyersPage({

    super.key,

    this.repository,

    this.onLawyerTap,

    this.onRequestSubmitted,

  });



  final FirestoreLawyerRepository? repository;

  final ValueChanged<Lawyer>? onLawyerTap;

  final VoidCallback? onRequestSubmitted;



  @override

  Widget build(BuildContext context, WidgetRef ref) {

    final body = _LawyersPageBody(
      onLawyerTap: onLawyerTap,
      onRequestSubmitted: onRequestSubmitted,
    );



    if (repository == null) {

      return body;

    }



    return ProviderScope(

      overrides: [

        firestoreLawyerRepositoryProvider.overrideWithValue(repository!),

      ],

      child: body,

    );

  }

}



class _LawyersPageBody extends ConsumerStatefulWidget {

  const _LawyersPageBody({this.onLawyerTap, this.onRequestSubmitted});



  final ValueChanged<Lawyer>? onLawyerTap;

  final VoidCallback? onRequestSubmitted;



  @override

  ConsumerState<_LawyersPageBody> createState() => _LawyersPageBodyState();

}



class _LawyersPageBodyState extends ConsumerState<_LawyersPageBody> {

  final _searchController = TextEditingController();

  final Set<String> _bookmarks = {};



  @override

  void dispose() {

    _searchController.dispose();

    super.dispose();

  }



  Future<void> _onRefresh() {

    return ref.read(lawyersDirectoryControllerProvider.notifier).refresh();

  }



  void _openLawyerProfile(Lawyer lawyer) {

    if (widget.onLawyerTap != null) {

      widget.onLawyerTap!(lawyer);

      return;

    }



    Navigator.of(context).push(

      MaterialPageRoute<void>(

        builder: (_) => LawyerProfilePage(lawyerId: lawyer.id),

      ),

    );

  }



  Future<void> _openDirectRequest(Lawyer lawyer) async {
    if (GuestAuthHelper.isGuest) {
      await GuestAuthHelper.requireAuth(
        context,
        GuestPendingAction.hireLawyer,
        lawyerId: lawyer.id,
        lawyerName: lawyer.fullName,
        lawyerPhotoUrl: lawyer.photoUrl,
      );
      return;
    }

    final submitted = await Navigator.of(context).push<bool>(

      MaterialPageRoute<bool>(

        builder: (_) => LegalRequestWizardPage(

          targetLawyerId: lawyer.id,

          targetLawyerName: lawyer.fullName,

          targetLawyerPhotoUrl: lawyer.photoUrl,

        ),

      ),

    );

    if (submitted == true) {

      widget.onRequestSubmitted?.call();

    }

  }



  @override

  Widget build(BuildContext context) {

    final directoryState = ref.watch(lawyersDirectoryControllerProvider);

    final directoryController =

        ref.read(lawyersDirectoryControllerProvider.notifier);

    final filteredLawyers = directoryState.filteredList;

    final topInset = MediaQuery.paddingOf(context).top;



    return ColoredBox(

      color: HomeColors.background,

      child: Column(

        crossAxisAlignment: CrossAxisAlignment.stretch,

        children: [

          Padding(

            padding: EdgeInsets.fromLTRB(

              HomeLayout.screenPadding,

              topInset + 12,

              HomeLayout.screenPadding,

              0,

            ),

            child: Column(

              crossAxisAlignment: CrossAxisAlignment.stretch,

              children: [

                Row(

                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [

                    const Expanded(

                      child: Column(

                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [

                          Text(

                            'Advokatlar',

                            style: TextStyle(

                              fontSize: 24,

                              fontWeight: FontWeight.bold,

                              color: HomeColors.titleText,

                            ),

                          ),

                          SizedBox(height: 4),

                          Text(

                            'O\'zingizga mos advokatni toping',

                            style: TextStyle(

                              fontSize: 13,

                              color: HomeColors.mutedText,

                            ),

                          ),

                        ],

                      ),

                    ),

                    IconButton(

                      onPressed: () {},

                      icon: const Icon(

                        Icons.bookmark_outline_rounded,

                        color: HomeColors.burgundy,

                      ),

                    ),

                  ],

                ),

                const SizedBox(height: 12),

                TextField(

                  controller: _searchController,

                  onChanged: directoryController.updateSearchQuery,

                  style: const TextStyle(

                    color: HomeColors.titleText,

                    fontSize: 14,

                  ),

                  decoration: InputDecoration(

                    hintText:

                        'Ism, mutaxassislik yoki viloyat bo\'yicha qidiring...',

                    hintStyle: const TextStyle(

                      color: HomeColors.mutedText,

                      fontSize: 14,

                    ),

                    prefixIcon: const Icon(

                      Icons.search_rounded,

                      color: HomeColors.mutedText,

                      size: 20,

                    ),

                    suffixIcon: directoryState.searchQuery.isNotEmpty

                        ? IconButton(

                            onPressed: () {

                              _searchController.clear();

                              directoryController.updateSearchQuery('');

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

                const SizedBox(height: 12),

                LawyersFilterChipsRow(

                  filters: directoryState.filters,

                  extras: directoryState.extras,

                  onFiltersChanged: directoryController.updateFilters,

                  onExtrasChanged: directoryController.updateExtras,

                ),

                const SizedBox(height: 10),

                Row(

                  children: [

                    Expanded(

                      child: Text(

                        '${filteredLawyers.length} ta advokat topildi',

                        style: const TextStyle(

                          fontSize: 13,

                          color: HomeColors.mutedText,

                          fontWeight: FontWeight.w600,

                        ),

                      ),

                    ),

                    _SortDropdown(

                      sortOption: directoryState.sortOption,

                      onSelected: directoryController.updateSortOption,

                    ),

                  ],

                ),

                const SizedBox(height: 8),

              ],

            ),

          ),

          Expanded(

            child: _buildLawyerList(

              directoryState: directoryState,

              filteredLawyers: filteredLawyers,

            ),

          ),

        ],

      ),

    );

  }



  Widget _buildLawyerList({

    required LawyersDirectoryState directoryState,

    required List<Lawyer> filteredLawyers,

  }) {

    if (directoryState.isLoading && directoryState.masterList.isEmpty) {

      return ListView.separated(

        padding: const EdgeInsets.fromLTRB(

          HomeLayout.screenPadding,

          4,

          HomeLayout.screenPadding,

          20,

        ),

        itemCount: 3,

        separatorBuilder: (_, _) => const SizedBox(height: 12),

        itemBuilder: (_, _) => const _LawyerCardSkeleton(),

      );

    }



    if (directoryState.masterList.isEmpty) {

      return _ScrollableWrapper(

        onRefresh: _onRefresh,

        child: const _NoApprovedLawyersEmptyState(),

      );

    }



    if (filteredLawyers.isEmpty) {

      return RefreshIndicator(

        color: HomeColors.burgundy,

        onRefresh: _onRefresh,

        child: ListView(

          physics: const AlwaysScrollableScrollPhysics(),

          padding: const EdgeInsets.all(HomeLayout.screenPadding),

          children: const [

            SizedBox(height: 48),

            _NoMatchingLawyersEmptyState(),

          ],

        ),

      );

    }



    return RefreshIndicator(

      color: HomeColors.burgundy,

      onRefresh: _onRefresh,

      child: ListView.separated(

        physics: const AlwaysScrollableScrollPhysics(),

        padding: const EdgeInsets.fromLTRB(

          HomeLayout.screenPadding,

          4,

          HomeLayout.screenPadding,

          20,

        ),

        itemCount: filteredLawyers.length,

        separatorBuilder: (_, _) => const SizedBox(height: 12),

        itemBuilder: (context, index) {

          final lawyer = filteredLawyers[index];

          return LawyerListCard(

            lawyer: lawyer,

            isBookmarked: _bookmarks.contains(lawyer.id),

            onBookmarkToggle: () async {
              if (GuestAuthHelper.isGuest) {
                await GuestAuthHelper.requireAuth(
                  context,
                  GuestPendingAction.saveFavorite,
                  lawyerId: lawyer.id,
                  lawyerName: lawyer.fullName,
                  lawyerPhotoUrl: lawyer.photoUrl,
                );
                return;
              }
              setState(() {
                if (_bookmarks.contains(lawyer.id)) {
                  _bookmarks.remove(lawyer.id);
                } else {
                  _bookmarks.add(lawyer.id);
                }
              });
            },

            onViewProfile: () => _openLawyerProfile(lawyer),

            onAssignWork: () => _openDirectRequest(lawyer),

          );

        },

      ),

    );

  }

}



class _SortDropdown extends StatelessWidget {

  const _SortDropdown({

    required this.sortOption,

    required this.onSelected,

  });



  final LawyersSortOption sortOption;

  final ValueChanged<LawyersSortOption> onSelected;



  @override

  Widget build(BuildContext context) {

    return PopupMenuButton<LawyersSortOption>(

      tooltip: 'Saralash',

      initialValue: sortOption,

      onSelected: onSelected,

      offset: const Offset(0, 28),

      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),

      itemBuilder: (context) => LawyersSortOption.values

          .map(

            (option) => PopupMenuItem<LawyersSortOption>(

              value: option,

              child: Text(option.label),

            ),

          )

          .toList(),

      child: Row(

        mainAxisSize: MainAxisSize.min,

        children: [

          const Text(

            'Saralash: ',

            style: TextStyle(

              fontSize: 12,

              color: HomeColors.mutedText,

              fontWeight: FontWeight.w500,

            ),

          ),

          Text(

            sortOption.label,

            style: const TextStyle(

              fontSize: 12,

              color: HomeColors.burgundy,

              fontWeight: FontWeight.w700,

            ),

          ),

          const Icon(

            Icons.keyboard_arrow_down_rounded,

            size: 18,

            color: HomeColors.burgundy,

          ),

        ],

      ),

    );

  }

}



class _LawyerCardSkeleton extends StatelessWidget {

  const _LawyerCardSkeleton();



  @override

  Widget build(BuildContext context) {

    return Container(

      height: 220,

      decoration: BoxDecoration(

        color: HomeColors.cardSurface,

        borderRadius: BorderRadius.circular(20),

      ),

      child: Padding(

        padding: const EdgeInsets.all(14),

        child: Row(

          crossAxisAlignment: CrossAxisAlignment.start,

          children: [

            Container(

              width: 52,

              height: 52,

              decoration: const BoxDecoration(

                color: HomeColors.avatarBackground,

                shape: BoxShape.circle,

              ),

            ),

            const SizedBox(width: 12),

            Expanded(

              child: Column(

                crossAxisAlignment: CrossAxisAlignment.start,

                children: [

                  Container(

                    height: 14,

                    width: 140,

                    decoration: BoxDecoration(

                      color: HomeColors.avatarBackground,

                      borderRadius: BorderRadius.circular(6),

                    ),

                  ),

                  const SizedBox(height: 8),

                  Container(

                    height: 10,

                    width: double.infinity,

                    decoration: BoxDecoration(

                      color: HomeColors.avatarBackground,

                      borderRadius: BorderRadius.circular(6),

                    ),

                  ),

                  const SizedBox(height: 8),

                  Container(

                    height: 10,

                    width: 120,

                    decoration: BoxDecoration(

                      color: HomeColors.avatarBackground,

                      borderRadius: BorderRadius.circular(6),

                    ),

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



class _ScrollableWrapper extends StatelessWidget {

  const _ScrollableWrapper({

    required this.onRefresh,

    required this.child,

  });



  final Future<void> Function() onRefresh;

  final Widget child;



  @override

  Widget build(BuildContext context) {

    return RefreshIndicator(

      color: HomeColors.burgundy,

      onRefresh: onRefresh,

      child: ListView(

        physics: const AlwaysScrollableScrollPhysics(),

        children: [

          SizedBox(

            height: MediaQuery.sizeOf(context).height * 0.35,

            child: Center(child: child),

          ),

        ],

      ),

    );

  }

}



class _NoApprovedLawyersEmptyState extends StatelessWidget {

  const _NoApprovedLawyersEmptyState();



  @override

  Widget build(BuildContext context) {

    return Padding(

      padding: const EdgeInsets.symmetric(horizontal: HomeLayout.screenPadding),

      child: Column(

        mainAxisSize: MainAxisSize.min,

        children: [

          Container(

            width: 72,

            height: 72,

            decoration: BoxDecoration(

              color: HomeColors.burgundy.withValues(alpha: 0.08),

              shape: BoxShape.circle,

            ),

            child: Icon(

              Icons.gavel_rounded,

              size: 34,

              color: HomeColors.burgundy.withValues(alpha: 0.65),

            ),

          ),

          const SizedBox(height: 20),

          const Text(

            LawyerMessages.noApprovedLawyers,

            textAlign: TextAlign.center,

            style: TextStyle(

              fontSize: 16,

              fontWeight: FontWeight.w600,

              color: HomeColors.titleText,

              height: 1.35,

            ),

          ),

          const SizedBox(height: 8),

          const Text(

            LawyerMessages.noApprovedLawyersSubtitle,

            textAlign: TextAlign.center,

            style: TextStyle(

              fontSize: 13,

              color: HomeColors.mutedText,

              height: 1.45,

            ),

          ),

        ],

      ),

    );

  }

}



class _NoMatchingLawyersEmptyState extends StatelessWidget {

  const _NoMatchingLawyersEmptyState();



  @override

  Widget build(BuildContext context) {

    return Column(

      mainAxisSize: MainAxisSize.min,

      children: [

        Container(

          width: 72,

          height: 72,

          decoration: BoxDecoration(

            color: HomeColors.burgundy.withValues(alpha: 0.08),

            shape: BoxShape.circle,

          ),

          child: Icon(

            Icons.search_off_rounded,

            size: 34,

            color: HomeColors.burgundy.withValues(alpha: 0.65),

          ),

        ),

        const SizedBox(height: 20),

        const Text(

          LawyerMessages.noMatchingLawyers,

          textAlign: TextAlign.center,

          style: TextStyle(

            fontSize: 16,

            fontWeight: FontWeight.w600,

            color: HomeColors.titleText,

            height: 1.35,

          ),

        ),

        const SizedBox(height: 8),

        const Text(

          LawyerMessages.noMatchingLawyersSubtitle,

          textAlign: TextAlign.center,

          style: TextStyle(

            fontSize: 13,

            color: HomeColors.mutedText,

            height: 1.45,

          ),

        ),

      ],

    );

  }

}


