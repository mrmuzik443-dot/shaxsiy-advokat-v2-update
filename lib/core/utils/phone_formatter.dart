abstract final class PhoneFormatter {
  static String formatUzMobile(String digits) {
    if (digits.length != 9) return digits;
    return '${digits.substring(0, 2)} ${digits.substring(2, 5)} '
        '${digits.substring(5, 7)} ${digits.substring(7, 9)}';
  }

  static String toInternational(String digits) {
    return '+998 ${formatUzMobile(digits)}';
  }

  static String toE164(String phone) {
    return '+998${normalize(phone)}';
  }

  static String normalize(String phone) {
    var digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('998') && digits.length == 12) {
      digits = digits.substring(3);
    }
    return digits;
  }
}
