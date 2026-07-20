import 'package:flutter_test/flutter_test.dart';
import 'package:shaxsiy_advokat_v2/features/auth/password/data/password_hasher.dart';
import 'package:shaxsiy_advokat_v2/features/auth/password/domain/password_validator.dart';

void main() {
  group('PasswordValidator', () {
    const validator = PasswordValidator();

    test('accepts a strong password', () {
      final result = validator.validate('Abcd1234!');
      expect(result.isValid, isTrue);
      expect(result.errors, isEmpty);
    });

    test('rejects weak passwords', () {
      expect(validator.validate('short1!').isValid, isFalse);
      expect(validator.validate('alllowercase1!').isValid, isFalse);
      expect(validator.validate('ALLUPPERCASE1!').isValid, isFalse);
      expect(validator.validate('NoDigits!!').isValid, isFalse);
      expect(validator.validate('NoSpecial1').isValid, isFalse);
    });
  });

  group('Pbkdf2PasswordHasher', () {
    test('hashes and verifies without storing plain text', () {
      final hasher = Pbkdf2PasswordHasher(iterations: 1000);
      const password = 'Abcd1234!';

      final stored = hasher.hashPassword(password);

      expect(stored.contains(password), isFalse);
      expect(stored.startsWith('pbkdf2-sha256\$'), isTrue);
      expect(
        hasher.verifyPassword(plainPassword: password, storedHash: stored),
        isTrue,
      );
      expect(
        hasher.verifyPassword(plainPassword: 'Wrong123!', storedHash: stored),
        isFalse,
      );
    });
  });
}
