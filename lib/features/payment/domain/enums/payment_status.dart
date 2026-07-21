/// Full payment transaction lifecycle states.
///
/// Used only by the provider-independent workflow (not the case ledger
/// string constants in `data/constants/payment_status.dart`).
enum PaymentStatus {
  created,
  pending,
  processing,
  paid,
  escrow,
  completed,
  cancelled,
  refunded,
  failed,
  closed,
}
