import 'package:flutter_test/flutter_test.dart';
import 'package:shaxsiy_advokat_v2/core/utils/phone_formatter.dart';

void main() {
  group('PhoneFormatter', () {
    test('strips Uzbek country code prefix', () {
      expect(PhoneFormatter.normalize('+998996646300'), '996646300');
      expect(PhoneFormatter.toE164('996646300'), '+998996646300');
    });

    test('formats international display', () {
      expect(
        PhoneFormatter.toInternational('883021700'),
        '+998 88 302 17 00',
      );
    });
  });
}
