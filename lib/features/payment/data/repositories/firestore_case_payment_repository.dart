import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_exception.dart';
import 'package:shaxsiy_advokat_v2/features/case/data/constants/case_collections.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/services/firestore_notification_writer.dart';
import 'package:shaxsiy_advokat_v2/features/payment/data/constants/payment_status.dart';
import 'package:shaxsiy_advokat_v2/features/payment/data/models/case_payment.dart';
import 'package:shaxsiy_advokat_v2/features/payment/data/repositories/firestore_payment_ledger_repository.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/repositories/case_payment_repository.dart';
import 'package:uuid/uuid.dart';

class FirestoreCasePaymentRepository implements CasePaymentRepository {
  FirestoreCasePaymentRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirestoreNotificationWriter? notificationWriter,
    FirestorePaymentLedgerRepository? ledger,
    Uuid? uuid,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _notificationWriter =
            notificationWriter ?? FirestoreNotificationWriter(),
        _ledger = ledger ?? FirestorePaymentLedgerRepository(),
        _uuid = uuid ?? const Uuid();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FirestoreNotificationWriter _notificationWriter;
  final FirestorePaymentLedgerRepository _ledger;
  final Uuid _uuid;

  @override
  Future<void> requestPayment({
    required String caseId,
    required String lawyerId,
    required String clientId,
    required double amount,
    required String caseNumber,
    String serviceId = '',
    String serviceName = '',
    String comment = '',
  }) async {
    _assertAuthenticated(lawyerId);

    await _firestore.collection(CaseCollections.legalRequests).doc(caseId).update({
      'paymentStatus': PaymentStatus.requested,
      'paymentAmount': amount,
      'agreedPrice': amount,
      'paymentRequestedAt': FieldValue.serverTimestamp(),
      'paymentRequestedBy': lawyerId,
      'paymentServiceId': serviceId,
      'paymentServiceName': serviceName,
      'paymentComment': comment,
      'lastActivity': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Append-only payment request record; this is the single source of
    // truth for the payment history entry ("Requested") and never
    // overwrites earlier records.
    await _ledger.record(
      CasePayment(
        id: _uuid.v4(),
        caseId: caseId,
        caseNumber: caseNumber,
        clientId: clientId,
        lawyerId: lawyerId,
        amount: amount,
        status: PaymentStatus.pending,
        method: '',
        serviceId: serviceId,
        serviceName: serviceName,
        comment: comment,
        createdBy: 'lawyer',
        requestedBy: lawyerId,
        requestedAt: DateTime.now(),
      ),
    );

    await _notificationWriter.notifyPaymentRequested(
      clientId: clientId,
      caseId: caseId,
      caseNumber: caseNumber,
      amount: amount,
    );
  }

  @override
  Future<void> completePayment({
    required String caseId,
    required String clientId,
    required String lawyerId,
    required double amount,
    required String caseNumber,
  }) async {
    _assertAuthenticated(clientId);

    await _firestore.collection(CaseCollections.legalRequests).doc(caseId).update({
      'paymentStatus': PaymentStatus.paid,
      'paymentPaidAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await _notificationWriter.notifyPaymentCompleted(
      lawyerId: lawyerId,
      caseId: caseId,
      caseNumber: caseNumber,
      amount: amount,
    );
  }

  @override
  Future<void> submitClientPayment({
    required String caseId,
    required String clientId,
    required String lawyerId,
    required double amount,
    required String method,
    required String caseNumber,
  }) async {
    _assertAuthenticated(clientId);

    final docRef =
        _firestore.collection(CaseCollections.legalRequests).doc(caseId);

    var resultStatus = PaymentStatus.requested;
    var serviceId = '';
    var serviceName = '';

    await _firestore.runTransaction<void>((tx) async {
      final snapshot = await tx.get(docRef);
      if (!snapshot.exists) {
        throw const AuthException('Ish topilmadi.');
      }

      final data = snapshot.data() ?? <String, dynamic>{};
      final agreed = (data['paymentAmount'] as num?)?.toDouble() ?? 0;
      final previouslyPaid = (data['paidAmount'] as num?)?.toDouble() ?? 0;
      final updatedPaid = previouslyPaid + amount;
      final isFullyPaid = agreed > 0 && updatedPaid >= agreed;
      resultStatus =
          isFullyPaid ? PaymentStatus.paid : PaymentStatus.requested;
      serviceId = data['paymentServiceId'] as String? ?? '';
      serviceName = data['paymentServiceName'] as String? ?? '';

      tx.update(docRef, {
        'paidAmount': updatedPaid,
        'paymentMethod': method,
        'paymentStatus': resultStatus,
        'paymentPaidAt': FieldValue.serverTimestamp(),
        'lastPaymentAmount': amount,
        'lastActivity': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    // Append the transaction to the payments ledger (single source of truth
    // for revenue/monthly/top-lawyer statistics).
    await _ledger.record(
      CasePayment(
        id: _uuid.v4(),
        caseId: caseId,
        caseNumber: caseNumber,
        clientId: clientId,
        lawyerId: lawyerId,
        amount: amount,
        status: resultStatus,
        method: method,
        serviceId: serviceId,
        serviceName: serviceName,
        createdBy: 'client',
        requestedBy: lawyerId,
        paidAt: DateTime.now(),
        paymentMethod: method,
      ),
    );

    await _notificationWriter.notifyPaymentCompleted(
      lawyerId: lawyerId,
      caseId: caseId,
      caseNumber: caseNumber,
      amount: amount,
    );
  }

  void _assertAuthenticated(String expectedUserId) {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid != expectedUserId) {
      throw const AuthException('Foydalanuvchi avtorizatsiyadan o\'tmagan.');
    }
  }
}
