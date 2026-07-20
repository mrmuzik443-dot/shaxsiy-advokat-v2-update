import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shaxsiy_advokat_v2/features/case/data/constants/case_collections.dart';
import 'package:shaxsiy_advokat_v2/features/payment/data/models/case_payment.dart';

/// Read/write access to the append-only `payments` ledger.
///
/// Single source of truth for payment transactions. The case document keeps
/// summary fields only; this collection powers revenue/monthly/top-lawyer
/// statistics via simple Firestore queries (no collection joins).
class FirestorePaymentLedgerRepository {
  FirestorePaymentLedgerRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _payments =>
      _firestore.collection(CaseCollections.payments);

  Future<void> record(CasePayment payment) async {
    await _payments.doc(payment.id).set(payment.toFirestore());
  }

  Stream<List<CasePayment>> watchLawyerPayments(String lawyerId) {
    return _payments
        .where('lawyerId', isEqualTo: lawyerId)
        .snapshots()
        .map(_mapSnapshot);
  }

  Stream<List<CasePayment>> watchClientPayments(String clientId) {
    return _payments
        .where('clientId', isEqualTo: clientId)
        .snapshots()
        .map(_mapSnapshot);
  }

  Stream<List<CasePayment>> watchCasePayments(String caseId) {
    return _payments
        .where('caseId', isEqualTo: caseId)
        .snapshots()
        .map(_mapSnapshot);
  }

  List<CasePayment> _mapSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    final payments = snapshot.docs
        .map((doc) => CasePayment.fromFirestore(doc.id, doc.data()))
        .toList();
    payments.sort((a, b) {
      final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });
    return payments;
  }
}
