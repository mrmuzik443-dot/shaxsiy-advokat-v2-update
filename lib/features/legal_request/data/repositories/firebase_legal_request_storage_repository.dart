import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_exception.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/data/models/legal_request_file.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/repositories/legal_request_storage_repository.dart';

class FirebaseLegalRequestStorageRepository
    implements LegalRequestStorageRepository {
  FirebaseLegalRequestStorageRepository({
    FirebaseStorage? storage,
  }) : _storage = storage ?? _resolveStorage();

  final FirebaseStorage _storage;

  static const _uploadTimeout = Duration(seconds: 120);

  static FirebaseStorage _resolveStorage() {
    final app = Firebase.app();
    final bucket = app.options.storageBucket;

    if (bucket == null || bucket.isEmpty) {
      return FirebaseStorage.instance;
    }

    final gsBucket = bucket.startsWith('gs://') ? bucket : 'gs://$bucket';
    return FirebaseStorage.instanceFor(app: app, bucket: gsBucket);
  }

  @override
  Future<LegalRequestFileRecord> uploadFile({
    required String clientId,
    required String requestId,
    required LegalRequestFileDraft file,
  }) async {
    await _ensureAuthReady();

    final safeName = _sanitizeFileSegment(file.name);
    final storagePath =
        'legal_requests/$clientId/$requestId/${file.id}_$safeName';

    final ref = _storage.ref(storagePath);

    try {
      final metadata = SettableMetadata(contentType: file.mimeType);

      if (!kIsWeb && file.localPath != null) {
        final uploadFile = File(file.localPath!);
        final task = ref.putFile(uploadFile, metadata);
        await _awaitUploadTask(task);
      } else if (file.bytes != null) {
        final task = ref.putData(
          Uint8List.fromList(file.bytes!),
          metadata,
        );
        await _awaitUploadTask(task);
      } else {
        throw AuthException(
          'Fayl ma\'lumotlari topilmadi: ${file.name}',
        );
      }

      final downloadUrl = await ref.getDownloadURL();

      return LegalRequestFileRecord(
        id: file.id,
        fileName: file.name,
        downloadUrl: downloadUrl,
        mimeType: file.mimeType,
        storagePath: storagePath,
        fileSize: file.fileSize,
      );
    } on FirebaseException catch (error) {
      throw AuthException(
        'Fayl yuklashda xatolik: ${error.code} - ${error.message}',
        cause: error,
        firebaseCode: error.code,
        firebaseMessage: error.message,
      );
    }
  }

  @override
  Future<void> deleteFile(String storagePath) async {
    try {
      await _storage.ref(storagePath).delete();
    } on FirebaseException {
      // Best-effort cleanup.
    }
  }

  Future<void> _ensureAuthReady() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw const AuthException(
        'Storage upload requires signed-in user (currentUser is null).',
      );
    }

    await user.getIdToken();
  }

  Future<TaskSnapshot> _awaitUploadTask(UploadTask task) {
    return task.timeout(
      _uploadTimeout,
      onTimeout: () {
        throw FirebaseException(
          plugin: 'firebase_storage',
          code: 'upload-timeout',
          message: 'Upload did not finish within ${_uploadTimeout.inSeconds}s',
        );
      },
    );
  }

  static String _sanitizeFileSegment(String value) {
    final sanitized = value.replaceAll(RegExp(r'[^\w.\-]'), '_');
    return sanitized.isEmpty ? 'file' : sanitized;
  }
}
