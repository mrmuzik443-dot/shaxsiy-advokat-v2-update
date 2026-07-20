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
    );
  }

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
    };
  }
}
