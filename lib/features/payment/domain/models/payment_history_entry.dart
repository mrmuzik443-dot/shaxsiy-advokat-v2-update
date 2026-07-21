import 'package:shaxsiy_advokat_v2/features/payment/domain/enums/payment_status.dart';

/// Immutable record of a single payment status change.
class PaymentHistoryEntry {
  const PaymentHistoryEntry({
    required this.id,
    required this.paymentId,
    required this.fromStatus,
    required this.toStatus,
    required this.createdAt,
    this.actorId = '',
    this.note = '',
  });

  final String id;
  final String paymentId;
  final PaymentStatus fromStatus;
  final PaymentStatus toStatus;
  final DateTime createdAt;
  final String actorId;
  final String note;
}
