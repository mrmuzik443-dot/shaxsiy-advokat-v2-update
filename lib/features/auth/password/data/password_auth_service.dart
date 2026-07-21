import 'package:firebase_auth/firebase_auth.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_exception.dart';
import 'package:shaxsiy_advokat_v2/features/auth/password/data/firestore_password_auth_repository.dart';
import 'package:shaxsiy_advokat_v2/features/auth/password/data/password_hasher.dart';
import 'package:shaxsiy_advokat_v2/features/auth/password/data/phone_auth_email.dart';
import 'package:shaxsiy_advokat_v2/features/auth/password/domain/password_auth_repository.dart';
import 'package:shaxsiy_advokat_v2/features/auth/password/domain/password_validator.dart';
import 'package:shaxsiy_advokat_v2/features/auth/password/domain/user_password_fields.dart';

/// Password authentication service (Firestore hash + Firebase Auth session).
///
/// Plain-text passwords are never persisted. Hashes are stored in Firestore;
/// Firebase Email/Password is linked so login can open a real Auth session.
class PasswordAuthService {
  PasswordAuthService({
    PasswordAuthRepository? repository,
    PasswordHasher? hasher,
    PasswordValidator? validator,
    FirebaseAuth? auth,
  })  : _repository = repository ?? FirestorePasswordAuthRepository(),
        _hasher = hasher ?? Pbkdf2PasswordHasher(),
        _validator = validator ?? const PasswordValidator(),
        _auth = auth ?? FirebaseAuth.instance;

  final PasswordAuthRepository _repository;
  final PasswordHasher _hasher;
  final PasswordValidator _validator;
  final FirebaseAuth _auth;

  /// Creates and stores a hashed password for [userId].
  Future<void> createPassword({
    required String userId,
    required String plainPassword,
    String? phone,
  }) async {
    _ensureValidPassword(plainPassword);

    final hash = _hasher.hashPassword(plainPassword);
    await _repository.createPassword(
      userId: userId,
      passwordHash: hash,
    );

    if (phone != null && phone.isNotEmpty) {
      await syncFirebaseAuthPassword(
        normalizedPhone: phone,
        plainPassword: plainPassword,
      );
    }
  }

  /// Verifies [plainPassword] against the stored hash for [userId].
  Future<bool> verifyPassword({
    required String userId,
    required String plainPassword,
  }) async {
    final fields = await _repository.readPasswordFields(userId: userId);
    if (fields == null || !fields.hasPasswordConfigured) {
      return false;
    }

    return _hasher.verifyPassword(
      plainPassword: plainPassword,
      storedHash: fields.passwordHash!,
    );
  }

  /// Whether the user document has a configured password hash.
  Future<bool> hasPasswordConfigured({required String userId}) async {
    final fields = await _repository.readPasswordFields(userId: userId);
    return fields?.hasPasswordConfigured ?? false;
  }

  /// Replaces an existing password hash after validation.
  Future<void> updatePassword({
    required String userId,
    required String plainPassword,
    String? phone,
  }) async {
    _ensureValidPassword(plainPassword);

    final hash = _hasher.hashPassword(plainPassword);
    await _repository.updatePassword(
      userId: userId,
      passwordHash: hash,
    );

    if (phone != null && phone.isNotEmpty) {
      await syncFirebaseAuthPassword(
        normalizedPhone: phone,
        plainPassword: plainPassword,
      );
    }
  }

  /// Resets password after Firebase Phone OTP (user must be signed in).
  Future<void> resetPassword({
    required String userId,
    required String plainPassword,
    String? phone,
  }) async {
    _ensureValidPassword(plainPassword);

    final hash = _hasher.hashPassword(plainPassword);
    await _repository.resetPassword(
      userId: userId,
      passwordHash: hash,
    );

    final resolvedPhone = phone ?? _phoneFromCurrentUser();
    if (resolvedPhone != null && resolvedPhone.isNotEmpty) {
      await syncFirebaseAuthPassword(
        normalizedPhone: resolvedPhone,
        plainPassword: plainPassword,
      );
    }
  }

  /// Links or updates Firebase Email/Password for the currently signed-in user.
  ///
  /// Required so password login can call [signInWithPhonePassword].
  Future<void> syncFirebaseAuthPassword({
    required String normalizedPhone,
    required String plainPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException(
        'Parolni bog\'lash uchun avval SMS OTP orqali tasdiqlang.',
      );
    }

    final email = PhoneAuthEmail.fromNormalizedPhone(normalizedPhone);
    final credential = EmailAuthProvider.credential(
      email: email,
      password: plainPassword,
    );

    try {
      await user.linkWithCredential(credential);
    } on FirebaseAuthException catch (error) {
      if (error.code == 'provider-already-linked' ||
          error.code == 'credential-already-in-use' ||
          error.code == 'email-already-in-use') {
        // Email provider already present — update password while session is fresh.
        try {
          await user.updatePassword(plainPassword);
        } on FirebaseAuthException catch (updateError) {
          throw AuthException.fromFirebaseAuth(updateError);
        }
      } else {
        throw AuthException.fromFirebaseAuth(error);
      }
    }
  }

  /// Establishes a Firebase Auth session using the phone-derived email.
  Future<UserCredential> signInWithPhonePassword({
    required String normalizedPhone,
    required String plainPassword,
  }) async {
    final email = PhoneAuthEmail.fromNormalizedPhone(normalizedPhone);
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: plainPassword,
      );
    } on FirebaseAuthException catch (error) {
      throw AuthException.fromFirebaseAuth(error);
    }
  }

  Future<UserPasswordFields?> readPasswordFields({
    required String userId,
  }) {
    return _repository.readPasswordFields(userId: userId);
  }

  String? _phoneFromCurrentUser() {
    final raw = _auth.currentUser?.phoneNumber;
    if (raw == null || raw.trim().isEmpty) return null;
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 9) {
      return digits.substring(digits.length - 9);
    }
    return digits;
  }

  void _ensureValidPassword(String plainPassword) {
    final result = _validator.validate(plainPassword);
    if (!result.isValid) {
      throw AuthException(result.message);
    }
  }
}
