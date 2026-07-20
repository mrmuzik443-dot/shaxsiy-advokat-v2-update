import 'package:shaxsiy_advokat_v2/core/utils/phone_formatter.dart';

abstract final class ProfileFormatters {
  static String formatPhone(String phone) {
    final digits = PhoneFormatter.normalize(phone);
    if (digits.isEmpty) return '';

    final local = digits.length > 9 ? digits.substring(digits.length - 9) : digits;
    if (local.length != 9) return phone;
    return PhoneFormatter.toInternational(local);
  }

  static String languageLabel(String code) {
    switch (code) {
      case 'uz':
        return 'O\'zbekcha';
      case 'ru':
        return 'Ruscha';
      case 'en':
        return 'Inglizcha';
      default:
        return code;
    }
  }
}
