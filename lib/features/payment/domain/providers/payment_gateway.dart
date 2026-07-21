/// Abstract payment gateway contract (Click / Payme / etc.).
///
/// No HTTP, SDK, or secret access. Implementations come later.
abstract class PaymentGateway {
  /// Gateway identifier (e.g. `click`, `payme`).
  String get providerId;

  /// Creates a payment intent / invoice on the provider side (future).
  Future<GatewayCreateResult> createPayment({
    required String paymentId,
    required double amount,
    required String currency,
    required String description,
  });

  /// Checks provider-side status (future).
  Future<GatewayStatusResult> checkStatus({
    required String externalId,
  });

  /// Requests a refund on the provider side (future).
  Future<GatewayRefundResult> refund({
    required String externalId,
    required double amount,
  });
}

class GatewayCreateResult {
  const GatewayCreateResult({
    required this.externalId,
    this.redirectUrl = '',
  });

  final String externalId;
  final String redirectUrl;
}

class GatewayStatusResult {
  const GatewayStatusResult({
    required this.externalId,
    required this.statusName,
  });

  final String externalId;
  final String statusName;
}

class GatewayRefundResult {
  const GatewayRefundResult({
    required this.externalId,
    required this.success,
  });

  final String externalId;
  final bool success;
}
