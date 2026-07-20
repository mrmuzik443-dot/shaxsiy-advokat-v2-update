import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_office.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_service_area.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_services.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_working_hours.dart';

class LawyerRegistrationData {
  const LawyerRegistrationData({
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.fatherName,
    required this.gender,
    required this.birthDate,
    required this.email,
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
    this.avatarUrl = '',
  });

  final String firstName;
  final String lastName;
  final String phone;
  final String fatherName;
  final String gender;
  final DateTime? birthDate;
  final String email;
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
  final String avatarUrl;

  String get fullName => '$firstName $lastName'.trim();

  String get primarySpecialization =>
      specializations.isNotEmpty ? specializations.first : '';
}
