import 'package:shaxsiy_advokat_v2/features/payment/domain/wallet/models/wallet_balance.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/wallet/services/balance_calculator.dart';

/// Thrown when a withdrawal request fails validation.
class WithdrawalValidationException implements Exception {
  WithdrawalValidationException(this.message);
  final String message;

  @override
  String toString() => 'WithdrawalValidationException: $message';
}

/// Validates withdrawal amounts against wallet balances (no payout APIs).
class WithdrawalValidator {
  const WithdrawalValidator({
    this.balanceCalculator = const BalanceCalculator(),
  });

  final BalanceCalculator balanceCalculator;

  /// Ensures [amount] is positive and ≤ withdrawable balance.
  void validate({
    required WalletBalance balance,
    required double amount,
  }) {
    if (amount <= 0) {
      throw WithdrawalValidationException('Withdrawal amount must be positive.');
    }
    final current = balanceCalculator.recalculate(balance);
    if (amount > current.withdrawableBalance) {
      throw WithdrawalValidationException(
        'Insufficient withdrawable balance '
        '(requested: $amount, available: ${current.withdrawableBalance}).',
      );
    }
  }

  bool canWithdraw({
    required WalletBalance balance,
    required double amount,
  }) {
    try {
      validate(balance: balance, amount: amount);
      return true;
    } on WithdrawalValidationException {
      return false;
    }
  }
}
