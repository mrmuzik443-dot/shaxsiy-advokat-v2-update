import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shaxsiy_advokat_v2/core/utils/phone_formatter.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_exception.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/lawyer_firestore_mapper.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/lawyer_status.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_profile.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_registration_data.dart';
import 'package:shaxsiy_advokat_v2/models/lawyer.dart';

class FirestoreLawyerRepository {
  FirestoreLawyerRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const _collection = 'lawyers';

  CollectionReference<Map<String, dynamic>> get _lawyers =>
      _firestore.collection(_collection);

  Query<Map<String, dynamic>> get _approvedLawyersQuery => _lawyers
      .where('status', isEqualTo: LawyerStatus.approved);

  Query<Map<String, dynamic>> get _pendingLawyersQuery => _lawyers
      .where('status', isEqualTo: LawyerStatus.pending)
      .orderBy('createdAt', descending: true);

  Stream<List<Lawyer>> watchLawyers() {
    return _watchApprovedLawyers();
  }

  Stream<List<Lawyer>> watchRecommendedLawyers({int limit = 10}) {
    return _watchApprovedLawyers(limit: limit);
  }

  Stream<List<Lawyer>> _watchApprovedLawyers({int? limit}) {
    var query = _approvedLawyersQuery;
    if (limit != null) {
      query = query.limit(limit);
    }

    return query.snapshots().transform(
      StreamTransformer<QuerySnapshot<Map<String, dynamic>>, List<Lawyer>>.fromHandlers(
        handleData: (snapshot, sink) => sink.add(_mapLawyers(snapshot)),
        handleError: (error, stackTrace, sink) => sink.add(const []),
      ),
    );
  }

  Stream<List<LawyerProfile>> watchPendingLawyers() {
    return _pendingLawyersQuery.snapshots().map(_mapProfiles);
  }

  Stream<LawyerProfile?> watchLawyerProfile(String uid) {
    return _lawyers.doc(uid).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;
      return LawyerProfile.fromFirestore(snapshot.id, snapshot.data()!);
    });
  }

  Stream<LawyerProfile?> watchApprovedLawyerProfile(String uid) {
    return _lawyers.doc(uid).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;
      final profile = LawyerProfile.fromFirestore(snapshot.id, snapshot.data()!);
      if (!profile.isApproved) return null;
      return profile;
    });
  }

  Future<LawyerProfile?> findByPhone(String phone) async {
    try {
      final normalizedPhone = PhoneFormatter.normalize(phone);
      final snapshot = await _lawyers
          .where('phone', isEqualTo: normalizedPhone)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        return null;
      }

      final doc = snapshot.docs.first;
      return LawyerProfile.fromFirestore(doc.id, doc.data());
    } on FirebaseException catch (error) {
      throw AuthException(
        'Advokatni qidirishda xatolik yuz berdi.',
        cause: error,
      );
    } catch (error) {
      throw AuthException(
        'Advokatni qidirishda xatolik yuz berdi.',
        cause: error,
      );
    }
  }

  Future<void> updateLastLogin({required String phone}) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw const AuthException(
          'Tizimga kirishda xatolik yuz berdi.',
        );
      }

      final normalizedPhone = PhoneFormatter.normalize(phone);

      await _lawyers.doc(user.uid).set(
        {
          'phone': normalizedPhone,
          'lastLogin': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } on AuthException {
      rethrow;
    } on FirebaseException catch (error) {
      throw AuthException(
        'Kirish vaqtini yangilashda xatolik yuz berdi.',
        cause: error,
      );
    } catch (error) {
      throw AuthException(
        'Kirish vaqtini yangilashda xatolik yuz berdi.',
        cause: error,
      );
    }
  }

  Future<LawyerProfile?> getLawyerProfile(String uid) async {
    try {
      final snapshot = await _lawyers.doc(uid).get();
      if (!snapshot.exists) return null;
      return LawyerProfile.fromFirestore(snapshot.id, snapshot.data()!);
    } on FirebaseException catch (error) {
      throw AuthException(
        'Advokat ma\'lumotlarini olishda xatolik yuz berdi.',
        cause: error,
      );
    }
  }

  Future<void> createMinimalLawyer({
    required String uid,
    required String firstName,
    required String lastName,
    required String phone,
  }) async {
    try {
      final payload = LawyerFirestoreMapper.minimalLawyerPayload(
        uid: uid,
        firstName: firstName,
        lastName: lastName,
        phone: PhoneFormatter.normalize(phone),
      );

      await _lawyers.doc(uid).set(payload, SetOptions(merge: false));
    } on FirebaseException catch (error) {
      throw AuthException(
        'Advokat ma\'lumotlarini saqlashda xatolik yuz berdi.',
        cause: error,
      );
    } catch (error) {
      throw AuthException(
        'Advokat ma\'lumotlarini saqlashda xatolik yuz berdi.',
        cause: error,
      );
    }
  }

  Future<void> completeLawyerProfile({
    required String uid,
    required LawyerRegistrationData data,
  }) async {
    try {
      final payload =
          LawyerFirestoreMapper.completeLawyerProfilePayload(data);

      await _lawyers.doc(uid).set(payload, SetOptions(merge: true));
    } on FirebaseException catch (error) {
      throw AuthException(
        'Advokat profilini saqlashda xatolik yuz berdi.',
        cause: error,
      );
    } catch (error) {
      throw AuthException(
        'Advokat profilini saqlashda xatolik yuz berdi.',
        cause: error,
      );
    }
  }

  /// Partial merge-update of the lawyer document from the profile editor.
  ///
  /// Unlike [completeLawyerProfile] this never clobbers rating / review /
  /// completedCases / status / profileCompletion. It only writes the exact
  /// keys provided plus a fresh `updatedAt` server timestamp.
  Future<void> updateLawyerProfile({
    required String uid,
    required Map<String, dynamic> data,
  }) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null || currentUid != uid) {
      throw const AuthException(
        'Profilni faqat egasi tahrirlashi mumkin.',
      );
    }

    try {
      final payload = <String, dynamic>{
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await _lawyers.doc(uid).set(payload, SetOptions(merge: true));
    } on FirebaseException catch (error) {
      throw AuthException(
        'Profilni saqlashda xatolik yuz berdi.',
        cause: error,
      );
    } catch (error) {
      throw AuthException(
        'Profilni saqlashda xatolik yuz berdi.',
        cause: error,
      );
    }
  }

  Future<void> createLawyer({
    required String uid,
    required LawyerRegistrationData data,
  }) async {
    try {
      final payload = LawyerFirestoreMapper.createLawyerPayload(
        uid: uid,
        data: data,
      );

      await _lawyers.doc(uid).set(payload);
    } on FirebaseException catch (error) {
      throw AuthException(
        'Advokat ma\'lumotlarini saqlashda xatolik yuz berdi.',
        cause: error,
      );
    } catch (error) {
      throw AuthException(
        'Advokat ma\'lumotlarini saqlashda xatolik yuz berdi.',
        cause: error,
      );
    }
  }

  Future<void> updateLawyerStatus({
    required String uid,
    required String status,
  }) async {
    try {
      await _lawyers.doc(uid).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      throw AuthException(
        'Advokat holatini yangilashda xatolik yuz berdi.',
        cause: error,
      );
    } catch (error) {
      throw AuthException(
        'Advokat holatini yangilashda xatolik yuz berdi.',
        cause: error,
      );
    }
  }

  Future<void> refreshApprovedLawyers() async {
    try {
      await _approvedLawyersQuery.get();
    } catch (_) {
      // Firestore errors (e.g. missing index) must not crash the UI.
    }
  }

  List<Lawyer> _mapLawyers(QuerySnapshot<Map<String, dynamic>> snapshot) {
    return snapshot.docs.map(_mapLawyer).toList();
  }

  List<LawyerProfile> _mapProfiles(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    return snapshot.docs
        .map((doc) => LawyerProfile.fromFirestore(doc.id, doc.data()))
        .toList();
  }

  Lawyer _mapLawyer(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final profile = LawyerProfile.fromFirestore(doc.id, doc.data());

    return Lawyer(
      id: profile.id,
      firstName: profile.firstName,
      lastName: profile.lastName,
      photoUrl: profile.avatarUrl,
      specialization: profile.specializationsLabel,
      experience: profile.experience,
      rating: profile.rating,
      reviewCount: profile.reviewCount,
      priceFrom: profile.priceFrom,
      region: profile.region,
      district: profile.district,
      city: profile.district,
      isVerified: profile.isVerified,
      isOnline: profile.isOnline,
      status: profile.status,
      services: profile.services,
      completedCases: profile.completedCases,
      profileCompletion: profile.profileCompletion,
    );
  }
}
