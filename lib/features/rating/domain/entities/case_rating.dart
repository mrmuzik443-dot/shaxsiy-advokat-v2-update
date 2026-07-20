class CaseRating {
  const CaseRating({
    required this.id,
    required this.caseId,
    required this.lawyerId,
    required this.clientId,
    required this.stars,
    required this.review,
    this.createdAt,
  });

  final String id;
  final String caseId;
  final String lawyerId;
  final String clientId;
  final int stars;
  final String review;
  final DateTime? createdAt;
}
