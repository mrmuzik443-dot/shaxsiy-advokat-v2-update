import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_profile.dart';

class LawyerProfileCompletionItem {
  const LawyerProfileCompletionItem({
    required this.label,
    required this.isCompleted,
  });

  final String label;
  final bool isCompleted;
}

class LawyerProfileCompletionProgress {
  const LawyerProfileCompletionProgress({
    required this.items,
    required this.percent,
  });

  final List<LawyerProfileCompletionItem> items;
  final int percent;

  bool get isFullyComplete => percent >= 100;
}

abstract final class LawyerProfileCompletion {
  /// A lawyer can only be verified/unlocked once the profile is at least this
  /// complete. Verification also requires admin approval.
  static const minVerificationPercent = 80;

  /// Dynamically computes the completion percentage from real profile fields.
  /// Every filled section adds to the total; missing sections reduce it. The
  /// value auto-updates whenever the lawyer edits profile data (the caller
  /// listens to the live Firestore profile stream).
  static LawyerProfileCompletionProgress calculate(LawyerProfile? profile) {
    final hasServices = profile != null &&
        (profile.serviceEntries.any((service) => service.enabled) ||
            profile.priceFrom > 0);
    final hasRegions = profile != null &&
        (profile.regions.isNotEmpty ||
            profile.serviceArea.nationwide ||
            profile.region.trim().isNotEmpty);

    final items = <LawyerProfileCompletionItem>[
      LawyerProfileCompletionItem(
        label: 'Profil rasmi',
        isCompleted: profile != null && profile.avatarUrl.trim().isNotEmpty,
      ),
      LawyerProfileCompletionItem(
        label: 'Ism va familiya',
        isCompleted: profile != null &&
            profile.firstName.trim().isNotEmpty &&
            profile.lastName.trim().isNotEmpty,
      ),
      LawyerProfileCompletionItem(
        label: 'Email',
        isCompleted: profile != null && profile.email.trim().isNotEmpty,
      ),
      LawyerProfileCompletionItem(
        label: 'Telefon raqam',
        isCompleted: profile != null && profile.phone.trim().isNotEmpty,
      ),
      LawyerProfileCompletionItem(
        label: 'Men haqimda',
        isCompleted: profile != null && profile.about.trim().isNotEmpty,
      ),
      LawyerProfileCompletionItem(
        label: 'Ish tajribasi',
        isCompleted: profile != null && profile.experience > 0,
      ),
      LawyerProfileCompletionItem(
        label: 'Mutaxassislik',
        isCompleted: profile != null && profile.specializations.isNotEmpty,
      ),
      LawyerProfileCompletionItem(
        label: 'Faoliyat hududi',
        isCompleted: hasRegions,
      ),
      LawyerProfileCompletionItem(
        label: 'Til bilish',
        isCompleted: profile != null && profile.languages.isNotEmpty,
      ),
      LawyerProfileCompletionItem(
        label: 'Uchrashuv turi',
        isCompleted: profile != null && profile.meetingType.trim().isNotEmpty,
      ),
      LawyerProfileCompletionItem(
        label: 'Xizmatlar',
        isCompleted: hasServices,
      ),
      LawyerProfileCompletionItem(
        label: 'Xizmat narxlari',
        isCompleted: profile != null && profile.priceFrom > 0,
      ),
      LawyerProfileCompletionItem(
        label: 'Advokat guvohnomasi',
        isCompleted:
            profile != null && profile.licenseNumber.trim().isNotEmpty,
      ),
      LawyerProfileCompletionItem(
        label: 'Ta\'lim',
        isCompleted: profile != null && profile.education.trim().isNotEmpty,
      ),
      LawyerProfileCompletionItem(
        label: 'Hujjat / sertifikat',
        isCompleted: profile != null && profile.documents.isNotEmpty,
      ),
    ];

    final completedCount =
        items.where((item) => item.isCompleted).length;
    final percent = ((completedCount / items.length) * 100).round();

    return LawyerProfileCompletionProgress(
      items: items,
      percent: percent,
    );
  }

  /// Live profile completion percentage (0–100) derived from Firestore data.
  static int percentFor(LawyerProfile? profile) => calculate(profile).percent;

  /// A lawyer can be verified only once the profile reaches the minimum
  /// completion threshold. (Admin approval is checked separately.)
  static bool isReadyForVerification(LawyerProfile? profile) {
    if (profile == null) return false;
    return percentFor(profile) >= minVerificationPercent;
  }

  /// Dashboard is fully unlocked only after BOTH admin approval AND the
  /// profile reaching at least [minVerificationPercent].
  static bool isDashboardUnlocked(LawyerProfile? profile) {
    if (profile == null) return false;
    return profile.isApproved && isReadyForVerification(profile);
  }

  static bool isLimitedMode(LawyerProfile? profile) {
    return !isDashboardUnlocked(profile);
  }

  static bool showIncompleteAiCard(LawyerProfile? profile) {
    if (profile == null) return true;
    return !isReadyForVerification(profile);
  }
}
