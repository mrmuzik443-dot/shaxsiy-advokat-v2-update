import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_exception.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/constants/case_status.dart';
import 'package:shaxsiy_advokat_v2/features/case/data/constants/case_collections.dart';
import 'package:shaxsiy_advokat_v2/features/case_completion/domain/repositories/case_completion_repository.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/services/firestore_notification_writer.dart';
import 'package:shaxsiy_advokat_v2/features/payment/data/constants/payment_status.dart';

class FirestoreCaseCompletionRepository implements CaseCompletionRepository {
  FirestoreCaseCompletionRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirestoreNotificationWriter? notificationWriter,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _notificationWriter =
            notificationWriter ?? FirestoreNotificationWriter();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FirestoreNotificationWriter _notificationWriter;

  @override
  Future<void> completeCase({
    required String caseId,
    required String completedBy,
    required String clientId,
    required String lawyerId,
    required String caseNumber,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid != completedBy) {
      throw const AuthException('Foydalanuvchi avtorizatsiyadan o\'tmagan.');
    }
    if (completedBy != clientId && completedBy != lawyerId) {
      throw const AuthException('Faqat ish ishtirokchilari yakunlay oladi.');
    }

    final caseRef =
        _firestore.collection(CaseCollections.legalRequests).doc(caseId);
    final caseSnapshot = await caseRef.get();
    if (!caseSnapshot.exists) {
      throw const AuthException('Ish topilmadi.');
    }

    final data = caseSnapshot.data()!;
    final status = data['status'] as String? ?? '';
    if (status == CaseStatus.completed ||
        status == CaseStatus.completedLegacy) {
      throw const AuthException('Ish allaqachon yakunlangan.');
    }

    final paymentStatus = data['paymentStatus'] as String? ?? '';
    if (paymentStatus != PaymentStatus.paid) {
      throw const AuthException('To\'lov amalga oshirilmaguncha ish yakunlanmaydi.');
    }

    await caseRef.update({
      'status': CaseStatus.completed,
      'completedAt': FieldValue.serverTimestamp(),
      'closedAt': FieldValue.serverTimestamp(),
      'completedBy': completedBy,
      'lastActivity': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final receiverId = completedBy == lawyerId ? clientId : lawyerId;
    await _notificationWriter.notifyCaseCompleted(
      receiverId: receiverId,
      caseId: caseId,
      caseNumber: caseNumber,
      completedByClient: completedBy == clientId,
    );
  }
}
