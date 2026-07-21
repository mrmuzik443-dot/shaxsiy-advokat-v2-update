import 'package:shaxsiy_advokat_v2/features/payment/domain/enums/payment_status.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/models/payment.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/models/payment_history_entry.dart';

/// Result of a validated status transition (in-memory only).
class PaymentTransitionResult {
  const PaymentTransitionResult({
    required this.payment,
    required this.historyEntry,
  });

  final Payment payment;
  final PaymentHistoryEntry historyEntry;

  PaymentStatus get fromStatus => historyEntry.fromStatus;
  PaymentStatus get toStatus => historyEntry.toStatus;
}
