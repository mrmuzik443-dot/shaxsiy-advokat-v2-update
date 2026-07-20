class LawyerServiceItem {
  const LawyerServiceItem({
    this.enabled = false,
    this.firstConsultationFree = false,
    this.freeMinutes = 0,
    this.price = 0,
    this.billingMethod = 'Soatiga',
  });

  final bool enabled;
  final bool firstConsultationFree;
  final int freeMinutes;
  final double price;
  final String billingMethod;

  factory LawyerServiceItem.fromMap(Object? value) {
    if (value is! Map) return const LawyerServiceItem();
    final map = Map<String, dynamic>.from(value);
    return LawyerServiceItem(
      enabled: map['enabled'] as bool? ?? false,
      firstConsultationFree: map['firstConsultationFree'] as bool? ?? false,
      freeMinutes: _readInt(map['freeMinutes']),
      price: _readDouble(map['price']),
      billingMethod: map['billingMethod'] as String? ?? 'Soatiga',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'enabled': enabled,
      'firstConsultationFree': firstConsultationFree,
      'freeMinutes': freeMinutes,
      'price': price,
      'billingMethod': billingMethod,
    };
  }

  static int _readInt(Object? value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static double _readDouble(Object? value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }
}
