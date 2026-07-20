import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';

abstract final class AuthFlowLogger {
  static void log(String message) {
    if (!kDebugMode) return;
    debugPrint('AUTH_FLOW: $message');
  }

  static void logStep(int step, String message) {
    log('$step. $message');
  }

  static void logException(Object error, StackTrace stackTrace) {
    log('EXCEPTION: $error');
    log('STACKTRACE: $stackTrace');
  }

  static void logCurrentUser(String label) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      log('currentUser[$label]=null');
      return;
    }
    log(
      'currentUser[$label] uid=${user.uid} '
      'phone=${user.phoneNumber ?? 'null'} '
      'verified=${user.phoneNumber != null}',
    );
  }

  static void logDecision(String decision, {required bool allowed, String? reason}) {
    log(
      'DECISION $decision -> ${allowed ? 'CONTINUE' : 'BLOCKED'}'
      '${reason != null ? ' ($reason)' : ''}',
    );
  }
}
