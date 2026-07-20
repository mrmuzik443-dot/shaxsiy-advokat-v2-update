import 'package:shaxsiy_advokat_v2/features/payment/domain/entities/payment_result.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/services/payment_processor.dart';

class SimulatedPaymentProcessor implements PaymentProcessor {
  const SimulatedPaymentProcessor({this.delay = const Duration(seconds: 2)});

  final Duration delay;

  @override
  Future<PaymentResult> processPayment({
    required String caseId,
    required double amount,
    required String payerId,
  }) async {
    if (caseId.isEmpty || payerId.isEmpty || amount <= 0) {
      return PaymentResult.failure('Noto\'g\'ri to\'lov ma\'lumotlari.');
    }

    await Future<void>.delayed(delay);
    return const PaymentResult.success();
  }
}
