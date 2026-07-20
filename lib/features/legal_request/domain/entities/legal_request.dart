import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request_attachment.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request_type.dart';

class LegalRequest {
  const LegalRequest({
    required this.id,
    required this.clientId,
    required this.clientName,
    required this.clientPhone,
    required this.title,
    required this.description,
    required this.category,
    required this.files,
    required this.status,
    required this.requestType,
    this.lawyerId,
    this.lawyerName,
    this.rejectedBy,
    this.targetLawyerId,
    this.targetLawyerName,
    this.targetLawyerPhoto,
    this.rejectedLawyerIds = const [],
    this.budget,
    this.currency,
    this.createdAt,
    this.updatedAt,
    this.acceptedAt,
    this.rejectedAt,
  });

  final String id;
  final String clientId;
  final String clientName;
  final String clientPhone;
  final String? lawyerId;
  final String? lawyerName;
  final String? rejectedBy;
  final String requestType;
  final String? targetLawyerId;
  final String? targetLawyerName;
  final String? targetLawyerPhoto;
  final List<String> rejectedLawyerIds;
  final double? budget;
  final String? currency;
  final String title;
  final String description;
  final String category;
  final List<LegalRequestAttachment> files;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? acceptedAt;
  final DateTime? rejectedAt;

  int get filesCount => files.length;

  bool get isDirect => requestType == LegalRequestTypes.direct;
  bool get isPublic => requestType == LegalRequestTypes.public;
}
