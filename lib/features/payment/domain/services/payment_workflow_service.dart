import 'package:shaxsiy_advokat_v2/features/payment/domain/enums/payment_status.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/models/payment.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/models/payment_history_entry.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/models/payment_transition_result.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/workflow/payment_transition_rules.dart';

/// Manages payment status transitions only.
///
/// No Firestore, no gateway APIs, no UI. Callers persist results via
/// [PaymentLifecycleRepository] when wired.
class PaymentWorkflowService {
  /// Applies [toStatus] if allowed; otherwise throws
  /// [InvalidPaymentTransitionException].
  ///
  /// Always produces an immutable [PaymentHistoryEntry].
  PaymentTransitionResult transition({
    required Payment payment,
    required PaymentStatus toStatus,
    required String historyId,
    String actorId = '',
    String note = '',
    DateTime? at,
  }) {
    final fromStatus = payment.status;
    PaymentTransitionRules.validate(fromStatus, toStatus);

    final when = at ?? DateTime.now();
    final updated = payment.copyWith(
      status: toStatus,
      updatedAt: when,
    );
    final history = PaymentHistoryEntry(
      id: historyId,
      paymentId: payment.id,
      fromStatus: fromStatus,
      toStatus: toStatus,
      createdAt: when,
      actorId: actorId,
      note: note,
    );

    return PaymentTransitionResult(payment: updated, historyEntry: history);
  }

  /// Convenience helpers for the happy path / side paths.
  PaymentTransitionResult markPending(Payment payment, {required String historyId, String actorId = ''}) =>
      transition(payment: payment, toStatus: PaymentStatus.pending, historyId: historyId, actorId: actorId);

  PaymentTransitionResult markProcessing(Payment payment, {required String historyId, String actorId = ''}) =>
      transition(payment: payment, toStatus: PaymentStatus.processing, historyId: historyId, actorId: actorId);

  PaymentTransitionResult markPaid(Payment payment, {required String historyId, String actorId = ''}) =>
      transition(payment: payment, toStatus: PaymentStatus.paid, historyId: historyId, actorId: actorId);

  PaymentTransitionResult markEscrow(Payment payment, {required String historyId, String actorId = ''}) =>
      transition(payment: payment, toStatus: PaymentStatus.escrow, historyId: historyId, actorId: actorId);

  PaymentTransitionResult markCompleted(Payment payment, {required String historyId, String actorId = ''}) =>
      transition(payment: payment, toStatus: PaymentStatus.completed, historyId: historyId, actorId: actorId);

  PaymentTransitionResult markClosed(Payment payment, {required String historyId, String actorId = ''}) =>
      transition(payment: payment, toStatus: PaymentStatus.closed, historyId: historyId, actorId: actorId);

  PaymentTransitionResult markCancelled(Payment payment, {required String historyId, String actorId = '', String note = ''}) =>
      transition(payment: payment, toStatus: PaymentStatus.cancelled, historyId: historyId, actorId: actorId, note: note);

  PaymentTransitionResult markFailed(Payment payment, {required String historyId, String actorId = '', String note = ''}) =>
      transition(payment: payment, toStatus: PaymentStatus.failed, historyId: historyId, actorId: actorId, note: note);

  PaymentTransitionResult markRefunded(Payment payment, {required String historyId, String actorId = '', String note = ''}) =>
      transition(payment: payment, toStatus: PaymentStatus.refunded, historyId: historyId, actorId: actorId, note: note);

  bool canTransition(PaymentStatus from, PaymentStatus to) =>
      PaymentTransitionRules.canTransition(from, to);
}
