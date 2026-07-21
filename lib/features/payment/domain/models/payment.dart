import 'package:shaxsiy_advokat_v2/features/payment/domain/enums/payment_provider.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/enums/payment_status.dart';

/// Provider-independent payment record (data shape only).
class Payment {
  const Payment({
    required this.id,
    required this.amount,
    required this.currency,
    required this.status,
    required this.provider,
    this.payerId = '',
    this.payeeId = '',
    this.invoiceId = '',
    this.caseId = '',
    this.externalId = '',
    this.escrowId = '',
    this.createdAt,
    this.updatedAt,
  });

  /// Factory for a newly created payment (status = [PaymentStatus.created]).
  factory Payment.created({
    required String id,
    required double amount,
    required String currency,
    required PaymentProvider provider,
    String payerId = '',
    String payeeId = '',
    String invoiceId = '',
    String caseId = '',
    DateTime? createdAt,
  }) {
    final now = createdAt ?? DateTime.now();
    return Payment(
      id: id,
      amount: amount,
      currency: currency,
      status: PaymentStatus.created,
      provider: provider,
      payerId: payerId,
      payeeId: payeeId,
      invoiceId: invoiceId,
      caseId: caseId,
      createdAt: now,
      updatedAt: now,
    );
  }

  final String id;
  final double amount;
  final String currency;
  final PaymentStatus status;
  final PaymentProvider provider;
  final String payerId;
  final String payeeId;
  final String invoiceId;
  final String caseId;
  final String externalId;
  final String escrowId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Payment copyWith({
    String? id,
    double? amount,
    String? currency,
    PaymentStatus? status,
    PaymentProvider? provider,
    String? payerId,
    String? payeeId,
    String? invoiceId,
    String? caseId,
    String? externalId,
    String? escrowId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Payment(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      status: status ?? this.status,
      provider: provider ?? this.provider,
      payerId: payerId ?? this.payerId,
      payeeId: payeeId ?? this.payeeId,
      invoiceId: invoiceId ?? this.invoiceId,
      caseId: caseId ?? this.caseId,
      externalId: externalId ?? this.externalId,
      escrowId: escrowId ?? this.escrowId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
