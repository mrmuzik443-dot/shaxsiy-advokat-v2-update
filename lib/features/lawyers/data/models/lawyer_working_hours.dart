class LawyerDayHours {
  const LawyerDayHours({
    this.enabled = false,
    this.start = '09:00',
    this.end = '18:00',
  });

  final bool enabled;
  final String start;
  final String end;

  factory LawyerDayHours.fromMap(Object? value) {
    if (value is! Map) return const LawyerDayHours();
    final map = Map<String, dynamic>.from(value);
    return LawyerDayHours(
      enabled: map['enabled'] as bool? ?? false,
      start: map['start'] as String? ?? '09:00',
      end: map['end'] as String? ?? '18:00',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'enabled': enabled,
      'start': start,
      'end': end,
    };
  }
}

typedef LawyerWorkingHours = Map<String, LawyerDayHours>;

LawyerWorkingHours lawyerWorkingHoursFromMap(Object? value) {
  if (value is! Map) return {};
  final map = Map<String, dynamic>.from(value);
  return map.map(
    (key, raw) => MapEntry(key, LawyerDayHours.fromMap(raw)),
  );
}

Map<String, dynamic> lawyerWorkingHoursToMap(LawyerWorkingHours hours) {
  return hours.map((key, value) => MapEntry(key, value.toMap()));
}
