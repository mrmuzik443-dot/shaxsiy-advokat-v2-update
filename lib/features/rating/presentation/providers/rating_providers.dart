import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/features/rating/data/repositories/firestore_rating_repository.dart';
import 'package:shaxsiy_advokat_v2/features/rating/domain/repositories/rating_repository.dart';

final ratingRepositoryProvider = Provider<RatingRepository>(
  (ref) => FirestoreRatingRepository(),
);
