class PaymentResult {
  const PaymentResult({required this.success, this.errorMessage});

  const PaymentResult.success() : this(success: true);

  PaymentResult.failure(String message)
      : this(success: false, errorMessage: message);

  final bool success;
  final String? errorMessage;
}
