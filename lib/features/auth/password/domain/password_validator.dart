/// Password policy validation used by the password auth module.
///
/// Rules:
/// - minimum 8 characters
/// - one uppercase letter
/// - one lowercase letter
/// - one digit
/// - one special character
class PasswordValidator {
  const PasswordValidator();

  static final RegExp _upper = RegExp(r'[A-Z]');
  static final RegExp _lower = RegExp(r'[a-z]');
  static final RegExp _digit = RegExp(r'[0-9]');
  static final RegExp _special = RegExp(r'''[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\/;'`~]''');

  PasswordValidationResult validate(String password) {
    final errors = <String>[];

    if (password.length < 8) {
      errors.add('Parol kamida 8 ta belgidan iborat bo\'lishi kerak.');
    }
    if (!_upper.hasMatch(password)) {
      errors.add('Parolda kamida bitta katta harf bo\'lishi kerak.');
    }
    if (!_lower.hasMatch(password)) {
      errors.add('Parolda kamida bitta kichik harf bo\'lishi kerak.');
    }
    if (!_digit.hasMatch(password)) {
      errors.add('Parolda kamida bitta raqam bo\'lishi kerak.');
    }
    if (!_special.hasMatch(password)) {
      errors.add('Parolda kamida bitta maxsus belgi bo\'lishi kerak.');
    }

    return PasswordValidationResult(
      isValid: errors.isEmpty,
      errors: errors,
    );
  }
}

class PasswordValidationResult {
  const PasswordValidationResult({
    required this.isValid,
    required this.errors,
  });

  final bool isValid;
  final List<String> errors;

  String get message => errors.join(' ');
}
