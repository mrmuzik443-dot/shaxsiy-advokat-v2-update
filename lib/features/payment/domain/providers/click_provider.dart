import 'package:shaxsiy_advokat_v2/features/payment/domain/providers/payment_gateway.dart';

/// Future Click gateway adapter.
///
/// Interface only — no Click API calls.
abstract class ClickProvider implements PaymentGateway {
  @override
  String get providerId => 'click';
}
