import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/constants/case_status.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/models/cabinet_document.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/models/legal_case.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/repositories/cabinet_repository.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/utils/cabinet_stream_utils.dart';
import 'package:shaxsiy_advokat_v2/features/case/data/constants/case_collections.dart';

class FirestoreCabinetRepository implements CabinetRepository {
  FirestoreCabinetRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const _lawyersCollection = 'lawyers';

  static const _cabinetStatuses = CaseStatus.queryValues;

  Future<bool> _isLawyer(String userId) async {
    final snapshot =
        await _firestore.collection(_lawyersCollection).doc(userId).get();
    return snapshot.exists;
  }

  Query<Map<String, dynamic>> _requestsQueryForUser({
    required String userId,
    required bool isLawyer,
  }) {
    final field = isLawyer ? 'lawyerId' : 'clientId';

    return _firestore
        .collection(CaseCollections.legalRequests)
        .where(field, isEqualTo: userId)
        .where('status', whereIn: _cabinetStatuses);
  }

  @override
  Stream<List<LegalCase>> watchUserCases() {
    return _auth.authStateChanges().asyncExpand((user) {
      final userId = user?.uid;
      if (userId == null) {
        return Stream.value(const <LegalCase>[]);
      }

      return Stream.fromFuture(_isLawyer(userId)).asyncExpand((isLawyer) {
        return _requestsQueryForUser(userId: userId, isLawyer: isLawyer)
            .snapshots()
            .map((snapshot) {
          final cases = snapshot.docs
              .map((doc) => LegalCase.fromFirestore(doc.id, doc.data()))
              .toList();

          cases.sort((a, b) {
            final aDate = a.createdAt ?? a.updatedAt;
            final bDate = b.createdAt ?? b.updatedAt;
            return bDate.compareTo(aDate);
          });

          return cases;
        });
      });
    });
  }

  @override
  Stream<LegalCase?> watchCase(String caseId) {
    return _firestore
        .collection(CaseCollections.legalRequests)
        .doc(caseId)
        .snapshots()
        .map((snapshot) {
      if (!snapshot.exists) return null;

      final data = snapshot.data()!;
      final status = data['status'] as String? ?? '';
      if (!_cabinetStatuses.contains(status)) return null;

      return LegalCase.fromFirestore(snapshot.id, data);
    });
  }

  @override
  Stream<List<CabinetDocument>> watchUserDocuments() {
    return _auth.authStateChanges().asyncExpand((user) {
      final userId = user?.uid;
      if (userId == null) {
        return Stream.value(const <CabinetDocument>[]);
      }

      return Stream.fromFuture(_isLawyer(userId)).asyncExpand((isLawyer) {
        return _requestsQueryForUser(userId: userId, isLawyer: isLawyer)
            .snapshots()
            .map((snapshot) {
          final documents = <CabinetDocument>[];

          for (final doc in snapshot.docs) {
            final data = doc.data();
            final caseCreatedAt = _readDate(
              data['createdAt'] ?? data['updatedAt'],
            );
            final attachments =
                (data['files'] as List?) ?? (data['attachments'] as List?) ?? [];

            for (final raw in attachments) {
              if (raw is! Map) continue;
              final attachment = Map<String, dynamic>.from(raw);
              final fileName = attachment['fileName'] as String? ?? 'Hujjat';
              final mimeType = attachment['mimeType'] as String?;

              if (!CabinetDocument.isSupportedType(fileName, mimeType)) {
                continue;
              }

              documents.add(
                CabinetDocument.fromCaseAttachment(
                  caseId: doc.id,
                  data: attachment,
                  caseCreatedAt: caseCreatedAt,
                ),
              );
            }
          }

          documents.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return documents;
        });
      });
    }).emitFallbackOnError(const <CabinetDocument>[]);
  }

  @override
  Future<void> setCasePinned({
    required String caseId,
    required bool isPinned,
  }) async {
    await _firestore
        .collection(CaseCollections.legalRequests)
        .doc(caseId)
        .update({
      'isPinned': isPinned,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static DateTime _readDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.now();
  }
}
