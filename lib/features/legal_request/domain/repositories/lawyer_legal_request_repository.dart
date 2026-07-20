import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request.dart';

abstract class LawyerLegalRequestRepository {
  Stream<List<LegalRequest>> watchPendingRequests();

  Future<void> acceptRequest({
    required String requestId,
    required String lawyerId,
    required String lawyerName,
  });

  Future<void> rejectRequest({
    required String requestId,
    required String lawyerId,
  });
}
