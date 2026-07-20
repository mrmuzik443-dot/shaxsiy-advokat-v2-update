import 'package:flutter_test/flutter_test.dart';
import 'package:shaxsiy_advokat_v2/features/app_update/data/services/beta_update_service.dart';

void main() {
  group('BetaUpdateService.isPhoneAllowed', () {
    const allowed = [
      '+998952222222',
      '+998948040800',
      '+998996646300',
    ];

    test('matches E.164 allowed entry', () {
      expect(
        BetaUpdateService.isPhoneAllowed('+998996646300', allowed),
        isTrue,
      );
    });

    test('matches Auth-style phone against list', () {
      expect(
        BetaUpdateService.isPhoneAllowed('+998952222222', allowed),
        isTrue,
      );
    });

    test('matches local 9-digit form', () {
      expect(
        BetaUpdateService.isPhoneAllowed('996646300', allowed),
        isTrue,
      );
    });

    test('rejects phones not on the allow-list', () {
      expect(
        BetaUpdateService.isPhoneAllowed('+998901112233', allowed),
        isFalse,
      );
    });

    test('rejects empty phone', () {
      expect(BetaUpdateService.isPhoneAllowed('', allowed), isFalse);
    });
  });
}
