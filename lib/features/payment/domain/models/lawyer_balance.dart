/// Lawyer wallet balance snapshot (data shape only).
class LawyerBalance {
  const LawyerBalance({
    required this.lawyerId,
    required this.available,
    required this.pending,
    required this.currency,
    this.updatedAt,
  });

  final String lawyerId;
  final double available;
  final double pending;
  final String currency;
  final DateTime? updatedAt;
}
