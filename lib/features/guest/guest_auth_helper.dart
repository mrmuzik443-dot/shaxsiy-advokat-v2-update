import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/features/auth/presentation/pages/login_page.dart';
import 'package:shaxsiy_advokat_v2/features/guest/guest_auth_gate.dart';

/// Central helper for Guest Mode: if the user is unauthenticated, store the
/// intended action and open the Phone → OTP registration/login flow.
abstract final class GuestAuthHelper {
  static bool get isGuest => FirebaseAuth.instance.currentUser == null;

  /// Returns `true` when the caller may proceed (already signed in).
  /// Returns `false` when auth was launched and the caller must stop.
  static Future<bool> requireAuth(
    BuildContext context,
    GuestPendingAction action, {
    String? lawyerId,
    String? lawyerName,
    String? lawyerPhotoUrl,
  }) async {
    if (!isGuest) return true;

    GuestAuthGate.setPending(
      GuestPendingIntent(
        action: action,
        lawyerId: lawyerId,
        lawyerName: lawyerName,
        lawyerPhotoUrl: lawyerPhotoUrl,
      ),
    );

    if (!context.mounted) return false;

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const LoginPage(fromGuestGate: true),
      ),
    );

    return FirebaseAuth.instance.currentUser != null;
  }
}
