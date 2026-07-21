import 'package:shaxsiy_advokat_v2/features/payment/domain/enums/payment_provider.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/models/payment.dart';

/// Application service for initiating / querying payments (no logic yet).
abstract class PaymentService {
  Future<Payment> initiatePayment({
    required double amount,
    required String currency,
    required String payerId,
    required String payeeId,
    PaymentProvider provider = PaymentProvider.none,
    String invoiceId = '',
    String caseId = '',
  });

  Future<Payment?> getPayment(String paymentId);

  Future<PaymentStatusResult> checkStatus(String paymentId);
}

/// Lightweight status DTO for [PaymentService.checkStatus].
class PaymentStatusResult {
  const PaymentStatusResult({
    required this.paymentId,
    required this.statusName,
  });

  final String paymentId;
  final String statusName;
}
