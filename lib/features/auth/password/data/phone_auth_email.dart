/// Deterministic Firebase Auth email derived from a normalized phone number.
///
/// Used to link Email/Password credentials to a Phone Auth user so password
/// login can establish a real Firebase session without Cloud Functions.
class PhoneAuthEmail {
  const PhoneAuthEmail._();

  static const _domain = 'phone.auth.shaxsiy-advokat-v2.firebaseapp.com';

  /// [normalizedPhone] must be 9 digits (no +998), as returned by
  /// [PhoneFormatter.normalize].
  static String fromNormalizedPhone(String normalizedPhone) {
    final digits = normalizedPhone.replaceAll(RegExp(r'\D'), '');
    return '$digits@$_domain';
  }
}
