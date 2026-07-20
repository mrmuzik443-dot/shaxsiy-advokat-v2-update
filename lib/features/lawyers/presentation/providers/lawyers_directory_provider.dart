import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/firestore_lawyer_repository.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/models/lawyer_filters.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/models/lawyers_search_extras.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/models/lawyers_sort_option.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/utils/lawyer_filter_logic.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/utils/lawyers_search_helpers.dart';
import 'package:shaxsiy_advokat_v2/models/lawyer.dart';

final firestoreLawyerRepositoryProvider = Provider<FirestoreLawyerRepository>(
  (ref) => FirestoreLawyerRepository(),
);

class LawyersDirectoryState {
  const LawyersDirectoryState({
    this.masterList = const [],
    this.isLoading = true,
    this.searchQuery = '',
    this.filters = LawyerFilters.defaults,
    this.extras = LawyersSearchExtras.defaults,
    this.sortOption = LawyersSortOption.ratingDesc,
  });

  final List<Lawyer> masterList;
  final bool isLoading;
  final String searchQuery;
  final LawyerFilters filters;
  final LawyersSearchExtras extras;
  final LawyersSortOption sortOption;

  List<Lawyer> get filteredList {
    final filtered = LawyerFilterLogic.apply(
      lawyers: masterList,
      searchQuery: searchQuery,
      filters: filters,
    );

    final withExtras = LawyersSearchHelpers.applyExtras(
      lawyers: filtered,
      filters: filters,
      extras: extras,
    );

    return _sortLawyers(withExtras, sortOption);
  }

  int get activeFilterCount => LawyersSearchHelpers.activeFilterCount(
        filters: filters,
        extras: extras,
      );

  LawyersDirectoryState copyWith({
    List<Lawyer>? masterList,
    bool? isLoading,
    String? searchQuery,
    LawyerFilters? filters,
    LawyersSearchExtras? extras,
    LawyersSortOption? sortOption,
  }) {
    return LawyersDirectoryState(
      masterList: masterList ?? this.masterList,
      isLoading: isLoading ?? this.isLoading,
      searchQuery: searchQuery ?? this.searchQuery,
      filters: filters ?? this.filters,
      extras: extras ?? this.extras,
      sortOption: sortOption ?? this.sortOption,
    );
  }
}

List<Lawyer> _sortLawyers(List<Lawyer> lawyers, LawyersSortOption sortOption) {
  final sorted = List<Lawyer>.from(lawyers);
  switch (sortOption) {
    case LawyersSortOption.recommended:
      return sorted;
    case LawyersSortOption.ratingDesc:
      sorted.sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    case LawyersSortOption.priceAsc:
      sorted.sort((a, b) => a.priceFrom.compareTo(b.priceFrom));
    case LawyersSortOption.priceDesc:
      sorted.sort((a, b) => b.priceFrom.compareTo(a.priceFrom));
    case LawyersSortOption.experienceDesc:
      sorted.sort((a, b) => b.experience.compareTo(a.experience));
  }
  return sorted;
}

class LawyersDirectoryController extends Notifier<LawyersDirectoryState> {
  StreamSubscription<List<Lawyer>>? _lawyersSubscription;

  @override
  LawyersDirectoryState build() {
    final repository = ref.read(firestoreLawyerRepositoryProvider);
    ref.onDispose(() => _lawyersSubscription?.cancel());

    _lawyersSubscription = repository.watchLawyers().listen(
      (lawyers) {
        state = state.copyWith(
          masterList: lawyers,
          isLoading: false,
        );
      },
      onError: (_) {
        state = state.copyWith(
          masterList: const [],
          isLoading: false,
        );
      },
    );

    return const LawyersDirectoryState();
  }

  void updateSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void updateFilters(LawyerFilters filters) {
    state = state.copyWith(filters: filters);
  }

  void updateExtras(LawyersSearchExtras extras) {
    state = state.copyWith(extras: extras);
  }

  void updateSortOption(LawyersSortOption sortOption) {
    state = state.copyWith(sortOption: sortOption);
  }

  void resetAllFilters() {
    state = state.copyWith(
      filters: LawyerFilters.defaults,
      extras: LawyersSearchExtras.defaults,
    );
  }

  void clearFilters() {
    resetAllFilters();
  }

  Future<void> refresh() async {
    try {
      await ref.read(firestoreLawyerRepositoryProvider).refreshApprovedLawyers();
    } catch (_) {}
  }
}

final lawyersDirectoryControllerProvider =
    NotifierProvider<LawyersDirectoryController, LawyersDirectoryState>(
  LawyersDirectoryController.new,
);
