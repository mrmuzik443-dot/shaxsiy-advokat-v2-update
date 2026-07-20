import 'package:firebase_auth/firebase_auth.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/data/models/legal_request_file.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request_type.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/repositories/legal_request_repository.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/repositories/legal_request_storage_repository.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/services/firestore_notification_writer.dart';
import 'package:uuid/uuid.dart';

class LegalRequestService {
  LegalRequestService({
    required this._repository,
    required this._storageRepository,
    FirestoreNotificationWriter? notificationWriter,
    FirebaseAuth? auth,
    Uuid? uuid,
  })  : _notificationWriter =
            notificationWriter ?? FirestoreNotificationWriter(),
        _auth = auth ?? FirebaseAuth.instance,
        _uuid = uuid ?? const Uuid();

  final LegalRequestRepository _repository;
  final LegalRequestStorageRepository _storageRepository;
  final FirestoreNotificationWriter _notificationWriter;
  final FirebaseAuth _auth;
  final Uuid _uuid;

  Future<String> submit({
    required String clientId,
    required String clientName,
    required String clientPhone,
    required String category,
    required String title,
    required String description,
    required double budget,
    required List<LegalRequestFileDraft> files,
    String currency = LegalRequestCurrency.uzs,
    DateTime? deadline,
    String? region,
    String? district,
    String? meetingType,
  }) {
    return _submitInternal(
      clientId: clientId,
      clientName: clientName,
      clientPhone: clientPhone,
      category: category,
      title: title,
      description: description,
      files: files,
      requestType: LegalRequestTypes.public,
      budget: budget,
      currency: currency,
      deadline: deadline,
      region: region,
      district: district,
      meetingType: meetingType,
    );
  }

  Future<String> submitDirect({
    required String clientId,
    required String clientName,
    required String clientPhone,
    required String category,
    required String title,
    required String description,
    required List<LegalRequestFileDraft> files,
    required String targetLawyerId,
    required String targetLawyerName,
    required String targetLawyerPhoto,
  }) {
    return _submitInternal(
      clientId: clientId,
      clientName: clientName,
      clientPhone: clientPhone,
      category: category,
      title: title,
      description: description,
      files: files,
      requestType: LegalRequestTypes.direct,
      targetLawyerId: targetLawyerId,
      targetLawyerName: targetLawyerName,
      targetLawyerPhoto: targetLawyerPhoto,
    );
  }

  /// Resends an existing (declined) private request to a different lawyer,
  /// reusing the SAME request document and all previously entered data.
  Future<void> resendToLawyer({
    required String requestId,
    required String clientId,
    required String clientName,
    required String title,
    required String lawyerId,
    required String lawyerName,
    String? lawyerPhoto,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid != clientId) {
      throw StateError('Foydalanuvchi avtorizatsiyadan o\'tmagan.');
    }

    await _repository.reassignRequest(
      requestId: requestId,
      lawyerId: lawyerId,
      lawyerName: lawyerName,
      lawyerPhoto: lawyerPhoto,
    );

    await _notificationWriter.notifyDirectLegalRequest(
      lawyerId: lawyerId,
      requestId: requestId,
      clientName: clientName,
      title: title.trim().isNotEmpty ? title.trim() : 'Yangi murojaat',
    );
  }

  Future<String> _submitInternal({
    required String clientId,
    required String clientName,
    required String clientPhone,
    required String category,
    required String title,
    required String description,
    required List<LegalRequestFileDraft> files,
    required String requestType,
    String? targetLawyerId,
    String? targetLawyerName,
    String? targetLawyerPhoto,
    double? budget,
    String? currency,
    DateTime? deadline,
    String? region,
    String? district,
    String? meetingType,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid != clientId) {
      throw StateError('Foydalanuvchi avtorizatsiyadan o\'tmagan.');
    }

    final requestIdValue = _uuid.v4();
    final uploadedFiles = <LegalRequestFileRecord>[];

    for (final file in files) {
      try {
        final uploaded = await _storageRepository.uploadFile(
          clientId: clientId,
          requestId: requestIdValue,
          file: file,
        );
        uploadedFiles.add(uploaded);
      } catch (_) {
        // Continue without failed attachment, same as case posting.
      }
    }

    try {
      final requestId = await _repository.createRequest(
        requestId: requestIdValue,
        clientId: clientId,
        clientName: clientName,
        clientPhone: clientPhone,
        title: title.trim(),
        description: description.trim(),
        category: category,
        files: uploadedFiles.map((file) => file.toFirestore()).toList(),
        requestType: requestType,
        targetLawyerId: targetLawyerId,
        targetLawyerName: targetLawyerName,
        targetLawyerPhoto: targetLawyerPhoto,
        budget: budget,
        currency: currency,
        deadline: deadline,
        region: region,
        district: district,
        meetingType: meetingType,
      );

      if (requestType == LegalRequestTypes.direct &&
          targetLawyerId != null &&
          targetLawyerId.isNotEmpty) {
        await _notificationWriter.notifyDirectLegalRequest(
          lawyerId: targetLawyerId,
          requestId: requestId,
          clientName: clientName,
          title: title.trim(),
        );
      }

      return requestId;
    } catch (error) {
      for (final uploaded in uploadedFiles) {
        await _storageRepository.deleteFile(uploaded.storagePath);
      }
      rethrow;
    }
  }
}
