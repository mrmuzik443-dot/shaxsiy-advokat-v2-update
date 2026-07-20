import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_exception.dart';
import 'package:shaxsiy_advokat_v2/features/profile/data/models/user_profile.dart';
import 'package:shaxsiy_advokat_v2/features/profile/data/repositories/profile_repository.dart';
import 'package:shaxsiy_advokat_v2/features/profile/data/utils/profile_stream_utils.dart';

class FirestoreProfileRepository implements ProfileRepository {
  FirestoreProfileRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const _usersCollection = 'users';

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(_usersCollection);

  @override
  Stream<UserProfile?> watchCurrentUserProfile() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value(null);

    return _users
        .doc(uid)
        .snapshots()
        .map((snapshot) {
          if (!snapshot.exists) return null;
          return UserProfile.fromFirestore(snapshot.id, snapshot.data()!);
        })
        .emitFallbackOnError(null);
  }

  @override
  Future<void> updatePersonalInfo(PersonalInfoUpdate update) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const AuthException('Foydalanuvchi avtorizatsiyadan o\'tmagan.');
    }

    try {
      await _users.doc(uid).set(update.toFirestore(), SetOptions(merge: true));
    } on FirebaseException catch (error) {
      throw AuthException(
        'Profil ma\'lumotlarini saqlashda xatolik yuz berdi.',
        cause: error,
      );
    }
  }

  @override
  Future<void> updateNotificationSettings(
    NotificationSettingsUpdate update,
  ) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const AuthException('Foydalanuvchi avtorizatsiyadan o\'tmagan.');
    }

    try {
      await _users.doc(uid).set(update.toFirestore(), SetOptions(merge: true));
    } on FirebaseException catch (error) {
      throw AuthException(
        'Bildirishnoma sozlamalarini saqlashda xatolik yuz berdi.',
        cause: error,
      );
    }
  }

  @override
  Future<void> updateLanguage(String languageCode) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const AuthException('Foydalanuvchi avtorizatsiyadan o\'tmagan.');
    }

    try {
      await _users.doc(uid).set(
        {
          'language': languageCode,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } on FirebaseException catch (error) {
      throw AuthException(
        'Til sozlamasini saqlashda xatolik yuz berdi.',
        cause: error,
      );
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
  }

  @override
  bool get isPhoneAuthentication {
    final user = _auth.currentUser;
    if (user == null) return false;

    return user.providerData.any((info) => info.providerId == 'phone');
  }
}
