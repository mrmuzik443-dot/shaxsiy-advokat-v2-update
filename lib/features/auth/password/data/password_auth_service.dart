import 'package:shaxsiy_advokat_v2/features/auth/data/auth_exception.dart';
import 'package:shaxsiy_advokat_v2/features/auth/password/data/firestore_password_auth_repository.dart';
import 'package:shaxsiy_advokat_v2/features/auth/password/data/password_hasher.dart';
import 'package:shaxsiy_advokat_v2/features/auth/password/domain/password_auth_repository.dart';
import 'package:shaxsiy_advokat_v2/features/auth/password/domain/password_validator.dart';
import 'package:shaxsiy_advokat_v2/features/auth/password/domain/user_password_fields.dart';

/// Prepared password authentication service.
///
/// Methods are ready for the next implementation step but are intentionally
/// NOT connected to Login / OTP / Register screens yet.
///
/// TODO(security-password): Connect from Login + Security UI without removing
/// Firebase Phone Authentication. Keep OTP as first-time / recovery path.
class PasswordAuthService {
  PasswordAuthService({
    PasswordAuthRepository? repository,
    PasswordHasher? hasher,
    PasswordValidator? validator,
  })  : _repository = repository ?? FirestorePasswordAuthRepository(),
        _hasher = hasher ?? Pbkdf2PasswordHasher(),
        _validator = validator ?? const PasswordValidator();

  final PasswordAuthRepository _repository;
  final PasswordHasher _hasher;
  final PasswordValidator _validator;

  /// Creates and stores a hashed password for [userId].
  ///
  /// Does not store plain text. Does not alter OTP login.
  Future<void> createPassword({
    required String userId,
    required String plainPassword,
  }) async {
    _ensureValidPassword(plainPassword);

    // TODO(security-password): Ensure user completed OTP at least once.
    final hash = _hasher.hashPassword(plainPassword);
    await _repository.createPassword(
      userId: userId,
      passwordHash: hash,
    );
  }

  /// Verifies [plainPassword] against the stored hash for [userId].
  Future<bool> verifyPassword({
    required String userId,
    required String plainPassword,
  }) async {
    // TODO(security-password): Add rate limiting + login audit around this.
    final fields = await _repository.readPasswordFields(userId: userId);
    if (fields == null || !fields.hasPasswordConfigured) {
      return false;
    }

    return _hasher.verifyPassword(
      plainPassword: plainPassword,
      storedHash: fields.passwordHash!,
    );
  }

  /// Replaces an existing password hash after validation.
  Future<void> updatePassword({
    required String userId,
    required String plainPassword,
  }) async {
    _ensureValidPassword(plainPassword);

    // TODO(security-password): Verify current password / re-auth first.
    final hash = _hasher.hashPassword(plainPassword);
    await _repository.updatePassword(
      userId: userId,
      passwordHash: hash,
    );
  }

  /// Resets password after an out-of-band verification challenge.
  ///
  /// Called from Forgot Password after Firebase Phone OTP succeeds.
  Future<void> resetPassword({
    required String userId,
    required String plainPassword,
  }) async {
    _ensureValidPassword(plainPassword);

    final hash = _hasher.hashPassword(plainPassword);
    await _repository.resetPassword(
      userId: userId,
      passwordHash: hash,
    );
  }

  /// Reads password metadata without mutating documents.
  Future<UserPasswordFields?> readPasswordFields({
    required String userId,
  }) {
    return _repository.readPasswordFields(userId: userId);
  }

  void _ensureValidPassword(String plainPassword) {
    final result = _validator.validate(plainPassword);
    if (!result.isValid) {
      throw AuthException(result.message);
    }
  }
}
