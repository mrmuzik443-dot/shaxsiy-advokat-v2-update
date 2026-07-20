import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shaxsiy_advokat_v2/core/constants/user_roles.dart';
import 'package:shaxsiy_advokat_v2/core/utils/phone_formatter.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_exception.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/models/user_document.dart';

class FirestoreUserRepository {
  FirestoreUserRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const _usersCollection = 'users';
  static const _fallbackName = 'Foydalanuvchi';

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(_usersCollection);

  Future<UserDocument?> findByPhone(String phone) async {
    try {
      final normalizedPhone = PhoneFormatter.normalize(phone);
      final snapshot = await _users
          .where('phone', isEqualTo: normalizedPhone)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        return null;
      }

      final doc = snapshot.docs.first;
      return UserDocument.fromFirestore(doc.id, doc.data());
    } on FirebaseException catch (error) {
      throw AuthException(
        'Foydalanuvchini qidirishda xatolik yuz berdi.',
        cause: error,
      );
    } catch (error) {
      throw AuthException(
        'Foydalanuvchini qidirishda xatolik yuz berdi.',
        cause: error,
      );
    }
  }

  Future<String> createOrUpdateClient({
    required String firstName,
    required String lastName,
    required String phone,
  }) async {
    try {
      final normalizedPhone = PhoneFormatter.normalize(phone);
      final existing = await findByPhone(normalizedPhone);
      final authUid = _auth.currentUser?.uid;
      final documentId = existing?.id ?? authUid ?? _users.doc().id;
      final isNewUser = existing == null;

      // Password fields are intentionally omitted so merge never wipes
      // passwordHash / passwordUpdatedAt / lastPasswordChange if present.
      // TODO(security-password): Password writes belong in PasswordAuthService.
      final data = <String, dynamic>{
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'phone': normalizedPhone,
        'role': UserRoles.client,
        'isVerified': false,
        'status': 'active',
        'photoUrl': '',
        'language': 'uz',
        'updatedAt': FieldValue.serverTimestamp(),
        'lastLogin': FieldValue.serverTimestamp(),
      };

      if (isNewUser) {
        data['createdAt'] = FieldValue.serverTimestamp();
      }

      await _users.doc(documentId).set(data, SetOptions(merge: true));
      return documentId;
    } on AuthException {
      rethrow;
    } on FirebaseException catch (error) {
      throw AuthException(
        'Foydalanuvchini saqlashda xatolik yuz berdi.',
        cause: error,
      );
    } catch (error) {
      throw AuthException(
        'Foydalanuvchini saqlashda xatolik yuz berdi.',
        cause: error,
      );
    }
  }

  Future<void> updateLastLogin({
    required String phone,
    String? userDocumentId,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw const AuthException(
          'Tizimga kirishda xatolik yuz berdi.',
        );
      }

      final uid = user.uid;
      final normalizedPhone = PhoneFormatter.normalize(phone);
      final existing = await findByPhone(normalizedPhone);
      final sourceDocumentId = userDocumentId ?? existing?.id;

      if (sourceDocumentId != null && sourceDocumentId != uid) {
        await _migrateUserDocument(
          sourceDocumentId: sourceDocumentId,
          targetDocumentId: uid,
        );
      }

      final authUidCandidates = <String>{uid};
      if (sourceDocumentId != null) {
        authUidCandidates.add(sourceDocumentId);
      }

      await _users.doc(uid).set(
        {
          if (existing != null) ...existing.toRegistrationMap(),
          'phone': normalizedPhone,
          'authUids': FieldValue.arrayUnion(authUidCandidates.toList()),
          'updatedAt': FieldValue.serverTimestamp(),
          'lastLogin': FieldValue.serverTimestamp(),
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

  Future<UserDocument?> getCurrentUserDocument() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;

    try {
      final snapshot = await _users.doc(uid).get();
      if (!snapshot.exists) return null;
      return UserDocument.fromFirestore(snapshot.id, snapshot.data()!);
    } on FirebaseException catch (error) {
      throw AuthException(
        'Foydalanuvchi ma\'lumotlarini olishda xatolik yuz berdi.',
        cause: error,
      );
    }
  }

  Stream<String> watchUserFirstName() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      return Stream.value(_fallbackName);
    }

    return _users.doc(uid).snapshots().map((snapshot) {
      if (!snapshot.exists) {
        return _fallbackName;
      }

      final firstName = snapshot.data()?['firstName'];
      if (firstName is String && firstName.trim().isNotEmpty) {
        return firstName.trim();
      }

      return _fallbackName;
    });
  }

  Future<void> _migrateUserDocument({
    required String sourceDocumentId,
    required String targetDocumentId,
  }) async {
    final sourceSnapshot = await _users.doc(sourceDocumentId).get();
    if (!sourceSnapshot.exists) {
      return;
    }

    final sourceData = sourceSnapshot.data()!;
    final sourceAuthUids = (sourceData['authUids'] as List?)
            ?.whereType<String>()
            .toList() ??
        <String>[];
    final mergedAuthUids = {
      ...sourceAuthUids,
      sourceDocumentId,
      targetDocumentId,
    }.toList();

    await _users.doc(targetDocumentId).set(
      {
        ...sourceData,
        'authUids': FieldValue.arrayUnion(mergedAuthUids),
      },
      SetOptions(merge: true),
    );

    if (sourceDocumentId != targetDocumentId) {
      await _users.doc(sourceDocumentId).delete();
    }
  }
}
