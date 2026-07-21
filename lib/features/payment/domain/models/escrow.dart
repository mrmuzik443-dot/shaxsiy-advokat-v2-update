/// Escrow hold for funds between [paid] and [completed].
enum EscrowStatus {
  held,
  released,
  cancelled,
  refunded,
}

/// Escrow record (data shape + status only — no money movement logic).
class Escrow {
  const Escrow({
    required this.id,
    required this.paymentId,
    required this.amount,
    required this.currency,
    required this.status,
    this.payerId = '',
    this.payeeId = '',
    this.heldAt,
    this.releasedAt,
  });

  final String id;
  final String paymentId;
  final double amount;
  final String currency;
  final EscrowStatus status;
  final String payerId;
  final String payeeId;
  final DateTime? heldAt;
  final DateTime? releasedAt;
}
