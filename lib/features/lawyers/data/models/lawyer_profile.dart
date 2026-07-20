import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/lawyer_status.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_document.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_office.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_service_area.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_service_entry.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_service_item.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_services.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_working_hours.dart';

class LawyerProfile {
  const LawyerProfile({
    required this.id,
    required this.uid,
    required this.role,
    required this.status,
    required this.isVerified,
    required this.firstName,
    required this.lastName,
    required this.fatherName,
    required this.gender,
    required this.birthDate,
    required this.phone,
    required this.email,
    required this.avatarUrl,
    required this.licenseNumber,
    required this.licenseIssueDate,
    required this.experience,
    required this.workType,
    required this.lawFirmName,
    required this.specializations,
    required this.languages,
    required this.office,
    required this.serviceArea,
    required this.services,
    required this.workingHours,
    required this.about,
    required this.rating,
    required this.reviewCount,
    required this.completedCases,
    required this.responseTime,
    required this.profileViews,
    required this.profileCompletion,
    this.regions = const [],
    this.districts = const [],
    this.serviceEntries = const [],
    this.documents = const [],
    this.education = '',
    this.membership = '',
    this.meetingType = meetingTypeBoth,
  });

  /// Preferred meeting type values (searchable field for filters/search).
  static const meetingTypeOnline = 'online';
  static const meetingTypeOffline = 'offline';
  static const meetingTypeBoth = 'both';

  final String id;
  final String uid;
  final String role;
  final String status;
  final bool isVerified;
  final String firstName;
  final String lastName;
  final String fatherName;
  final String gender;
  final DateTime? birthDate;
  final String phone;
  final String email;
  final String avatarUrl;
  final String licenseNumber;
  final DateTime? licenseIssueDate;
  final int experience;
  final String workType;
  final String lawFirmName;
  final List<String> specializations;
  final List<String> languages;
  final LawyerOffice office;
  final LawyerServiceArea serviceArea;
  final LawyerServices services;
  final LawyerWorkingHours workingHours;
  final String about;
  final double rating;
  final int reviewCount;
  final int completedCases;
  final int responseTime;
  final int profileViews;
  final int profileCompletion;

  /// Canonical work-region arrays used by the directory filters.
  final List<String> regions;
  final List<String> districts;

  /// Rich, editable services (array-of-objects). Preferred over [services].
  final List<LawyerServiceEntry> serviceEntries;

  /// Certificate/document metadata (binaries live in Storage).
  final List<LawyerDocument> documents;

  final String education;
  final String membership;

  /// How the lawyer prefers to meet clients: `online`, `offline` or `both`.
  /// Defaults to `both` for legacy profiles that never stored the field.
  final String meetingType;

  String get fullName => '$firstName $lastName'.trim();

  String get specializationsLabel => specializations.join(', ');

  bool get isPending => status == LawyerStatus.pending;
  bool get isApproved => status == LawyerStatus.approved;
  bool get isRejected => status == LawyerStatus.rejected;

  /// Backward-compatible accessors for existing presentation logic.
  String get region => office.region;
  String get district => office.district;
  String get officeAddress => office.address;

  /// Cheapest enabled, paid service. Prefers the rich [serviceEntries] array
  /// (edited via the profile screen), falling back to the legacy map.
  double get priceFrom {
    final paid = serviceEntries
        .where((s) =>
            s.enabled &&
            s.priceType != LawyerServiceEntry.priceTypeFree &&
            s.price > 0)
        .map((s) => s.price);
    if (paid.isNotEmpty) return paid.reduce((a, b) => a < b ? a : b);
    return services.minEnabledPrice;
  }

  bool get profileCompleted => profileCompletion >= 100;
  bool get isOnline => serviceArea.online;
  List<String> get certificateUrls =>
      documents.map((d) => d.downloadUrl).toList();

  factory LawyerProfile.fromFirestore(String id, Map<String, dynamic> data) {
    final office = _readOffice(data);
    final services = _readServices(data);
    final regions = _readRegions(data, office);
    final districts = _readDistricts(data, office);

    return LawyerProfile(
      regions: regions,
      districts: districts,
      serviceEntries: LawyerServiceEntry.listFromFirestore(data['serviceList']),
      documents: LawyerDocument.listFromFirestore(data['documents']),
      education: data['education'] as String? ?? '',
      membership: (data['membership'] as String? ?? '').trim().isNotEmpty
          ? data['membership'] as String
          : (data['lawFirmName'] as String? ?? ''),
      meetingType: _readMeetingType(data['meetingType']),
      id: id,
      uid: data['uid'] as String? ?? id,
      role: data['role'] as String? ?? '',
      status: data['status'] as String? ?? LawyerStatus.pending,
      isVerified: data['isVerified'] as bool? ?? false,
      firstName: data['firstName'] as String? ?? '',
      lastName: data['lastName'] as String? ?? '',
      fatherName: data['fatherName'] as String? ?? '',
      gender: data['gender'] as String? ?? '',
      birthDate: _readDate(data['birthDate']),
      phone: data['phone'] as String? ?? '',
      email: data['email'] as String? ?? '',
      avatarUrl: _readAvatarUrl(data),
      licenseNumber: data['licenseNumber'] as String? ?? '',
      licenseIssueDate: _readDate(data['licenseIssueDate']),
      experience: _readInt(data['experience']),
      workType: data['workType'] as String? ?? '',
      lawFirmName: data['lawFirmName'] as String? ?? '',
      specializations: _readStringList(data['specializations']),
      languages: _readStringList(data['languages']),
      office: office,
      serviceArea: _readServiceArea(data),
      services: services,
      workingHours: lawyerWorkingHoursFromMap(data['workingHours']),
      about: data['about'] as String? ?? '',
      rating: _readDouble(data['averageRating'] ?? data['rating']),
      reviewCount: _readInt(data['reviewCount']),
      completedCases: _readInt(data['completedCases']),
      responseTime: _readInt(data['responseTime']),
      profileViews: _readInt(data['profileViews']),
      profileCompletion: _readProfileCompletion(data),
    );
  }

  static List<String> _readRegions(
    Map<String, dynamic> data,
    LawyerOffice office,
  ) {
    final list = _readStringList(data['regions']);
    if (list.isNotEmpty) return list;
    final serviceArea = _readStringList(
      data['serviceArea'] is Map
          ? (data['serviceArea'] as Map)['regions']
          : null,
    );
    final combined = <String>{
      if (office.region.trim().isNotEmpty) office.region.trim(),
      ...serviceArea,
    };
    return combined.toList();
  }

  static List<String> _readDistricts(
    Map<String, dynamic> data,
    LawyerOffice office,
  ) {
    final list = _readStringList(data['districts']);
    if (list.isNotEmpty) return list;
    if (office.district.trim().isNotEmpty) return [office.district.trim()];
    return const [];
  }

  static LawyerOffice _readOffice(Map<String, dynamic> data) {
    if (data['office'] != null) {
      return LawyerOffice.fromMap(data['office']);
    }

    return LawyerOffice(
      region: data['region'] as String? ?? '',
      district: data['district'] as String? ?? '',
      address: data['officeAddress'] as String? ?? '',
    );
  }

  static LawyerServiceArea _readServiceArea(Map<String, dynamic> data) {
    if (data['serviceArea'] != null) {
      return LawyerServiceArea.fromMap(data['serviceArea']);
    }

    return LawyerServiceArea(
      online: data['isOnline'] as bool? ?? false,
    );
  }

  static LawyerServices _readServices(Map<String, dynamic> data) {
    if (data['services'] != null) {
      return LawyerServices.fromMap(data['services']);
    }

    final legacyPrice = _readDouble(data['priceFrom']);
    if (legacyPrice <= 0) return const LawyerServices();

    return LawyerServices(
      video: LawyerServiceItem(
        enabled: true,
        price: legacyPrice,
      ),
    );
  }

  static int _readProfileCompletion(Map<String, dynamic> data) {
    if (data['profileCompletion'] != null) {
      return _readInt(data['profileCompletion']);
    }
    if (data['profileCompleted'] as bool? ?? false) {
      return 100;
    }
    return 0;
  }

  static String _readAvatarUrl(Map<String, dynamic> data) {
    final avatarUrl = data['avatarUrl'] as String? ?? '';
    if (avatarUrl.trim().isNotEmpty) return avatarUrl.trim();
    return (data['photoUrl'] as String? ?? '').trim();
  }

  static String _readMeetingType(Object? value) {
    final raw = (value as String?)?.trim().toLowerCase() ?? '';
    if (raw == meetingTypeOnline ||
        raw == meetingTypeOffline ||
        raw == meetingTypeBoth) {
      return raw;
    }
    // Missing or unknown → default to `both` so nothing breaks.
    return meetingTypeBoth;
  }

  static DateTime? _readDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  static List<String> _readStringList(Object? value) {
    if (value is List) {
      return value
          .map((item) => item.toString())
          .where((item) => item.isNotEmpty)
          .toList();
    }
    if (value is String && value.trim().isNotEmpty) {
      return value
          .split(',')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }
    return const [];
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
