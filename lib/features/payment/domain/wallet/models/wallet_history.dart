/// Reason / type for an immutable wallet history entry.
enum WalletHistoryType {
  creditAvailable,
  debitAvailable,
  creditPending,
  debitPending,
  holdEscrow,
  releaseEscrow,
  freeze,
  unfreeze,
  commissionPlatform,
  earningsLawyer,
  refundAdjustment,
  taxReserve,
  withdrawalRequest,
  withdrawalPaid,
  recalculation,
}

/// Immutable record of a single wallet balance change.
class WalletHistory {
  const WalletHistory({
    required this.id,
    required this.walletId,
    required this.type,
    required this.amount,
    required this.currency,
    required this.balanceBefore,
    required this.balanceAfter,
    required this.createdAt,
    this.paymentId = '',
    this.actorId = '',
    this.note = '',
  });

  final String id;
  final String walletId;
  final WalletHistoryType type;
  final double amount;
  final String currency;

  /// Serialized snapshot of balances before the change (bucket totals).
  final Map<String, double> balanceBefore;

  /// Serialized snapshot of balances after the change.
  final Map<String, double> balanceAfter;

  final DateTime createdAt;
  final String paymentId;
  final String actorId;
  final String note;
}
