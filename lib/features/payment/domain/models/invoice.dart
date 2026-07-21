import 'package:shaxsiy_advokat_v2/features/payment/domain/enums/payment_status.dart';

/// Invoice issued for a payable amount (data shape only).
class Invoice {
  const Invoice({
    required this.id,
    required this.amount,
    required this.currency,
    required this.status,
    this.clientId = '',
    this.lawyerId = '',
    this.caseId = '',
    this.description = '',
    this.dueAt,
    this.createdAt,
    this.paidAt,
  });

  final String id;
  final double amount;
  final String currency;
  final PaymentStatus status;
  final String clientId;
  final String lawyerId;
  final String caseId;
  final String description;
  final DateTime? dueAt;
  final DateTime? createdAt;
  final DateTime? paidAt;
}
