class AcceptCaseResult {
  const AcceptCaseResult({
    required this.created,
    this.caseId,
    this.caseNumber,
    this.clientId,
    this.requestId,
  });

  const AcceptCaseResult.skipped()
      : created = false,
        caseId = null,
        caseNumber = null,
        clientId = null,
        requestId = null;

  final bool created;
  final String? caseId;
  final String? caseNumber;
  final String? clientId;
  final String? requestId;
}
