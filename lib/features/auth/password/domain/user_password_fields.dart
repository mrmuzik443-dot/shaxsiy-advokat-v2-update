/// Optional password metadata stored on a Firestore user document.
///
/// Missing fields are treated as "password not configured".
/// Existing documents without these fields remain valid.
class UserPasswordFields {
  const UserPasswordFields({
    this.passwordHash,
    this.passwordUpdatedAt,
    this.lastPasswordChange,
  });

  /// Never store plain-text passwords. Only a salted KDF output string.
  final String? passwordHash;

  final DateTime? passwordUpdatedAt;
  final DateTime? lastPasswordChange;

  bool get hasPasswordConfigured =>
      passwordHash != null && passwordHash!.trim().isNotEmpty;

  factory UserPasswordFields.fromFirestoreMap(Map<String, dynamic> data) {
    return UserPasswordFields(
      passwordHash: _asNullableString(data['passwordHash']),
      passwordUpdatedAt: _asNullableDateTime(data['passwordUpdatedAt']),
      lastPasswordChange: _asNullableDateTime(data['lastPasswordChange']),
    );
  }

  /// Fields to merge when creating/updating a password.
  /// Does not include unrelated user profile keys.
  Map<String, dynamic> toFirestoreMergeMap({
    required String passwordHash,
    required Object passwordUpdatedAt,
    required Object lastPasswordChange,
  }) {
    return {
      'passwordHash': passwordHash,
      'passwordUpdatedAt': passwordUpdatedAt,
      'lastPasswordChange': lastPasswordChange,
    };
  }

  static String? _asNullableString(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static DateTime? _asNullableDateTime(Object? value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    // Firestore Timestamp support without hard import coupling in domain layer.
    try {
      final dynamic dynamicValue = value;
      final dateTime = dynamicValue.toDate();
      if (dateTime is DateTime) return dateTime;
    } catch (_) {
      // Ignore non-Timestamp values.
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}
