import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shaxsiy_advokat_v2/features/rating/domain/entities/case_rating.dart';

class CaseRatingMapper {
  static CaseRating fromFirestore(String id, Map<String, dynamic> data) {
    return CaseRating(
      id: id,
      caseId: data['caseId'] as String? ?? '',
      lawyerId: data['lawyerId'] as String? ?? '',
      clientId: data['clientId'] as String? ?? '',
      stars: _readInt(data['stars']),
      review: data['review'] as String? ?? '',
      createdAt: _readDate(data['createdAt']),
    );
  }

  static int _readInt(Object? value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static DateTime? _readDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
