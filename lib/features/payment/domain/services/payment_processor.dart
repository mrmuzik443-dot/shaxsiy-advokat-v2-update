import 'package:shaxsiy_advokat_v2/features/payment/domain/entities/payment_result.dart';

/// Abstraction for payment gateway integration.
/// Replace [SimulatedPaymentProcessor] with Click/Payme/Uzum implementation later.
abstract class PaymentProcessor {
  Future<PaymentResult> processPayment({
    required String caseId,
    required double amount,
    required String payerId,
  });
}
