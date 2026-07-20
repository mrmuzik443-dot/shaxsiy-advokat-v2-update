import 'package:firebase_auth/firebase_auth.dart';

class PhoneVerificationSession {
  const PhoneVerificationSession({
    required this.verificationId,
    this.forceResendingToken,
    this.autoVerified = false,
    this.confirmationResult,
  });

  final String verificationId;
  final int? forceResendingToken;
  final bool autoVerified;
  final ConfirmationResult? confirmationResult;
}
