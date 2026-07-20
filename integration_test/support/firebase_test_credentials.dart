/// Shared credentials for integration tests using Firebase Console test phones.
library;

import 'package:flutter_test/flutter_test.dart';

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
