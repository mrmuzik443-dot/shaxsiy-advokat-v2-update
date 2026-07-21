import 'package:shaxsiy_advokat_v2/features/payment/domain/wallet/models/lawyer_wallet.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/wallet/models/platform_wallet.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/wallet/models/wallet_history.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/wallet/models/wallet_summary.dart';

/// Persistence contract for the wallet engine (no Firestore implementation).
abstract class WalletEngineRepository {
  Future<PlatformWallet?> getPlatformWallet();

  Future<void> savePlatformWallet(PlatformWallet wallet);

  Future<LawyerWallet?> getLawyerWallet(String lawyerId);

  Future<void> saveLawyerWallet(LawyerWallet wallet);

  Future<void> appendHistory(WalletHistory history);

  Future<List<WalletHistory>> listHistory(String walletId, {int limit = 50});

  Future<WalletSummary?> getSummary(String walletId);

  Future<void> saveSummary(WalletSummary summary);
}
