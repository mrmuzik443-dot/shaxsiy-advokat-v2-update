
abstract class RatingRepository {
  Stream<bool> watchHasRatingForCase(String caseId);

  Future<void> submitRating({
    required String caseId,
    required String lawyerId,
    required String clientId,
    required int stars,
    required String review,
  });
}
