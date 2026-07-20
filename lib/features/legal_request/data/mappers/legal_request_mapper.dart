import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/data/models/legal_request_file.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request_attachment.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request_status.dart';

import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request_type.dart';

class LegalRequestMapper {
  static LegalRequest fromFirestore(String id, Map<String, dynamic> data) {
    return LegalRequest(
      id: id,
      clientId: data['clientId'] as String? ?? '',
      clientName: data['clientName'] as String? ?? '',
      clientPhone: data['clientPhone'] as String? ?? '',
      lawyerId: data['lawyerId'] as String?,
      lawyerName: data['lawyerName'] as String?,
      rejectedBy: data['rejectedBy'] as String?,
      requestType:
          data['requestType'] as String? ?? LegalRequestTypes.public,
      targetLawyerId: data['targetLawyerId'] as String?,
      targetLawyerName: data['targetLawyerName'] as String?,
      targetLawyerPhoto: data['targetLawyerPhoto'] as String?,
      rejectedLawyerIds: _readStringList(data['rejectedLawyerIds']),
      budget: _readDouble(data['budget']),
      currency: data['currency'] as String?,
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      category: data['category'] as String? ?? '',
      files: _readFiles(data['files']),
      status: data['status'] as String? ?? LegalRequestStatus.pending,
      createdAt: _readDate(data['createdAt']),
      updatedAt: _readDate(data['updatedAt']),
      acceptedAt: _readDate(data['acceptedAt']),
      rejectedAt: _readDate(data['rejectedAt']),
    );
  }

  static List<LegalRequestAttachment> _readFiles(Object? value) {
    if (value is! List) return const [];

    return value
        .whereType<Map>()
        .map(
          (file) => LegalRequestAttachment(
            id: file['id'] as String? ?? '',
            fileName: file['fileName'] as String? ?? '',
            downloadUrl: file['downloadUrl'] as String? ?? '',
            mimeType: file['mimeType'] as String? ?? '',
            fileSize: file['fileSize'] as int? ?? 0,
          ),
        )
        .toList();
  }

  static List<LegalRequestFileRecord> toFileRecords(
    List<LegalRequestAttachment> files,
  ) {
    return files
        .map(
          (file) => LegalRequestFileRecord(
            id: file.id,
            fileName: file.fileName,
            downloadUrl: file.downloadUrl,
            mimeType: file.mimeType,
            storagePath: '',
            fileSize: file.fileSize,
          ),
        )
        .toList();
  }

  static DateTime? _readDate(Object? value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  static double? _readDouble(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static List<String> _readStringList(Object? value) {
    if (value is! List) return const [];
    return value
        .map((item) => item?.toString() ?? '')
        .where((item) => item.isNotEmpty)
        .toList();
  }
}
