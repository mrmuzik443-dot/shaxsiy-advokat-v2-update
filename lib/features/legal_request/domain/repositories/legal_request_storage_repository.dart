import 'package:shaxsiy_advokat_v2/features/legal_request/data/models/legal_request_file.dart';

abstract class LegalRequestStorageRepository {
  Future<LegalRequestFileRecord> uploadFile({
    required String clientId,
    required String requestId,
    required LegalRequestFileDraft file,
  });

  Future<void> deleteFile(String storagePath);
}
