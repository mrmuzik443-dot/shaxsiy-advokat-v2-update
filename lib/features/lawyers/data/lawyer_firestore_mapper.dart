import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shaxsiy_advokat_v2/core/constants/user_roles.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/lawyer_status.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_office.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_registration_data.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_service_area.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_services.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_working_hours.dart';

abstract final class LawyerFirestoreMapper {
  static const legacyFieldsToDelete = [
    'region',
    'district',
    'officeAddress',
    'priceFrom',
    'profileCompleted',
    'certificateUrls',
    'isOnline',
    'photoUrl',
    'city',
    'specialization',
  ];

  static Map<String, dynamic> minimalLawyerPayload({
    required String uid,
    required String firstName,
    required String lastName,
    required String phone,
  }) {
    return {
      'uid': uid,
      'role': UserRoles.lawyer,
      'status': LawyerStatus.pending,
      'isVerified': false,
      'firstName': firstName.trim(),
      'lastName': lastName.trim(),
      'fatherName': '',
      'gender': '',
      'birthDate': null,
      'phone': phone,
      'email': '',
      'avatarUrl': '',
      'licenseNumber': '',
      'licenseIssueDate': null,
      'experience': 0,
      'workType': '',
      'lawFirmName': '',
      'specializations': <String>[],
      'languages': <String>[],
      'office': const LawyerOffice().toMap(),
      'serviceArea': const LawyerServiceArea().toMap(),
      'services': const LawyerServices().toMap(),
      'workingHours': <String, dynamic>{},
      'about': '',
      'rating': 0,
      'reviewCount': 0,
      'completedCases': 0,
      'responseTime': 0,
      'profileViews': 0,
      'profileCompletion': 0,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'lastLogin': FieldValue.serverTimestamp(),
    };
  }

  static Map<String, dynamic> completeLawyerProfilePayload(
    LawyerRegistrationData data,
  ) {
    final payload = <String, dynamic>{
      'firstName': data.firstName.trim(),
      'lastName': data.lastName.trim(),
      'fatherName': data.fatherName.trim(),
      'gender': data.gender.trim(),
      'birthDate': _dateToFirestore(data.birthDate),
      'phone': data.phone,
      'email': data.email.trim(),
      'avatarUrl': data.avatarUrl.trim(),
      'licenseNumber': data.licenseNumber.trim(),
      'licenseIssueDate': _dateToFirestore(data.licenseIssueDate),
      'experience': data.experience,
      'workType': data.workType.trim(),
      'lawFirmName': data.lawFirmName.trim(),
      'specializations': data.specializations,
      'languages': data.languages,
      'office': data.office.toMap(),
      'serviceArea': data.serviceArea.toMap(),
      'services': data.services.toMap(),
      'workingHours': lawyerWorkingHoursToMap(data.workingHours),
      'about': data.about.trim(),
      'isVerified': false,
      'rating': 0,
      'reviewCount': 0,
      'completedCases': 0,
      'responseTime': 0,
      'profileViews': 0,
      'profileCompletion': 100,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    for (final field in legacyFieldsToDelete) {
      payload[field] = FieldValue.delete();
    }

    return payload;
  }

  static Map<String, dynamic> createLawyerPayload({
    required String uid,
    required LawyerRegistrationData data,
  }) {
    return {
      'uid': uid,
      'role': UserRoles.lawyer,
      'status': LawyerStatus.pending,
      ...completeLawyerProfilePayload(data),
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  static Object? _dateToFirestore(DateTime? value) {
    if (value == null) return null;
    return Timestamp.fromDate(
      DateTime(value.year, value.month, value.day),
    );
  }
}
