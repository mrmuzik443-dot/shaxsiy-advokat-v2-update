import 'package:shaxsiy_advokat_v2/features/auth/password/domain/user_password_fields.dart';

class UserDocument {
  const UserDocument({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.role,
    this.isVerified = false,
    this.status = 'active',
    this.photoUrl = '',
    this.language = 'uz',
    this.passwordFields = const UserPasswordFields(),
  });

  final String id;
  final String firstName;
  final String lastName;
  final String phone;
  final String role;
  final bool isVerified;
  final String status;
  final String photoUrl;
  final String language;

  /// Optional password metadata. Missing Firestore fields stay null.
  final UserPasswordFields passwordFields;

  bool get hasPasswordConfigured => passwordFields.hasPasswordConfigured;

  factory UserDocument.fromFirestore(String id, Map<String, dynamic> data) {
    return UserDocument(
      id: id,
      firstName: data['firstName'] as String? ?? '',
      lastName: data['lastName'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      role: data['role'] as String? ?? '',
      isVerified: data['isVerified'] as bool? ?? false,
      status: data['status'] as String? ?? 'active',
      photoUrl: data['photoUrl'] as String? ?? '',
      language: data['language'] as String? ?? 'uz',
      // Supports missing passwordHash / passwordUpdatedAt / lastPasswordChange.
      passwordFields: UserPasswordFields.fromFirestoreMap(data),
    );
  }

  /// Registration payload only. Intentionally omits password fields so
  /// existing documents are never wiped during OTP client bootstrap.
  Map<String, dynamic> toRegistrationMap() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'phone': phone,
      'role': role,
      'isVerified': isVerified,
      'status': status,
      'photoUrl': photoUrl,
      'language': language,
      // TODO(security-password): Do not add passwordHash here. Password writes
      // go through PasswordAuthService / FirestorePasswordAuthRepository only.
    };
  }
}
