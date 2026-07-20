class LawyerServiceArea {
  const LawyerServiceArea({
    this.nationwide = false,
    this.online = false,
    this.regions = const [],
  });

  final bool nationwide;
  final bool online;
  final List<String> regions;

  factory LawyerServiceArea.fromMap(Object? value) {
    if (value is! Map) return const LawyerServiceArea();
    final map = Map<String, dynamic>.from(value);
    return LawyerServiceArea(
      nationwide: map['nationwide'] as bool? ?? false,
      online: map['online'] as bool? ?? false,
      regions: _readStringList(map['regions']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nationwide': nationwide,
      'online': online,
      'regions': regions,
    };
  }

  static List<String> _readStringList(Object? value) {
    if (value is List) {
      return value
          .map((item) => item.toString())
          .where((item) => item.isNotEmpty)
          .toList();
    }
    return const [];
  }
}
