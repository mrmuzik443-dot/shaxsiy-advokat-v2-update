import 'package:shaxsiy_advokat_v2/features/payment/domain/models/invoice.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/models/payment.dart';

/// Persistence contract for payments and invoices (no implementation yet).
abstract class PaymentRepository {
  Future<Payment?> getById(String paymentId);

  Future<List<Payment>> listByPayer(String payerId);

  Future<List<Payment>> listByPayee(String payeeId);

  Future<void> create(Payment payment);

  Future<void> update(Payment payment);

  Future<Invoice?> getInvoice(String invoiceId);

  Future<void> createInvoice(Invoice invoice);
}
