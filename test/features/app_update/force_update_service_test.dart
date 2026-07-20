import 'package:flutter_test/flutter_test.dart';
import 'package:shaxsiy_advokat_v2/features/app_update/data/models/force_update_config.dart';
import 'package:shaxsiy_advokat_v2/features/app_update/data/services/force_update_service.dart';

void main() {
  group('ForceUpdateConfig.fromFirestore', () {
    test('reads all production fields including allowedPhones', () {
      final config = ForceUpdateConfig.fromFirestore({
        'enabled': true,
        'allowedPhones': ['+998996646300', '+998998786555'],
        'latestVersion': '1.0.1',
        'minimumSupportedVersion': '1.0.0',
        'updateRequired': false,
        'downloadUrl': 'https://example.com/app.apk',
        'updateMessage':
            'Ilovaning yangi versiyasi mavjud. Davom etish uchun ilovani yangilang.',
      });

      expect(config.enabled, isTrue);
      expect(config.allowedPhones, ['+998996646300', '+998998786555']);
      expect(config.latestVersion, '1.0.1');
      expect(config.minimumSupportedVersion, '1.0.0');
      expect(config.updateRequired, isFalse);
      expect(config.downloadUrl, 'https://example.com/app.apk');
      expect(
        config.updateMessage,
        'Ilovaning yangi versiyasi mavjud. Davom etish uchun ilovani yangilang.',
      );
    });

    test('falls back to legacy playStoreUrl when downloadUrl missing', () {
      final config = ForceUpdateConfig.fromFirestore({
        'enabled': true,
        'playStoreUrl': 'https://play.google.com/store/apps/details?id=x',
      });
      expect(
        config.downloadUrl,
        'https://play.google.com/store/apps/details?id=x',
      );
    });

    test('enabled defaults to false when field is missing', () {
      final config = ForceUpdateConfig.fromFirestore({
        'latestVersion': '1.0.1',
      });
      expect(config.enabled, isFalse);
    });
  });

  group('ForceUpdateService.compareVersions', () {
    test('detects installed behind latest (1.0.0 < 1.0.1)', () {
      expect(ForceUpdateService.compareVersions('1.0.0', '1.0.1'), lessThan(0));
    });

    test('detects equal versions', () {
      expect(ForceUpdateService.compareVersions('1.0.0', '1.0.0'), 0);
    });
  });

  group('ForceUpdateService.isPhoneAllowed', () {
    const allowed = [
      '+998952222222',
      '+998996646300',
    ];

    test('allows listed phone', () {
      expect(
        ForceUpdateService.isPhoneAllowed('+998996646300', allowed),
        isTrue,
      );
    });

    test('rejects unlisted phone', () {
      expect(
        ForceUpdateService.isPhoneAllowed('+998901112233', allowed),
        isFalse,
      );
    });
  });
}
