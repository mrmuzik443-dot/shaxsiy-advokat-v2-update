import 'package:cloud_firestore/cloud_firestore.dart';

/// A single lawyer service, stored as an object inside the `serviceList`
/// array on the `lawyers/{uid}` document. This is the canonical, editable
/// service model used by the profile editor, public profile and directory.
class LawyerServiceEntry {
  const LawyerServiceEntry({
    required this.serviceId,
    required this.title,
    this.description = '',
    this.price = 0,
    this.priceType = priceTypeFixed,
    this.duration = '',
    this.enabled = true,
    this.sortOrder = 0,
    this.createdAt,
    this.updatedAt,
  });

  static const priceTypeFixed = 'fixed';
  static const priceTypeFrom = 'from';
  static const priceTypeFree = 'free';

  final String serviceId;
  final String title;
  final String description;
  final double price;
  final String priceType;
  final String duration;
  final bool enabled;
  final int sortOrder;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isFree => priceType == priceTypeFree || price <= 0 && priceType != priceTypeFrom;

  /// Human-readable price shown in the price box of a service row.
  String get priceLabel {
    if (priceType == priceTypeFree) return 'Bepul';
    final amount = _formatAmount(price);
    if (priceType == priceTypeFrom) return '$amount dan boshlab';
    return amount;
  }

  factory LawyerServiceEntry.fromMap(Object? value) {
    final map = value is Map
        ? Map<String, dynamic>.from(value)
        : <String, dynamic>{};
    return LawyerServiceEntry(
      serviceId: map['serviceId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      price: _readDouble(map['price']),
      priceType: map['priceType'] as String? ?? priceTypeFixed,
      duration: map['duration'] as String? ?? '',
      enabled: map['enabled'] as bool? ?? true,
      sortOrder: _readInt(map['sortOrder']),
      createdAt: _readDate(map['createdAt']),
      updatedAt: _readDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    final now = DateTime.now();
    return {
      'serviceId': serviceId,
      'title': title.trim(),
      'description': description.trim(),
      'price': price,
      'priceType': priceType,
      'duration': duration.trim(),
      'enabled': enabled,
      'sortOrder': sortOrder,
      'createdAt': Timestamp.fromDate(createdAt ?? now),
      'updatedAt': Timestamp.fromDate(updatedAt ?? now),
    };
  }

  LawyerServiceEntry copyWith({
    String? title,
    String? description,
    double? price,
    String? priceType,
    String? duration,
    bool? enabled,
    int? sortOrder,
  }) {
    return LawyerServiceEntry(
      serviceId: serviceId,
      title: title ?? this.title,
      description: description ?? this.description,
      price: price ?? this.price,
      priceType: priceType ?? this.priceType,
      duration: duration ?? this.duration,
      enabled: enabled ?? this.enabled,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  static List<LawyerServiceEntry> listFromFirestore(Object? value) {
    if (value is! List) return const [];
    final entries = value
        .map(LawyerServiceEntry.fromMap)
        .where((e) => e.title.isNotEmpty)
        .toList();
    entries.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return entries;
  }

  static String _formatAmount(double amount) {
    final digits = amount.toStringAsFixed(0);
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return "${buffer.toString()} so'm";
  }

  static double _readDouble(Object? value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }

  static int _readInt(Object? value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static DateTime? _readDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
