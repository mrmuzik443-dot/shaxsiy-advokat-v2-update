import 'package:shaxsiy_advokat_v2/features/payment/domain/wallet/models/lawyer_wallet.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/wallet/models/wallet_balance.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/wallet/models/wallet_history.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/wallet/services/balance_calculator.dart';

/// In-memory result of a wallet mutation (persist via repository later).
class WalletMutationResult {
  const WalletMutationResult({
    required this.balance,
    required this.history,
  });

  final WalletBalance balance;
  final WalletHistory history;
}

/// Core wallet engine: balance mutations + immutable history (no I/O).
///
/// Does not call payment gateways and does not alter payment workflow.
class WalletEngine {
  WalletEngine({
    BalanceCalculator? balanceCalculator,
  }) : _calc = balanceCalculator ?? const BalanceCalculator();

  final BalanceCalculator _calc;

  /// Credits available balance.
  WalletMutationResult creditAvailable({
    required String walletId,
    required WalletBalance current,
    required double amount,
    required String historyId,
    String paymentId = '',
    String actorId = '',
    String note = '',
    DateTime? at,
  }) {
    return _mutate(
      walletId: walletId,
      current: current,
      amount: amount,
      type: WalletHistoryType.creditAvailable,
      historyId: historyId,
      paymentId: paymentId,
      actorId: actorId,
      note: note,
      at: at,
      apply: (b) => b.copyWith(availableBalance: b.availableBalance + amount),
    );
  }

  /// Debits available balance (e.g. withdrawal).
  WalletMutationResult debitAvailable({
    required String walletId,
    required WalletBalance current,
    required double amount,
    required String historyId,
    String paymentId = '',
    String actorId = '',
    String note = '',
    DateTime? at,
  }) {
    return _mutate(
      walletId: walletId,
      current: current,
      amount: amount,
      type: WalletHistoryType.debitAvailable,
      historyId: historyId,
      paymentId: paymentId,
      actorId: actorId,
      note: note,
      at: at,
      apply: (b) => b.copyWith(availableBalance: b.availableBalance - amount),
    );
  }

  /// Moves funds into escrow hold.
  WalletMutationResult holdEscrow({
    required String walletId,
    required WalletBalance current,
    required double amount,
    required String historyId,
    String paymentId = '',
    String actorId = '',
    String note = '',
    DateTime? at,
  }) {
    return _mutate(
      walletId: walletId,
      current: current,
      amount: amount,
      type: WalletHistoryType.holdEscrow,
      historyId: historyId,
      paymentId: paymentId,
      actorId: actorId,
      note: note,
      at: at,
      apply: (b) => b.copyWith(
        pendingBalance: b.pendingBalance - amount,
        escrowBalance: b.escrowBalance + amount,
      ),
    );
  }

  /// Releases escrow into available (lawyer earnings after case complete).
  WalletMutationResult releaseEscrowToAvailable({
    required String walletId,
    required WalletBalance current,
    required double amount,
    required String historyId,
    String paymentId = '',
    String actorId = '',
    String note = '',
    DateTime? at,
  }) {
    return _mutate(
      walletId: walletId,
      current: current,
      amount: amount,
      type: WalletHistoryType.releaseEscrow,
      historyId: historyId,
      paymentId: paymentId,
      actorId: actorId,
      note: note,
      at: at,
      apply: (b) => b.copyWith(
        escrowBalance: b.escrowBalance - amount,
        availableBalance: b.availableBalance + amount,
      ),
    );
  }

  /// Credits pending (payment initiated, not yet cleared).
  WalletMutationResult creditPending({
    required String walletId,
    required WalletBalance current,
    required double amount,
    required String historyId,
    String paymentId = '',
    String actorId = '',
    String note = '',
    DateTime? at,
  }) {
    return _mutate(
      walletId: walletId,
      current: current,
      amount: amount,
      type: WalletHistoryType.creditPending,
      historyId: historyId,
      paymentId: paymentId,
      actorId: actorId,
      note: note,
      at: at,
      apply: (b) => b.copyWith(pendingBalance: b.pendingBalance + amount),
    );
  }

  /// Freezes part of available funds.
  WalletMutationResult freeze({
    required String walletId,
    required WalletBalance current,
    required double amount,
    required String historyId,
    String paymentId = '',
    String actorId = '',
    String note = '',
    DateTime? at,
  }) {
    return _mutate(
      walletId: walletId,
      current: current,
      amount: amount,
      type: WalletHistoryType.freeze,
      historyId: historyId,
      paymentId: paymentId,
      actorId: actorId,
      note: note,
      at: at,
      apply: (b) => b.copyWith(
        availableBalance: b.availableBalance - amount,
        frozenBalance: b.frozenBalance + amount,
      ),
    );
  }

  /// Applies platform commission credit to platform wallet available.
  WalletMutationResult creditPlatformCommission({
    required String walletId,
    required WalletBalance current,
    required double amount,
    required String historyId,
    String paymentId = '',
    String actorId = '',
    String note = '',
    DateTime? at,
  }) {
    return _mutate(
      walletId: walletId,
      current: current,
      amount: amount,
      type: WalletHistoryType.commissionPlatform,
      historyId: historyId,
      paymentId: paymentId,
      actorId: actorId,
      note: note,
      at: at,
      apply: (b) => b.copyWith(availableBalance: b.availableBalance + amount),
    );
  }

  /// Applies lawyer earnings credit to available.
  WalletMutationResult creditLawyerEarnings({
    required LawyerWallet wallet,
    required double amount,
    required String historyId,
    String paymentId = '',
    String actorId = '',
    String note = '',
    DateTime? at,
  }) {
    return _mutate(
      walletId: wallet.id,
      current: wallet.balance,
      amount: amount,
      type: WalletHistoryType.earningsLawyer,
      historyId: historyId,
      paymentId: paymentId,
      actorId: actorId,
      note: note,
      at: at,
      apply: (b) => b.copyWith(availableBalance: b.availableBalance + amount),
    );
  }

  WalletMutationResult _mutate({
    required String walletId,
    required WalletBalance current,
    required double amount,
    required WalletHistoryType type,
    required String historyId,
    required WalletBalance Function(WalletBalance) apply,
    String paymentId = '',
    String actorId = '',
    String note = '',
    DateTime? at,
  }) {
    if (amount < 0) {
      throw ArgumentError.value(amount, 'amount', 'Must be >= 0');
    }
    final before = _calc.recalculate(current);
    final afterRaw = apply(before);
    final after = _calc.recalculate(afterRaw);
    final history = WalletHistory(
      id: historyId,
      walletId: walletId,
      type: type,
      amount: amount,
      currency: before.currency,
      balanceBefore: _calc.snapshot(before),
      balanceAfter: _calc.snapshot(after),
      createdAt: at ?? DateTime.now(),
      paymentId: paymentId,
      actorId: actorId,
      note: note,
    );
    return WalletMutationResult(balance: after, history: history);
  }
}
