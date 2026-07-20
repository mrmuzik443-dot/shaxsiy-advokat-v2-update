import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class AuthException implements Exception {
  const AuthException(
    this.message, {
    this.cause,
    this.firebaseCode,
    this.firebaseMessage,
  });

  final String message;
  final Object? cause;
  final String? firebaseCode;
  final String? firebaseMessage;

  factory AuthException.fromFirebaseAuth(FirebaseAuthException error) {
    logFirebaseAuthException(error);

    return AuthException(
      formatFirebaseAuthException(error),
      cause: error,
      firebaseCode: error.code,
      firebaseMessage: error.message,
    );
  }

  @override
  String toString() => message;
}

void logFirebaseAuthException(FirebaseAuthException e) {
  if (!kDebugMode) return;
  debugPrint('CODE: ${e.code}');
  debugPrint('MESSAGE: ${e.message}');
  debugPrint(e.toString());
}

String formatFirebaseAuthException(FirebaseAuthException error) {
  return 'Firebase code:\n${error.code}\n\nFirebase message:\n'
      '${error.message ?? '(no message)'}';
}

String formatAuthError(Object error) {
  if (error is FirebaseAuthException) {
    logFirebaseAuthException(error);
    return formatFirebaseAuthException(error);
  }

  if (error is AuthException) {
    if (error.firebaseCode != null) {
      return error.message;
    }

    final cause = error.cause;
    if (cause is FirebaseAuthException) {
      return formatFirebaseAuthException(cause);
    }

    return error.message;
  }

  return error.toString();
}
