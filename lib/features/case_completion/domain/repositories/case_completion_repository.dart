abstract class CaseCompletionRepository {
  Future<void> completeCase({
    required String caseId,
    required String completedBy,
    required String clientId,
    required String lawyerId,
    required String caseNumber,
  });
}
