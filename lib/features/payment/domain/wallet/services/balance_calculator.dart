import 'package:shaxsiy_advokat_v2/features/payment/domain/wallet/models/wallet_balance.dart';

/// Derives [WalletBalance.totalBalance] and [WalletBalance.withdrawableBalance].
class BalanceCalculator {
  const BalanceCalculator();

  /// total = available + pending + escrow + frozen
  double totalBalance({
    required double availableBalance,
    required double pendingBalance,
    required double escrowBalance,
    required double frozenBalance,
  }) {
    return availableBalance + pendingBalance + escrowBalance + frozenBalance;
  }

  /// Withdrawable = available − frozen (never negative).
  /// Pending and escrow are not withdrawable.
  double withdrawableBalance({
    required double availableBalance,
    required double frozenBalance,
  }) {
    final value = availableBalance - frozenBalance;
    return value < 0 ? 0 : value;
  }

  /// Returns a copy with total and withdrawable recomputed from buckets.
  WalletBalance recalculate(WalletBalance balance) {
    final total = totalBalance(
      availableBalance: balance.availableBalance,
      pendingBalance: balance.pendingBalance,
      escrowBalance: balance.escrowBalance,
      frozenBalance: balance.frozenBalance,
    );
    final withdrawable = withdrawableBalance(
      availableBalance: balance.availableBalance,
      frozenBalance: balance.frozenBalance,
    );
    return balance.copyWith(
      totalBalance: total,
      withdrawableBalance: withdrawable,
    );
  }

  Map<String, double> snapshot(WalletBalance balance) {
    return {
      'availableBalance': balance.availableBalance,
      'pendingBalance': balance.pendingBalance,
      'escrowBalance': balance.escrowBalance,
      'frozenBalance': balance.frozenBalance,
      'withdrawableBalance': balance.withdrawableBalance,
      'totalBalance': balance.totalBalance,
    };
  }
}
