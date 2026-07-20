import 'package:cloud_firestore/cloud_firestore.dart';

class CabinetDocument {
  const CabinetDocument({
    required this.id,
    required this.userId,
    required this.fileName,
    required this.fileSize,
    required this.createdAt,
    this.downloadUrl,
    this.mimeType,
    this.storagePath,
    this.caseId,
  });

  final String id;
  final String userId;
  final String fileName;
  final int fileSize;
  final DateTime createdAt;
  final String? downloadUrl;
  final String? mimeType;
  final String? storagePath;
  final String? caseId;

  bool get isImage {
    final mime = mimeType?.toLowerCase() ?? '';
    if (mime.startsWith('image/')) return true;
    final lower = fileName.toLowerCase();
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png');
  }

  bool get isPdf {
    final mime = mimeType?.toLowerCase() ?? '';
    if (mime.contains('pdf')) return true;
    return fileName.toLowerCase().endsWith('.pdf');
  }

  bool get isWordDocument {
    final mime = mimeType?.toLowerCase() ?? '';
    if (mime.contains('word') ||
        mime.contains('msword') ||
        mime.contains('officedocument.wordprocessingml')) {
      return true;
    }
    final lower = fileName.toLowerCase();
    return lower.endsWith('.doc') || lower.endsWith('.docx');
  }

  static bool isSupportedType(String fileName, String? mimeType) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.pdf') ||
        lower.endsWith('.doc') ||
        lower.endsWith('.docx') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png')) {
      return true;
    }

    final mime = mimeType?.toLowerCase() ?? '';
    return mime.contains('pdf') ||
        mime.contains('msword') ||
        mime.contains('wordprocessingml') ||
        mime == 'image/jpeg' ||
        mime == 'image/png';
  }

  factory CabinetDocument.fromCaseAttachment({
    required String caseId,
    required Map<String, dynamic> data,
    required DateTime caseCreatedAt,
  }) {
    final attachmentId = data['id'] as String? ?? '';
    return CabinetDocument(
      id: attachmentId.isEmpty ? caseId : '${caseId}_$attachmentId',
      userId: '',
      fileName: data['fileName'] as String? ?? 'Hujjat',
      fileSize: _readInt(data['fileSize']),
      createdAt: caseCreatedAt,
      downloadUrl: data['downloadUrl'] as String?,
      mimeType: data['mimeType'] as String?,
      storagePath: data['storagePath'] as String?,
      caseId: caseId,
    );
  }

  factory CabinetDocument.fromFirestore(String id, Map<String, dynamic> data) {
    return CabinetDocument(
      id: id,
      userId: data['userId'] as String? ?? '',
      fileName: data['fileName'] as String? ?? 'Hujjat',
      fileSize: _readInt(data['fileSize']),
      createdAt: _readDate(data['createdAt'] ?? data['uploadedAt']),
      downloadUrl: data['downloadUrl'] as String? ?? data['fileUrl'] as String?,
      mimeType: data['mimeType'] as String?,
      storagePath: data['storagePath'] as String?,
    );
  }

  static DateTime _readDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.now();
  }

  static int _readInt(Object? value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}
