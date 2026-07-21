import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_flow_logger.dart';

/// Client-side login audit trail for password authentication events.
///
/// Writes best-effort records to Firestore `login_audits`. Failures are logged
/// locally and never block login UX.
class LoginAuditLogger {
  LoginAuditLogger({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const _collection = 'login_audits';

  Future<void> passwordLoginSuccess({
    required String phone,
    required String userId,
  }) {
    return _write(
      event: 'password_login_success',
      phone: phone,
      userId: userId,
    );
  }

  Future<void> passwordLoginFailed({
    required String phone,
    String? userId,
  }) {
    return _write(
      event: 'password_login_failed',
      phone: phone,
      userId: userId,
    );
  }

  Future<void> passwordNotConfigured({
    required String phone,
    required String userId,
  }) {
    return _write(
      event: 'password_not_configured',
      phone: phone,
      userId: userId,
    );
  }

  Future<void> _write({
    required String event,
    required String phone,
    String? userId,
  }) async {
    AuthFlowLogger.log(
      'login_audit event=$event phone=$phone userId=${userId ?? 'null'}',
    );

    try {
      await _firestore.collection(_collection).add({
        'event': event,
        'phone': phone,
        'userId': userId,
        'method': 'password',
        'createdAt': FieldValue.serverTimestamp(),
        'clientPlatform': defaultTargetPlatform.name,
      });
    } catch (error) {
      AuthFlowLogger.log('login_audit write failed: $error');
    }
  }
}
