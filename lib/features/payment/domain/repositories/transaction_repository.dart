import 'package:shaxsiy_advokat_v2/features/payment/domain/models/transaction.dart';

/// Persistence contract for ledger transactions (no implementation yet).
abstract class TransactionRepository {
  Future<Transaction?> getById(String transactionId);

  Future<List<Transaction>> listByWallet(String walletId);

  Future<List<Transaction>> listByUser(String userId);

  Future<void> create(Transaction transaction);
}
