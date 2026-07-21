/// Supported payment gateways (CLICK / PAYME / UZUM / NONE).
///
/// No gateway SDKs or API clients are wired. [none] means unset / manual.
enum PaymentProvider {
  /// Click
  click,

  /// Payme
  payme,

  /// Uzum
  uzum,

  /// No provider selected
  none,
}
