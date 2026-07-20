import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_exception.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/constants/case_status.dart';
import 'package:shaxsiy_advokat_v2/features/case/data/constants/case_collections.dart';
import 'package:shaxsiy_advokat_v2/features/case/data/models/accept_case_result.dart';
import 'package:shaxsiy_advokat_v2/features/case/data/utils/case_number_formatter.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request_status.dart';
import 'package:shaxsiy_advokat_v2/features/payment/data/constants/payment_status.dart';

class AcceptLegalRequestCaseService {
  AcceptLegalRequestCaseService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  Future<AcceptCaseResult> acceptAndCreateCase({
    required String requestId,
    required String lawyerId,
    required String lawyerName,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid != lawyerId) {
      throw const AuthException('Foydalanuvchi avtorizatsiyadan o\'tmagan.');
    }

    final requestRef =
        _firestore.collection(CaseCollections.legalRequests).doc(requestId);

    String? caseNumber;
    String? clientId;
    var accepted = false;

    await _firestore.runTransaction((transaction) async {
      final requestSnapshot = await transaction.get(requestRef);
      if (!requestSnapshot.exists) {
        throw const AuthException('Murojaat topilmadi.');
      }

      final requestData = requestSnapshot.data()!;
      final status = requestData['status'] as String? ?? '';
      // Accept both direct-hire ("pending") and marketplace
      // ("waiting_for_offers") requests. Any other status is already handled.
      if (status != LegalRequestStatus.pending &&
          status != LegalRequestStatus.waitingForOffers) {
        return;
      }

      clientId = requestData['clientId'] as String? ?? '';
      if (clientId == null || clientId!.isEmpty) {
        return;
      }

      // Read the lawyer's phone so it can be denormalized onto the case doc
      // (must happen before any transaction write).
      final lawyerRef =
          _firestore.collection('lawyers').doc(lawyerId);
      final lawyerSnapshot = await transaction.get(lawyerRef);
      final lawyerPhone = lawyerSnapshot.data()?['phone'] as String? ?? '';

      final counterRef = _firestore
          .collection(CaseCounterPaths.collection)
          .doc(CaseCounterPaths.caseNumberDocument);
      final counterSnapshot = await transaction.get(counterRef);
      final lastNumber =
          (counterSnapshot.data()?['lastNumber'] as num?)?.toInt() ?? 0;
      final nextNumber = lastNumber + 1;
      caseNumber = CaseNumberFormatter.format(nextNumber);

      transaction.set(
        counterRef,
        {'lastNumber': nextNumber},
        SetOptions(merge: true),
      );

      transaction.update(requestRef, {
        'status': CaseStatus.active,
        'lawyerId': lawyerId,
        'lawyerName': lawyerName,
        'lawyerPhone': lawyerPhone,
        'caseNumber': caseNumber,
        'paymentStatus': PaymentStatus.pending,
        'acceptedAt': FieldValue.serverTimestamp(),
        'lastActivity': FieldValue.serverTimestamp(),
        'unreadClient': 0,
        'unreadLawyer': 0,
        'isArchived': false,
        'isDeleted': false,
        // CRM/Admin/Analytics bookkeeping: the accepting lawyer is both
        // "invited" (received the case) and "assigned" (worked on it).
        'invitedLawyerIds': FieldValue.arrayUnion([lawyerId]),
        'assignedLawyerIds': FieldValue.arrayUnion([lawyerId]),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      accepted = true;
    });

    if (!accepted ||
        caseNumber == null ||
        clientId == null ||
        clientId!.isEmpty) {
      return const AcceptCaseResult.skipped();
    }

    return AcceptCaseResult(
      created: true,
      caseId: requestId,
      caseNumber: caseNumber,
      clientId: clientId,
      requestId: requestId,
    );
  }
}
