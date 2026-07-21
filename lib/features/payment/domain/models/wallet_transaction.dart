import 'package:shaxsiy_advokat_v2/features/payment/domain/enums/transaction_type.dart';

/// Wallet ledger entry produced by the payment workflow (data shape only).
class WalletTransaction {
  const WalletTransaction({
    required this.id,
    required this.walletId,
    required this.paymentId,
    required this.type,
    required this.amount,
    required this.currency,
    this.description = '',
    this.createdAt,
  });

  final String id;
  final String walletId;
  final String paymentId;
  final TransactionType type;
  final double amount;
  final String currency;
  final String description;
  final DateTime? createdAt;
}
