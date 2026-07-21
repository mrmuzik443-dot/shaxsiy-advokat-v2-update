/// Firestore collection names for the payment lifecycle architecture.
///
/// Constants only — no reads/writes and no gateway integration.
///
/// Note: `payments` already exists for the case payment ledger
/// ([CaseCollections.payments]). Lifecycle wiring must not break that ledger
/// without an explicit migration.
abstract final class PaymentCollections {
  static const payments = 'payments';
  static const paymentHistory = 'payment_history';
  static const escrow = 'escrow';
  static const walletTransactions = 'wallet_transactions';

  /// Foundation / wallet collections (unchanged names).
  static const transactions = 'transactions';
  static const wallets = 'wallets';
  static const withdrawals = 'withdrawals';
  static const invoices = 'invoices';
}
