import 'package:shaxsiy_advokat_v2/features/payment/domain/enums/payment_status.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/exceptions/invalid_payment_transition_exception.dart';

/// Allowed payment status transitions (state machine definition only).
///
/// Happy path:
///   created → pending → processing → paid → escrow → completed → closed
///
/// Side paths: cancel / fail / refund where operationally valid.
abstract final class PaymentTransitionRules {
  static const Map<PaymentStatus, Set<PaymentStatus>> allowed = {
    PaymentStatus.created: {
      PaymentStatus.pending,
      PaymentStatus.cancelled,
      PaymentStatus.failed,
    },
    PaymentStatus.pending: {
      PaymentStatus.processing,
      PaymentStatus.cancelled,
      PaymentStatus.failed,
    },
    PaymentStatus.processing: {
      PaymentStatus.paid,
      PaymentStatus.cancelled,
      PaymentStatus.failed,
    },
    PaymentStatus.paid: {
      PaymentStatus.escrow,
      PaymentStatus.refunded,
    },
    PaymentStatus.escrow: {
      PaymentStatus.completed,
      PaymentStatus.refunded,
      PaymentStatus.cancelled,
    },
    PaymentStatus.completed: {
      PaymentStatus.closed,
    },
    // Terminal states — no outbound transitions.
    PaymentStatus.cancelled: {},
    PaymentStatus.refunded: {},
    PaymentStatus.failed: {},
    PaymentStatus.closed: {},
  };

  static bool canTransition(PaymentStatus from, PaymentStatus to) {
    return allowed[from]?.contains(to) ?? false;
  }

  /// Validates [from] → [to]. Throws [InvalidPaymentTransitionException] if illegal.
  static void validate(PaymentStatus from, PaymentStatus to) {
    if (!canTransition(from, to)) {
      throw InvalidPaymentTransitionException(from: from, to: to);
    }
  }
}
