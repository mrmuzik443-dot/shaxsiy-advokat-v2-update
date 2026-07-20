import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_exception.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_document.dart';
import 'package:uuid/uuid.dart';

/// Uploads lawyer avatar + documents to Firebase Storage and returns the
/// download URL / document metadata. Mirrors the legal-request storage
/// pattern so behaviour is consistent across the app.
class FirebaseLawyerStorageRepository {
  FirebaseLawyerStorageRepository({
    FirebaseStorage? storage,
    Uuid? uuid,
  })  : _storage = storage ?? _resolveStorage(),
        _uuid = uuid ?? const Uuid();

  final FirebaseStorage _storage;
  final Uuid _uuid;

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

  Future<String> uploadAvatar({
    required String uid,
    required String name,
    String? localPath,
    List<int>? bytes,
  }) async {
    await _ensureAuthReady();

    final safeName = _sanitizeFileSegment(name);
    final storagePath = 'lawyers/$uid/avatar/${_uuid.v4()}_$safeName';
    final ref = _storage.ref(storagePath);
    final metadata = SettableMetadata(contentType: _contentTypeFor(name));

    await _upload(ref, metadata, localPath: localPath, bytes: bytes);
    return ref.getDownloadURL();
  }

  Future<LawyerDocument> uploadDocument({
    required String uid,
    required String title,
    required String name,
    String? localPath,
    List<int>? bytes,
  }) async {
    await _ensureAuthReady();

    final docId = _uuid.v4();
    final safeName = _sanitizeFileSegment(name);
    final storagePath = 'lawyers/$uid/documents/${docId}_$safeName';
    final ref = _storage.ref(storagePath);
    final metadata = SettableMetadata(contentType: _contentTypeFor(name));

    await _upload(ref, metadata, localPath: localPath, bytes: bytes);
    final downloadUrl = await ref.getDownloadURL();

    return LawyerDocument(
      id: docId,
      title: title.trim().isEmpty ? name : title.trim(),
      type: _extensionOf(name).toUpperCase(),
      storagePath: storagePath,
      downloadUrl: downloadUrl,
      uploadedAt: DateTime.now(),
      verified: false,
    );
  }

  Future<void> deleteFile(String storagePath) async {
    if (storagePath.isEmpty) return;
    try {
      await _storage.ref(storagePath).delete();
    } on FirebaseException {
      // Best-effort cleanup.
    }
  }

  Future<void> _upload(
    Reference ref,
    SettableMetadata metadata, {
    String? localPath,
    List<int>? bytes,
  }) async {
    try {
      if (!kIsWeb && localPath != null) {
        await _awaitUploadTask(ref.putFile(File(localPath), metadata));
      } else if (bytes != null) {
        await _awaitUploadTask(
          ref.putData(Uint8List.fromList(bytes), metadata),
        );
      } else {
        throw const AuthException('Fayl ma\'lumotlari topilmadi.');
      }
    } on FirebaseException catch (error) {
      throw AuthException(
        'Fayl yuklashda xatolik: ${error.code} - ${error.message}',
        cause: error,
        firebaseCode: error.code,
        firebaseMessage: error.message,
      );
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

  static String _extensionOf(String name) {
    final index = name.lastIndexOf('.');
    if (index < 0) return '';
    return name.substring(index + 1).toLowerCase();
  }

  static String _contentTypeFor(String name) {
    switch (_extensionOf(name)) {
      case 'pdf':
        return 'application/pdf';
      case 'doc':
        return 'application/msword';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      default:
        return 'application/octet-stream';
    }
  }

  static String _sanitizeFileSegment(String value) {
    final sanitized = value.replaceAll(RegExp(r'[^\w.\-]'), '_');
    return sanitized.isEmpty ? 'file' : sanitized;
  }
}
