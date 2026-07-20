import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_exception.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/constants/case_status.dart';
import 'package:shaxsiy_advokat_v2/features/case/data/constants/case_collections.dart';
import 'package:shaxsiy_advokat_v2/features/rating/data/constants/rating_collections.dart';
import 'package:shaxsiy_advokat_v2/features/rating/data/services/lawyer_rating_calculator.dart';
import 'package:shaxsiy_advokat_v2/features/rating/domain/repositories/rating_repository.dart';
import 'package:uuid/uuid.dart';

class FirestoreRatingRepository implements RatingRepository {
  FirestoreRatingRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    LawyerRatingCalculator? ratingCalculator,
    Uuid? uuid,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _ratingCalculator =
            ratingCalculator ?? DefaultLawyerRatingCalculator(),
        _uuid = uuid ?? const Uuid();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final LawyerRatingCalculator _ratingCalculator;
  final Uuid _uuid;

  CollectionReference<Map<String, dynamic>> get _ratings =>
      _firestore.collection(RatingCollections.ratings);

  @override
  Stream<bool> watchHasRatingForCase(String caseId) {
    if (caseId.isEmpty) return Stream.value(false);

    return _ratings
        .where('caseId', isEqualTo: caseId)
        .limit(1)
        .snapshots()
        .map((snapshot) => snapshot.docs.isNotEmpty);
  }

  @override
  Future<void> submitRating({
    required String caseId,
    required String lawyerId,
    required String clientId,
    required int stars,
    required String review,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid != clientId) {
      throw const AuthException('Faqat mijoz baho bera oladi.');
    }
    if (uid == lawyerId) {
      throw const AuthException('Advokat o\'ziga baho bera olmaydi.');
    }
    if (stars < 1 || stars > 5) {
      throw const AuthException('Baho 1 dan 5 gacha bo\'lishi kerak.');
    }

    final existingRating = await _ratings
        .where('caseId', isEqualTo: caseId)
        .limit(1)
        .get();
    if (existingRating.docs.isNotEmpty) {
      throw const AuthException('Ushbu ish uchun baho allaqachon berilgan.');
    }

    final caseRef =
        _firestore.collection(CaseCollections.legalRequests).doc(caseId);
    final caseSnapshot = await caseRef.get();
    if (!caseSnapshot.exists) {
      throw const AuthException('Ish topilmadi.');
    }

    final caseData = caseSnapshot.data()!;
    final caseStatus = caseData['status'] as String? ?? '';
    if (caseStatus != CaseStatus.completed &&
        caseStatus != CaseStatus.completedLegacy) {
      throw const AuthException('Ish yakunlangandan keyin baho berish mumkin.');
    }

    final caseClientId = caseData['clientId'] as String? ?? '';
    if (caseClientId != clientId) {
      throw const AuthException('Faqat ish mijozi baho bera oladi.');
    }

    final lawyerRef =
        _firestore.collection(RatingCollections.lawyers).doc(lawyerId);
    final lawyerSnapshot = await lawyerRef.get();
    if (!lawyerSnapshot.exists) {
      throw const AuthException('Advokat profili topilmadi.');
    }

    final lawyerData = lawyerSnapshot.data()!;
    final currentAverage =
        _readDouble(lawyerData['averageRating'] ?? lawyerData['rating']);
    final currentReviewCount = _readInt(lawyerData['reviewCount']);

    final next = _ratingCalculator.nextValues(
      currentAverageRating: currentAverage,
      currentReviewCount: currentReviewCount,
      newStars: stars,
    );

    final ratingId = _uuid.v4();
    final ratingRef = _ratings.doc(ratingId);

    await _firestore.runTransaction((transaction) async {
      transaction.set(ratingRef, {
        'id': ratingId,
        'caseId': caseId,
        'lawyerId': lawyerId,
        'clientId': clientId,
        'stars': stars,
        'review': review.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      transaction.update(lawyerRef, {
        'averageRating': next.averageRating,
        'reviewCount': next.reviewCount,
        'rating': next.rating,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  static int _readInt(Object? value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static double _readDouble(Object? value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }
}
