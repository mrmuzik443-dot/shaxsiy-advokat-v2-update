import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_exception.dart';
import 'package:shaxsiy_advokat_v2/features/auth/password/domain/password_auth_repository.dart';
import 'package:shaxsiy_advokat_v2/features/auth/password/domain/user_password_fields.dart';

/// Firestore-backed password metadata repository.
///
/// Uses merge updates so existing user documents are never overwritten.
class FirestorePasswordAuthRepository implements PasswordAuthRepository {
  FirestorePasswordAuthRepository({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const _usersCollection = 'users';

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(_usersCollection);

  @override
  Future<UserPasswordFields?> readPasswordFields({
    required String userId,
  }) async {
    try {
      final snapshot = await _users.doc(userId).get();
      if (!snapshot.exists || snapshot.data() == null) {
        return null;
      }
      return UserPasswordFields.fromFirestoreMap(snapshot.data()!);
    } on FirebaseException catch (error) {
      throw AuthException(
        'Parol ma\'lumotlarini o\'qishda xatolik yuz berdi.',
        cause: error,
      );
    }
  }

  @override
  Future<void> createPassword({
    required String userId,
    required String passwordHash,
  }) async {
    // TODO(security-password): Reject create if passwordHash already exists.
    await _mergePasswordFields(
      userId: userId,
      passwordHash: passwordHash,
    );
  }

  @override
  Future<void> updatePassword({
    required String userId,
    required String passwordHash,
  }) async {
    // TODO(security-password): Require re-auth / current password before update.
    await _mergePasswordFields(
      userId: userId,
      passwordHash: passwordHash,
    );
  }

  @override
  Future<void> resetPassword({
    required String userId,
    required String passwordHash,
  }) async {
    // TODO(security-password): Require verified reset challenge (OTP/email).
    await _mergePasswordFields(
      userId: userId,
      passwordHash: passwordHash,
    );
  }

  Future<void> _mergePasswordFields({
    required String userId,
    required String passwordHash,
  }) async {
    try {
      final fields = const UserPasswordFields().toFirestoreMergeMap(
        passwordHash: passwordHash,
        passwordUpdatedAt: FieldValue.serverTimestamp(),
        lastPasswordChange: FieldValue.serverTimestamp(),
      );

      // merge: true → only password fields are written; profile data stays.
      await _users.doc(userId).set(fields, SetOptions(merge: true));
    } on FirebaseException catch (error) {
      throw AuthException(
        'Parolni saqlashda xatolik yuz berdi.',
        cause: error,
      );
    }
  }
}
