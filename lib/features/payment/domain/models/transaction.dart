import 'package:shaxsiy_advokat_v2/features/payment/domain/enums/transaction_type.dart';

/// Ledger transaction record (data shape only).
class Transaction {
  const Transaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.currency,
    this.walletId = '',
    this.paymentId = '',
    this.userId = '',
    this.description = '',
    this.createdAt,
  });

  final String id;
  final TransactionType type;
  final double amount;
  final String currency;
  final String walletId;
  final String paymentId;
  final String userId;
  final String description;
  final DateTime? createdAt;
}
