abstract final class CaseNumberFormatter {
  static String format(int sequence) {
    return 'CASE-${sequence.toString().padLeft(6, '0')}';
  }
}
