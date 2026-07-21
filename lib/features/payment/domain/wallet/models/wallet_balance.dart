/// Atomic wallet balance buckets (provider-independent).
///
/// [totalBalance] and [withdrawableBalance] are derived fields; use
/// [BalanceCalculator] to recompute after mutations.
class WalletBalance {
  const WalletBalance({
    required this.availableBalance,
    required this.pendingBalance,
    required this.escrowBalance,
    required this.frozenBalance,
    required this.withdrawableBalance,
    required this.totalBalance,
    this.currency = 'UZS',
  });

  /// Zeroed balance in [currency].
  const WalletBalance.zero({this.currency = 'UZS'})
      : availableBalance = 0,
        pendingBalance = 0,
        escrowBalance = 0,
        frozenBalance = 0,
        withdrawableBalance = 0,
        totalBalance = 0;

  final double availableBalance;
  final double pendingBalance;
  final double escrowBalance;
  final double frozenBalance;
  final double withdrawableBalance;
  final double totalBalance;
  final String currency;

  WalletBalance copyWith({
    double? availableBalance,
    double? pendingBalance,
    double? escrowBalance,
    double? frozenBalance,
    double? withdrawableBalance,
    double? totalBalance,
    String? currency,
  }) {
    return WalletBalance(
      availableBalance: availableBalance ?? this.availableBalance,
      pendingBalance: pendingBalance ?? this.pendingBalance,
      escrowBalance: escrowBalance ?? this.escrowBalance,
      frozenBalance: frozenBalance ?? this.frozenBalance,
      withdrawableBalance: withdrawableBalance ?? this.withdrawableBalance,
      totalBalance: totalBalance ?? this.totalBalance,
      currency: currency ?? this.currency,
    );
  }
}
