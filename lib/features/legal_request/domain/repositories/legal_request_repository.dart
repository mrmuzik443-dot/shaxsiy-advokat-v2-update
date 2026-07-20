import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request_type.dart';

abstract class LegalRequestRepository {
  Future<String> createRequest({
    required String requestId,
    required String clientId,
    required String clientName,
    required String clientPhone,
    required String title,
    required String description,
    required String category,
    required List<Map<String, dynamic>> files,
    String requestType = LegalRequestTypes.public,
    String? targetLawyerId,
    String? targetLawyerName,
    String? targetLawyerPhoto,
    double? budget,
    String? currency,
    DateTime? deadline,
    String? region,
    String? district,
    String? meetingType,
  });

  /// Re-targets an existing (declined) private request to a new lawyer without
  /// creating a new document. Fails if [lawyerId] previously rejected it.
  Future<void> reassignRequest({
    required String requestId,
    required String lawyerId,
    required String lawyerName,
    String? lawyerPhoto,
  });
}
