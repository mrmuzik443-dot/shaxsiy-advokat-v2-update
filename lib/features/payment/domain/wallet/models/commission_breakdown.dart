/// Commission / earnings split inputs (rates prepared; no live calculation policy).
class CommissionInput {
  const CommissionInput({
    required this.grossAmount,
    required this.currency,
    this.platformRate = 0,
    this.taxRate = 0,
  });

  final double grossAmount;
  final String currency;

  /// Platform fee as a fraction (e.g. 0.10 = 10%). Not applied until wired.
  final double platformRate;

  /// Future tax reserve as a fraction. Not applied until wired.
  final double taxRate;
}

/// Result shape for commission support (platform / lawyer / tax / refund).
class CommissionBreakdown {
  const CommissionBreakdown({
    required this.grossAmount,
    required this.platformCommission,
    required this.lawyerEarnings,
    required this.taxReserve,
    required this.refundAdjustment,
    required this.currency,
  });

  final double grossAmount;
  final double platformCommission;
  final double lawyerEarnings;
  final double taxReserve;
  final double refundAdjustment;
  final String currency;
}
