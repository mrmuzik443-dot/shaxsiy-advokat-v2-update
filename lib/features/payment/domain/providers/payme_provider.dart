import 'package:shaxsiy_advokat_v2/features/payment/domain/providers/payment_gateway.dart';

/// Future Payme gateway adapter.
///
/// Interface only — no Payme API calls.
abstract class PaymeProvider implements PaymentGateway {
  @override
  String get providerId => 'payme';
}
