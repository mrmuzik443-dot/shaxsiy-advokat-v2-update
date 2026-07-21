import 'package:shaxsiy_advokat_v2/features/payment/domain/models/lawyer_balance.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/models/withdrawal_request.dart';

/// Persistence contract for wallets and withdrawals (no implementation yet).
abstract class WalletRepository {
  Future<LawyerBalance?> getBalance(String lawyerId);

  Future<void> upsertBalance(LawyerBalance balance);

  Future<WithdrawalRequest?> getWithdrawal(String withdrawalId);

  Future<List<WithdrawalRequest>> listWithdrawals(String lawyerId);

  Future<void> createWithdrawal(WithdrawalRequest request);

  Future<void> updateWithdrawal(WithdrawalRequest request);
}
