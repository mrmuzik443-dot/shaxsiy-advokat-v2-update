import 'package:shaxsiy_advokat_v2/features/payment/domain/wallet/models/commission_breakdown.dart';

/// Commission / earnings / tax / refund split helpers.
///
/// Structure prepared for platform commission, lawyer earnings, refund
/// adjustments, and future taxes. Rate policy is not production-wired.
class CommissionCalculator {
  const CommissionCalculator();

  /// Splits [input.grossAmount] using optional rates on [CommissionInput].
  ///
  /// Does not persist or call gateways. Default rates of 0 leave full amount
  /// as lawyer earnings (safe no-op until product rates are configured).
  CommissionBreakdown calculate(CommissionInput input) {
    final gross = input.grossAmount;
    final platform = _clampNonNegative(gross * input.platformRate);
    final tax = _clampNonNegative(gross * input.taxRate);
    final lawyer = _clampNonNegative(gross - platform - tax);
    return CommissionBreakdown(
      grossAmount: gross,
      platformCommission: platform,
      lawyerEarnings: lawyer,
      taxReserve: tax,
      refundAdjustment: 0,
      currency: input.currency,
    );
  }

  /// Prepares a refund adjustment breakdown (no money movement).
  CommissionBreakdown refundAdjustment({
    required double refundAmount,
    required String currency,
  }) {
    return CommissionBreakdown(
      grossAmount: 0,
      platformCommission: 0,
      lawyerEarnings: 0,
      taxReserve: 0,
      refundAdjustment: refundAmount,
      currency: currency,
    );
  }

  double _clampNonNegative(double value) => value < 0 ? 0 : value;
}
