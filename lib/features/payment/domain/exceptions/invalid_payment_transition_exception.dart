import 'package:shaxsiy_advokat_v2/features/payment/domain/enums/payment_status.dart';

/// Thrown when a payment status transition is not allowed.
class InvalidPaymentTransitionException implements Exception {
  InvalidPaymentTransitionException({
    required this.from,
    required this.to,
    String? message,
  }) : message = message ??
            'Invalid payment transition: ${from.name} -> ${to.name}';

  final PaymentStatus from;
  final PaymentStatus to;
  final String message;

  @override
  String toString() => 'InvalidPaymentTransitionException: $message';
}
