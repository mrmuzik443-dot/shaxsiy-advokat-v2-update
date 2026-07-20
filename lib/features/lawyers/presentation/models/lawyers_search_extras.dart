class LawyersSearchExtras {
  const LawyersSearchExtras({
    this.minRating,
    this.includeOnline = true,
    this.includeOffline = true,
    this.onlineNow = false,
    this.canRespondToday = false,
    this.requireExperienceOnePlus = false,
    this.requireFreeConsultation = false,
  });

  final double? minRating;
  final bool includeOnline;
  final bool includeOffline;
  final bool onlineNow;
  final bool canRespondToday;
  final bool requireExperienceOnePlus;
  final bool requireFreeConsultation;

  static const defaults = LawyersSearchExtras();

  bool get hasActiveExtras =>
      minRating != null ||
      !includeOnline ||
      !includeOffline ||
      onlineNow ||
      canRespondToday ||
      requireExperienceOnePlus ||
      requireFreeConsultation;

  LawyersSearchExtras copyWith({
    double? minRating,
    bool clearMinRating = false,
    bool? includeOnline,
    bool? includeOffline,
    bool? onlineNow,
    bool? canRespondToday,
    bool? requireExperienceOnePlus,
    bool? requireFreeConsultation,
  }) {
    return LawyersSearchExtras(
      minRating: clearMinRating ? null : (minRating ?? this.minRating),
      includeOnline: includeOnline ?? this.includeOnline,
      includeOffline: includeOffline ?? this.includeOffline,
      onlineNow: onlineNow ?? this.onlineNow,
      canRespondToday: canRespondToday ?? this.canRespondToday,
      requireExperienceOnePlus:
          requireExperienceOnePlus ?? this.requireExperienceOnePlus,
      requireFreeConsultation:
          requireFreeConsultation ?? this.requireFreeConsultation,
    );
  }
}
