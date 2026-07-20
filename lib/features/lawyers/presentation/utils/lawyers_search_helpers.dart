import 'package:flutter/foundation.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/constants/lawyer_filter_options.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/models/lawyer_filters.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/models/lawyers_search_extras.dart';
import 'package:shaxsiy_advokat_v2/models/lawyer.dart';

abstract final class LawyersSearchHelpers {
  static List<Lawyer> applyExtras({
    required List<Lawyer> lawyers,
    required LawyerFilters filters,
    required LawyersSearchExtras extras,
  }) {
    return lawyers.where((lawyer) {
      if (filters.verifiedOnly && !lawyer.isVerified) return false;

      if (extras.requireExperienceOnePlus && lawyer.experience < 1) {
        return false;
      }

      if (extras.minRating != null) {
        final rating = lawyer.rating;
        if (rating == null || rating < extras.minRating!) return false;
        if (extras.minRating == 5.0 && rating < 4.95) return false;
      }

      if (!extras.includeOnline && lawyer.isOnline) return false;
      if (!extras.includeOffline && !lawyer.isOnline) return false;
      if (extras.onlineNow && !lawyer.isOnline) return false;
      if (extras.canRespondToday && !lawyer.isOnline) return false;

      if (extras.requireFreeConsultation) {
        final chat = lawyer.services.chat;
        final hasFree = chat.enabled &&
            (chat.firstConsultationFree || chat.freeMinutes > 0);
        if (!hasFree) return false;
      }

      return true;
    }).toList();
  }

  static int activeFilterCount({
    required LawyerFilters filters,
    required LawyersSearchExtras extras,
  }) {
    var count = 0;

    if (filters.region != LawyerFilterOptions.allRegions) count++;
    count += filters.specializations.length;
    if (filters.experienceStepIndex > 0 || extras.requireExperienceOnePlus) {
      count++;
    }
    if (filters.minPrice > LawyerFilterOptions.priceMin ||
        filters.maxPrice < LawyerFilterOptions.priceMax) {
      count++;
    }
    if (filters.verifiedOnly) count++;
    if (extras.minRating != null) count++;
    if (!extras.includeOnline || !extras.includeOffline) count++;
    if (extras.onlineNow) count++;
    if (extras.canRespondToday) count++;
    if (extras.requireFreeConsultation) count++;

    return count;
  }

  static String formatPrice(double value) {
    if (value >= LawyerFilterOptions.priceMax) return '10 000 000+';
    if (value >= 1000000) {
      final millions = value / 1000000;
      final text = millions >= 10
          ? millions.toStringAsFixed(0)
          : millions.toStringAsFixed(millions.truncateToDouble() == millions ? 0 : 1);
      return '$text mln';
    }

    final digits = value.toStringAsFixed(0);
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final position = digits.length - i;
      buffer.write(digits[i]);
      if (position > 1 && position % 3 == 1) buffer.write(' ');
    }
    return "${buffer.toString()} so'm";
  }
}

class ActiveFilterChipData {
  const ActiveFilterChipData({
    required this.label,
    required this.onRemove,
  });

  final String label;
  final VoidCallback onRemove;
}
