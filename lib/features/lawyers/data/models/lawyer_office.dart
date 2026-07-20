class LawyerOffice {
  const LawyerOffice({
    this.region = '',
    this.district = '',
    this.address = '',
  });

  final String region;
  final String district;
  final String address;

  factory LawyerOffice.fromMap(Object? value) {
    if (value is! Map) return const LawyerOffice();
    final map = Map<String, dynamic>.from(value);
    return LawyerOffice(
      region: map['region'] as String? ?? '',
      district: map['district'] as String? ?? '',
      address: map['address'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'region': region.trim(),
      'district': district.trim(),
      'address': address.trim(),
    };
  }
}
