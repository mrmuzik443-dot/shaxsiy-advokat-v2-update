abstract class LawyerRatingCalculator {
  ({double averageRating, int reviewCount, double rating}) nextValues({
    required double currentAverageRating,
    required int currentReviewCount,
    required int newStars,
  });
}

class DefaultLawyerRatingCalculator implements LawyerRatingCalculator {
  @override
  ({double averageRating, int reviewCount, double rating}) nextValues({
    required double currentAverageRating,
    required int currentReviewCount,
    required int newStars,
  }) {
    final reviewCount = currentReviewCount + 1;
    final averageRating =
        ((currentAverageRating * currentReviewCount) + newStars) / reviewCount;

    return (
      averageRating: double.parse(averageRating.toStringAsFixed(2)),
      reviewCount: reviewCount,
      rating: double.parse(averageRating.toStringAsFixed(2)),
    );
  }
}
