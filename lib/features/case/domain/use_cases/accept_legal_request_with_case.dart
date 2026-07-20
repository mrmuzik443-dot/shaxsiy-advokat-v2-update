import 'package:shaxsiy_advokat_v2/features/case/data/models/accept_case_result.dart';
import 'package:shaxsiy_advokat_v2/features/case/data/services/accept_legal_request_case_service.dart';

class AcceptLegalRequestWithCase {
  const AcceptLegalRequestWithCase(this._caseService);

  final AcceptLegalRequestCaseService _caseService;

  Future<AcceptCaseResult> call({
    required String requestId,
    required String lawyerId,
    required String lawyerName,
  }) {
    return _caseService.acceptAndCreateCase(
      requestId: requestId,
      lawyerId: lawyerId,
      lawyerName: lawyerName,
    );
  }
}