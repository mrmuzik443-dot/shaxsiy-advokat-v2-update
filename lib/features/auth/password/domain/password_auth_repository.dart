import 'package:shaxsiy_advokat_v2/features/auth/password/domain/user_password_fields.dart';

/// Persistence contract for password metadata on user documents.
///
/// TODO(security-password): Wire from Login/Security UI only after OTP flow
/// remains verified and App Check / rate limits are in place.
abstract class PasswordAuthRepository {
  Future<UserPasswordFields?> readPasswordFields({
    required String userId,
  });

  /// Creates password fields when missing. Must not wipe unrelated user data.
  Future<void> createPassword({
    required String userId,
    required String passwordHash,
  });

  Future<void> updatePassword({
    required String userId,
    required String passwordHash,
  });

  /// Clears or replaces password metadata as part of a reset flow.
  ///
  /// TODO(security-password): Implement reset token / OTP re-verify before
  /// calling this from UI.
  Future<void> resetPassword({
    required String userId,
    required String passwordHash,
  });
}
