import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_exception.dart';
import 'package:shaxsiy_advokat_v2/features/case/data/constants/case_collections.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/data/models/create_legal_request.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/data/models/legal_request_file.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request_status.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request_type.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/repositories/legal_request_repository.dart';

class FirestoreLegalRequestRepository implements LegalRequestRepository {
  FirestoreLegalRequestRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const _collection = CaseCollections.legalRequests;

  @override
  Future<String> createRequest({
    required String requestId,
    required String clientId,
    required String clientName,
    required String clientPhone,
    required String title,
    required String description,
    required String category,
    required List<Map<String, dynamic>> files,
    String requestType = LegalRequestTypes.public,
    String? targetLawyerId,
    String? targetLawyerName,
    String? targetLawyerPhoto,
    double? budget,
    String? currency,
    DateTime? deadline,
    String? region,
    String? district,
    String? meetingType,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid != clientId) {
      throw const AuthException('Foydalanuvchi avtorizatsiyadan o\'tmagan.');
    }

    final fileRecords = files
        .map(
          (file) => LegalRequestFileRecord(
            id: file['id'] as String? ?? '',
            fileName: file['fileName'] as String? ?? '',
            downloadUrl: file['downloadUrl'] as String? ?? '',
            mimeType: file['mimeType'] as String? ?? '',
            storagePath: file['storagePath'] as String? ?? '',
            fileSize: file['fileSize'] as int? ?? 0,
          ),
        )
        .toList();

    final request = CreateLegalRequest(
      id: requestId,
      clientId: clientId,
      clientName: clientName,
      clientPhone: clientPhone,
      title: title,
      description: description,
      category: category,
      files: fileRecords,
      requestType: requestType,
      targetLawyerId: targetLawyerId,
      targetLawyerName: targetLawyerName,
      targetLawyerPhoto: targetLawyerPhoto,
      budget: budget,
      currency: currency,
      deadline: deadline,
      region: region,
      district: district,
      meetingType: meetingType,
    );

    await _firestore.collection(_collection).doc(requestId).set(
          request.toFirestore(),
        );

    return requestId;
  }

  @override
  Future<void> reassignRequest({
    required String requestId,
    required String lawyerId,
    required String lawyerName,
    String? lawyerPhoto,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const AuthException('Foydalanuvchi avtorizatsiyadan o\'tmagan.');
    }

    final ref = _firestore.collection(_collection).doc(requestId);
    final snapshot = await ref.get();
    if (!snapshot.exists) {
      throw const AuthException('Murojaat topilmadi.');
    }

    final data = snapshot.data()!;
    final clientId = data['clientId'] as String? ?? '';
    if (clientId != uid) {
      throw const AuthException('Ushbu murojaatni o\'zgartirishga ruxsat yo\'q.');
    }

    final rejected = (data['rejectedLawyerIds'] as List?)
            ?.map((item) => item?.toString() ?? '')
            .toList() ??
        const <String>[];
    if (rejected.contains(lawyerId)) {
      throw const AuthException(
        'Ushbu advokat murojaatni rad etgan. Boshqa advokatni tanlang.',
      );
    }

    // Re-target the SAME request document; never create a duplicate.
    await ref.update({
      'status': LegalRequestStatus.pending,
      'requestType': LegalRequestTypes.direct,
      'targetLawyerId': lawyerId,
      'targetLawyerName': lawyerName,
      if (lawyerPhoto != null && lawyerPhoto.isNotEmpty)
        'targetLawyerPhoto': lawyerPhoto
      else
        'targetLawyerPhoto': FieldValue.delete(),
      'rejectedBy': FieldValue.delete(),
      // CRM/Admin/Analytics bookkeeping: the newly targeted lawyer has now
      // received this case too.
      'invitedLawyerIds': FieldValue.arrayUnion([lawyerId]),
      'lastActivity': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
