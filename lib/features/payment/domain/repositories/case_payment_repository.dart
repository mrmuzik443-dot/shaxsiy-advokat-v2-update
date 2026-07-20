abstract class CasePaymentRepository {
  /// Creates a new payment request. Appends an entry to the append-only
  /// `payments` ledger (status = pending, `createdBy` = lawyer) and updates
  /// the case's summary fields so the client instantly sees the request.
  Future<void> requestPayment({
    required String caseId,
    required String lawyerId,
    required String clientId,
    required double amount,
    required String caseNumber,
    String serviceId = '',
    String serviceName = '',
    String comment = '',
  });

  Future<void> completePayment({
    required String caseId,
    required String clientId,
    required String lawyerId,
    required double amount,
    required String caseNumber,
  });

  Future<void> submitClientPayment({
    required String caseId,
    required String clientId,
    required String lawyerId,
    required double amount,
    required String method,
    required String caseNumber,
  });
}
