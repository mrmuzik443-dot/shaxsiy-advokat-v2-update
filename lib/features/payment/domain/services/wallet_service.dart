import 'package:shaxsiy_advokat_v2/features/payment/domain/models/lawyer_balance.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/models/withdrawal_request.dart';

/// Application service for lawyer wallet operations (no logic yet).
abstract class WalletService {
  Future<LawyerBalance?> getBalance(String lawyerId);

  Future<WithdrawalRequest> requestWithdrawal({
    required String lawyerId,
    required double amount,
    required String currency,
    String destination = '',
    String note = '',
  });

  Future<List<WithdrawalRequest>> listWithdrawals(String lawyerId);
}
