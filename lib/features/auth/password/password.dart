/// Password authentication module exports.
///
/// Prepared for the Security phase. Not connected to Login/OTP yet.
///
/// TODO(security-password): Next step — connect PasswordAuthService to Login
/// and Security screens while keeping Firebase Phone OTP unchanged.
library;

export 'package:shaxsiy_advokat_v2/features/auth/password/data/firestore_password_auth_repository.dart';
export 'package:shaxsiy_advokat_v2/features/auth/password/data/login_audit_logger.dart';
export 'package:shaxsiy_advokat_v2/features/auth/password/data/password_auth_service.dart';
export 'package:shaxsiy_advokat_v2/features/auth/password/data/password_hasher.dart';
export 'package:shaxsiy_advokat_v2/features/auth/password/data/phone_auth_email.dart';
export 'package:shaxsiy_advokat_v2/features/auth/password/domain/password_auth_repository.dart';
export 'package:shaxsiy_advokat_v2/features/auth/password/domain/password_validator.dart';
export 'package:shaxsiy_advokat_v2/features/auth/password/domain/user_password_fields.dart';
