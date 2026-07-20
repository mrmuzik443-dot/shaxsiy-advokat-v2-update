import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_exception.dart';
import 'package:shaxsiy_advokat_v2/features/case/data/constants/case_collections.dart';
import 'package:shaxsiy_advokat_v2/features/case/data/services/accept_legal_request_case_service.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/data/mappers/legal_request_mapper.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request_status.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request_type.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/repositories/lawyer_legal_request_repository.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/services/firestore_notification_writer.dart';

class FirestoreLawyerLegalRequestRepository
    implements LawyerLegalRequestRepository {
  FirestoreLawyerLegalRequestRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    AcceptLegalRequestCaseService? acceptCaseService,
    FirestoreNotificationWriter? notificationWriter,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _acceptCaseService =
            acceptCaseService ?? AcceptLegalRequestCaseService(),
        _notificationWriter =
            notificationWriter ?? FirestoreNotificationWriter();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final AcceptLegalRequestCaseService _acceptCaseService;
  final FirestoreNotificationWriter _notificationWriter;

  static const _collection = CaseCollections.legalRequests;

  CollectionReference<Map<String, dynamic>> get _requests =>
      _firestore.collection(_collection);

  @override
  Stream<List<LegalRequest>> watchPendingRequests() {
    final lawyerId = _auth.currentUser?.uid;

    return _requests
        .where('status', whereIn: [
          LegalRequestStatus.pending,
          LegalRequestStatus.waitingForOffers,
        ])
        .snapshots()
        .map((snapshot) {
      final requests = snapshot.docs
          .map((doc) => LegalRequestMapper.fromFirestore(doc.id, doc.data()))
          .where((request) => _isVisiblePendingRequest(request, lawyerId))
          .toList();

      requests.sort(_compareByCreatedAtDesc);
      return requests;
    }).transform(
      StreamTransformer<List<LegalRequest>, List<LegalRequest>>.fromHandlers(
        handleData: (data, sink) => sink.add(data),
        handleError: (_, _, sink) => sink.add(const []),
      ),
    );
  }

  bool _isVisiblePendingRequest(LegalRequest request, String? lawyerId) {
    if (request.lawyerId != null) return false;

    // A lawyer who already declined this request must never see it again,
    // even if it is later reassigned/republished.
    if (lawyerId != null && request.rejectedLawyerIds.contains(lawyerId)) {
      return false;
    }

    if (request.isPublic) return true;

    if (request.isDirect) {
      return lawyerId != null && request.targetLawyerId == lawyerId;
    }

    return true;
  }

  Future<void> _assertLawyerCanActOnRequest({
    required String requestId,
    required String lawyerId,
  }) async {
    final snapshot = await _requests.doc(requestId).get();
    if (!snapshot.exists) {
      throw const AuthException('Murojaat topilmadi.');
    }

    final data = snapshot.data()!;
    final requestType =
        data['requestType'] as String? ?? LegalRequestTypes.public;

    if (requestType == LegalRequestTypes.direct) {
      final targetLawyerId = data['targetLawyerId'] as String? ?? '';
      if (targetLawyerId != lawyerId) {
        throw const AuthException('Ushbu murojaat sizga yuborilmagan.');
      }
    }
  }

  int _compareByCreatedAtDesc(LegalRequest a, LegalRequest b) {
    final aTime = a.createdAt;
    final bTime = b.createdAt;
    if (aTime == null && bTime == null) return 0;
    if (aTime == null) return 1;
    if (bTime == null) return -1;
    return bTime.compareTo(aTime);
  }

  @override
  Future<void> acceptRequest({
    required String requestId,
    required String lawyerId,
    required String lawyerName,
  }) async {
    await _assertLawyerCanActOnRequest(
      requestId: requestId,
      lawyerId: lawyerId,
    );

    final result = await _acceptCaseService.acceptAndCreateCase(
      requestId: requestId,
      lawyerId: lawyerId,
      lawyerName: lawyerName,
    );

    if (!result.created ||
        result.clientId == null ||
        result.caseId == null ||
        result.caseNumber == null) {
      return;
    }

    await _notificationWriter.notifyRequestAccepted(
      clientId: result.clientId!,
      requestId: requestId,
      caseId: result.caseId!,
      caseNumber: result.caseNumber!,
    );
  }

  @override
  Future<void> rejectRequest({
    required String requestId,
    required String lawyerId,
  }) async {
    await _assertLawyerCanActOnRequest(
      requestId: requestId,
      lawyerId: lawyerId,
    );

    final requestSnapshot = await _requests.doc(requestId).get();
    if (!requestSnapshot.exists) {
      throw const AuthException('Murojaat topilmadi.');
    }

    final data = requestSnapshot.data()!;
    final clientId = data['clientId'] as String? ?? '';
    final requestType =
        data['requestType'] as String? ?? LegalRequestTypes.public;

    if (requestType == LegalRequestTypes.direct) {
      // Private request: the client must NOT lose it. Keep the case in the
      // client cabinet, remember this lawyer so it is never re-offered to them,
      // and clear the target so the client can pick a new lawyer.
      await _updateRequest(
        requestId: requestId,
        lawyerId: lawyerId,
        data: {
          'status': LegalRequestStatus.lawyerRejected,
          'rejectedLawyerIds': FieldValue.arrayUnion([lawyerId]),
          'rejectedBy': lawyerId,
          'rejectedAt': FieldValue.serverTimestamp(),
          'targetLawyerId': FieldValue.delete(),
          'targetLawyerName': FieldValue.delete(),
          'targetLawyerPhoto': FieldValue.delete(),
          'lastActivity': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
      );
    } else {
      await _updateRequest(
        requestId: requestId,
        lawyerId: lawyerId,
        data: {
          'status': LegalRequestStatus.rejected,
          'rejectedLawyerIds': FieldValue.arrayUnion([lawyerId]),
          'rejectedBy': lawyerId,
          'rejectedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
      );
    }

    if (clientId.isEmpty) return;

    await _notificationWriter.notifyRequestRejected(
      clientId: clientId,
      requestId: requestId,
    );
  }

  Future<void> _updateRequest({
    required String requestId,
    required String lawyerId,
    required Map<String, dynamic> data,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid != lawyerId) {
      throw const AuthException('Foydalanuvchi avtorizatsiyadan o\'tmagan.');
    }

    await _requests.doc(requestId).update(data);
  }
}
