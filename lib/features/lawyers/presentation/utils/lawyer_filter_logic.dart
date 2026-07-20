import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/constants/lawyer_filter_options.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/models/lawyer_filters.dart';
import 'package:shaxsiy_advokat_v2/models/lawyer.dart';

abstract final class LawyerFilterLogic {
  static List<Lawyer> apply({
    required List<Lawyer> lawyers,
    required String searchQuery,
    required LawyerFilters filters,
  }) {
    final query = searchQuery.trim().toLowerCase();

    return lawyers.where((lawyer) {
      if (!_matchesRegion(lawyer, filters.region)) return false;
      if (!_matchesSpecializations(lawyer, filters.specializations)) return false;
      if (lawyer.experience < filters.minExperience) return false;
      if (!_matchesPrice(lawyer, filters)) return false;
      if (!_matchesSearch(lawyer, query)) return false;
      return true;
    }).toList();
  }

  static bool _matchesRegion(Lawyer lawyer, String region) {
    if (region == LawyerFilterOptions.allRegions) return true;

    final lawyerRegion = lawyer.region.toLowerCase();
    final selected = region.toLowerCase();

    if (lawyerRegion.contains(selected) || selected.contains(lawyerRegion)) {
      return true;
    }

    if (selected.contains('toshkent shahri')) {
      return lawyerRegion.contains('toshkent') &&
          (lawyerRegion.contains('shahri') || lawyerRegion.contains('shahar'));
    }

    if (selected.contains('toshkent viloyati')) {
      return lawyerRegion.contains('toshkent') && lawyerRegion.contains('viloyat');
    }

    return false;
  }

  static bool _matchesSpecializations(
    Lawyer lawyer,
    Set<String> selected,
  ) {
    if (selected.isEmpty) return true;

    final haystack = lawyer.specialization.toLowerCase();
    for (final label in selected) {
      final keywords = LawyerFilterOptions.specializationKeywords(label);
      if (keywords.any(haystack.contains)) return true;
    }
    return false;
  }

  static bool _matchesPrice(Lawyer lawyer, LawyerFilters filters) {
    if (lawyer.priceFrom < filters.minPrice) return false;
    if (filters.maxPrice >= LawyerFilterOptions.priceMax) return true;
    return lawyer.priceFrom <= filters.maxPrice;
  }

  static bool _matchesSearch(Lawyer lawyer, String query) {
    if (query.isEmpty) return true;

    return lawyer.firstName.toLowerCase().contains(query) ||
        lawyer.lastName.toLowerCase().contains(query) ||
        lawyer.fullName.toLowerCase().contains(query) ||
        lawyer.specialization.toLowerCase().contains(query) ||
        lawyer.city.toLowerCase().contains(query) ||
        lawyer.region.toLowerCase().contains(query);
  }
}
