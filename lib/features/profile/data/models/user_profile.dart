import 'package:cloud_firestore/cloud_firestore.dart';

class UserProfile {
  const UserProfile({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.role,
    this.isVerified = false,
    this.status = 'active',
    this.photoUrl = '',
    this.language = 'uz',
    this.email = '',
    this.gender = '',
    this.birthDate,
    this.region = '',
    this.district = '',
    this.address = '',
    this.lastLogin,
    this.pushNotifications = true,
    this.appNotifications = true,
    this.marketingNotifications = false,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String phone;
  final String role;
  final bool isVerified;
  final String status;
  final String photoUrl;
  final String language;
  final String email;
  final String gender;
  final DateTime? birthDate;
  final String region;
  final String district;
  final String address;
  final DateTime? lastLogin;
  final bool pushNotifications;
  final bool appNotifications;
  final bool marketingNotifications;

  String get fullName => '$firstName $lastName'.trim();

  bool get hasPhoto => photoUrl.trim().isNotEmpty;

  factory UserProfile.fromFirestore(String id, Map<String, dynamic> data) {
    return UserProfile(
      id: id,
      firstName: data['firstName'] as String? ?? '',
      lastName: data['lastName'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      role: data['role'] as String? ?? '',
      isVerified: data['isVerified'] as bool? ?? false,
      status: data['status'] as String? ?? 'active',
      photoUrl: data['photoUrl'] as String? ?? '',
      language: data['language'] as String? ?? 'uz',
      email: data['email'] as String? ?? '',
      gender: data['gender'] as String? ?? '',
      birthDate: _readOptionalDate(data['birthDate']),
      region: data['region'] as String? ?? '',
      district: data['district'] as String? ?? '',
      address: data['address'] as String? ?? '',
      lastLogin: _readOptionalDate(data['lastLogin']),
      pushNotifications: data['pushNotifications'] as bool? ?? true,
      appNotifications: data['appNotifications'] as bool? ?? true,
      marketingNotifications: data['marketingNotifications'] as bool? ?? false,
    );
  }

  static DateTime? _readOptionalDate(Object? value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}

class PersonalInfoUpdate {
  const PersonalInfoUpdate({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.region,
    required this.district,
    this.gender = '',
    this.birthDate,
    this.address = '',
  });

  final String firstName;
  final String lastName;
  final String email;
  final String region;
  final String district;
  final String gender;
  final DateTime? birthDate;
  final String address;

  Map<String, dynamic> toFirestore() {
    return {
      'firstName': firstName.trim(),
      'lastName': lastName.trim(),
      'email': email.trim(),
      'region': region.trim(),
      'district': district.trim(),
      'gender': gender.trim(),
      'address': address.trim(),
      'birthDate': birthDate == null ? null : Timestamp.fromDate(birthDate!),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}

class NotificationSettingsUpdate {
  const NotificationSettingsUpdate({
    required this.pushNotifications,
    required this.appNotifications,
    required this.marketingNotifications,
  });

  final bool pushNotifications;
  final bool appNotifications;
  final bool marketingNotifications;

  Map<String, dynamic> toFirestore() {
    return {
      'pushNotifications': pushNotifications,
      'appNotifications': appNotifications,
      'marketingNotifications': marketingNotifications,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
