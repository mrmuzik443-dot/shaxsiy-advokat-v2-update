import 'package:shaxsiy_advokat_v2/features/payment/domain/enums/withdrawal_status.dart';

/// Lawyer withdrawal request (data shape only).
class WithdrawalRequest {
  const WithdrawalRequest({
    required this.id,
    required this.lawyerId,
    required this.amount,
    required this.currency,
    required this.status,
    this.destination = '',
    this.note = '',
    this.createdAt,
    this.processedAt,
  });

  final String id;
  final String lawyerId;
  final double amount;
  final String currency;
  final WithdrawalStatus status;
  final String destination;
  final String note;
  final DateTime? createdAt;
  final DateTime? processedAt;
}
