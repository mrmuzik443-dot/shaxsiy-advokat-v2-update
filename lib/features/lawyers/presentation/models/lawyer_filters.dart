import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/constants/lawyer_filter_options.dart';

class LawyerFilters {
  const LawyerFilters({
    this.region = LawyerFilterOptions.allRegions,
    this.specializations = const {},
    this.experienceStepIndex = 0,
    this.minPrice = LawyerFilterOptions.priceMin,
    this.maxPrice = LawyerFilterOptions.priceMax,
    this.verifiedOnly = false,
  });

  final String region;
  final Set<String> specializations;
  final int experienceStepIndex;
  final double minPrice;
  final double maxPrice;
  final bool verifiedOnly;

  static const defaults = LawyerFilters();

  int get minExperience =>
      LawyerFilterOptions.experienceSteps[experienceStepIndex.clamp(
        0,
        LawyerFilterOptions.experienceSteps.length - 1,
      )];

  bool get hasActiveFilters =>
      region != LawyerFilterOptions.allRegions ||
      specializations.isNotEmpty ||
      experienceStepIndex > 0 ||
      minPrice > LawyerFilterOptions.priceMin ||
      maxPrice < LawyerFilterOptions.priceMax ||
      verifiedOnly;

  LawyerFilters copyWith({
    String? region,
    Set<String>? specializations,
    int? experienceStepIndex,
    double? minPrice,
    double? maxPrice,
    bool? verifiedOnly,
  }) {
    return LawyerFilters(
      region: region ?? this.region,
      specializations: specializations ?? this.specializations,
      experienceStepIndex: experienceStepIndex ?? this.experienceStepIndex,
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      verifiedOnly: verifiedOnly ?? this.verifiedOnly,
    );
  }
}
