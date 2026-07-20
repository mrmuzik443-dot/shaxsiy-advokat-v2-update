abstract final class PaymentStatus {
  static const pending = 'pending';
  static const requested = 'requested';
  static const paid = 'paid';
  // Explicit lifecycle statuses used by the payments ledger / future revenue
  // module. `completed` is a settled transaction; the rest are reversals.
  static const completed = 'completed';
  static const cancelled = 'cancelled';
  static const rejected = 'rejected';
  static const refunded = 'refunded';

  /// Ledger statuses that must NEVER be counted as income/revenue.
  static const _excludedFromIncome = <String>{
    pending,
    cancelled,
    rejected,
    refunded,
  };

  /// Whether a payment ledger entry represents money that was actually
  /// received and should count toward income/revenue totals.
  ///
  /// The `payments` ledger only stores real (successful) transfers, recorded
  /// as `paid` (case fully settled), `completed`, or `requested` (a real
  /// partial payment while the case still owes more). Reversals and pending
  /// states above are excluded so monthly income stays correct.
  static bool countsAsIncome(String status) =>
      !_excludedFromIncome.contains(status);

  /// Human-readable label for a payment ledger entry status.
  static String labelFor(String status) {
    switch (status) {
      case paid:
      case completed:
        return 'To\'landi';
      case requested:
        return 'Qisman to\'landi';
      case cancelled:
        return 'Bekor qilindi';
      case rejected:
        return 'Rad etildi';
      case refunded:
        return 'Qaytarildi';
      case pending:
      default:
        return 'So\'ralgan';
    }
  }
}
