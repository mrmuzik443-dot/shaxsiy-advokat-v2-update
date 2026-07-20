abstract final class GreetingHelper {
  static String timeBasedGreeting([DateTime? now]) {
    final hour = (now ?? DateTime.now()).hour;
    if (hour >= 5 && hour < 12) return 'Xayrli tong,';
    if (hour >= 12 && hour < 18) return 'Xayrli kun,';
    return 'Xayrli kech,';
  }
}
