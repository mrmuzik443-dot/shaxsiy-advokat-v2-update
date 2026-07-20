import 'package:flutter_test/flutter_test.dart';

/// Credentials for Firebase Console test phones.
/// Pass at runtime: --dart-define=TEST_PHONE=... --dart-define=TEST_OTP=...
const firebaseTestPhone = String.fromEnvironment('TEST_PHONE');
const firebaseTestOtp = String.fromEnvironment('TEST_OTP');

void requireFirebaseTestCredentials() {
  if (firebaseTestPhone.isEmpty || firebaseTestOtp.isEmpty) {
    fail(
      'Set TEST_PHONE and TEST_OTP via --dart-define. '
      'Values must match Firebase Console → Authentication → Phone → '
      'Phone numbers for testing.',
    );
  }
}
