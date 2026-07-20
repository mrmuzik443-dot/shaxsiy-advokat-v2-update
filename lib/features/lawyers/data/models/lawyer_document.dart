import 'package:cloud_firestore/cloud_firestore.dart';

/// Metadata for a lawyer certificate/document. The binary lives in Firebase
/// Storage; Firestore stores only this metadata inside the `documents`
/// array on the `lawyers/{uid}` document.
class LawyerDocument {
  const LawyerDocument({
    required this.id,
    required this.title,
    required this.type,
    required this.storagePath,
    required this.downloadUrl,
    this.uploadedAt,
    this.verified = false,
  });

  final String id;
  final String title;
  final String type;
  final String storagePath;
  final String downloadUrl;
  final DateTime? uploadedAt;
  final bool verified;

  bool get isImage {
    final t = type.toLowerCase();
    return t == 'png' || t == 'jpg' || t == 'jpeg';
  }

  factory LawyerDocument.fromMap(Object? value) {
    final map = value is Map
        ? Map<String, dynamic>.from(value)
        : <String, dynamic>{};
    return LawyerDocument(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      type: map['type'] as String? ?? '',
      storagePath: map['storagePath'] as String? ?? '',
      downloadUrl: map['downloadUrl'] as String? ?? '',
      uploadedAt: _readDate(map['uploadedAt']),
      verified: map['verified'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title.trim(),
      'type': type,
      'storagePath': storagePath,
      'downloadUrl': downloadUrl,
      'uploadedAt': Timestamp.fromDate(uploadedAt ?? DateTime.now()),
      'verified': verified,
    };
  }

  static List<LawyerDocument> listFromFirestore(Object? value) {
    if (value is! List) return const [];
    return value
        .map(LawyerDocument.fromMap)
        .where((doc) => doc.downloadUrl.isNotEmpty)
        .toList();
  }

  static DateTime? _readDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
