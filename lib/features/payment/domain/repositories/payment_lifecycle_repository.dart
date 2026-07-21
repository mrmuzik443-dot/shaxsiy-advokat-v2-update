import 'package:shaxsiy_advokat_v2/features/payment/domain/enums/payment_status.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/models/escrow.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/models/payment.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/models/payment_history_entry.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/models/timeline.dart';

/// Persistence contract for the payment lifecycle workflow.
///
/// Method signatures only — no Firestore or gateway implementation.
abstract class PaymentLifecycleRepository {
  Future<Payment> createPayment(Payment payment);

  Future<void> updateStatus({
    required String paymentId,
    required PaymentStatus status,
    required PaymentHistoryEntry historyEntry,
  });

  Future<Payment?> getPayment(String paymentId);

  Future<Timeline> getTimeline(String paymentId);

  Future<Escrow> createEscrow(Escrow escrow);

  Future<Escrow> releaseEscrow(String escrowId);

  Future<Payment> cancelPayment({
    required String paymentId,
    required PaymentHistoryEntry historyEntry,
  });

  Future<Payment> refundPayment({
    required String paymentId,
    required PaymentHistoryEntry historyEntry,
  });
}
