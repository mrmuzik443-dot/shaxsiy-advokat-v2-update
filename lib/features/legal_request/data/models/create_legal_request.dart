import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/data/models/legal_request_file.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request_status.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request_type.dart';

class CreateLegalRequest {
  const CreateLegalRequest({
    required this.id,
    required this.clientId,
    required this.clientName,
    required this.clientPhone,
    required this.title,
    required this.description,
    required this.category,
    required this.files,
    this.requestType = LegalRequestTypes.public,
    this.targetLawyerId,
    this.targetLawyerName,
    this.targetLawyerPhoto,
    this.budget,
    this.currency,
    this.deadline,
    this.region,
    this.district,
    this.meetingType,
  });

  final String id;
  final String clientId;
  final String clientName;
  final String clientPhone;
  final String title;
  final String description;
  final String category;
  final List<LegalRequestFileRecord> files;
  final String requestType;
  final String? targetLawyerId;
  final String? targetLawyerName;
  final String? targetLawyerPhoto;
  final double? budget;
  final String? currency;
  final DateTime? deadline;
  final String? region;
  final String? district;
  final String? meetingType;

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'clientId': clientId,
      'clientName': clientName,
      'clientPhone': clientPhone,
      'lawyerId': null,
      'lawyerName': null,
      'title': title,
      'description': description,
      'category': category,
      'files': files.map((file) => file.toFirestore()).toList(),
      'status': requestType == LegalRequestTypes.direct
          ? LegalRequestStatus.pending
          : LegalRequestStatus.waitingForOffers,
      'requestType': requestType,
      if (targetLawyerId != null && targetLawyerId!.isNotEmpty)
        'targetLawyerId': targetLawyerId,
      if (targetLawyerName != null && targetLawyerName!.isNotEmpty)
        'targetLawyerName': targetLawyerName,
      if (targetLawyerPhoto != null && targetLawyerPhoto!.isNotEmpty)
        'targetLawyerPhoto': targetLawyerPhoto,
      if (budget != null) 'budget': budget,
      if (currency != null && currency!.isNotEmpty) 'currency': currency,
      if (deadline != null) 'deadline': Timestamp.fromDate(deadline!),
      if (region != null && region!.isNotEmpty) 'region': region,
      if (district != null && district!.isNotEmpty) 'district': district,
      if (meetingType != null && meetingType!.isNotEmpty)
        'meetingType': meetingType,
      // Case lifecycle defaults (single source of truth for cabinet/admin).
      'unreadClient': 0,
      'unreadLawyer': 0,
      'isArchived': false,
      'isDeleted': false,
      // Future CRM/Admin/Analytics bookkeeping — every lawyer that ever
      // receives, accepts, or rejects this case. Additive only; existing
      // readers ignore unknown fields.
      'invitedLawyerIds':
          targetLawyerId != null && targetLawyerId!.isNotEmpty
              ? [targetLawyerId]
              : <String>[],
      'assignedLawyerIds': <String>[],
      'rejectedLawyerIds': <String>[],
      'lastActivity': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
