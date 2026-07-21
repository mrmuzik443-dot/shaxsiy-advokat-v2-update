import 'package:shaxsiy_advokat_v2/features/payment/domain/wallet/models/wallet_balance.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/wallet/models/wallet_history.dart';

/// Aggregated wallet view for dashboards / statements (data shape only).
class WalletSummary {
  const WalletSummary({
    required this.walletId,
    required this.ownerId,
    required this.ownerType,
    required this.balance,
    this.historyCount = 0,
    this.lastHistory,
    this.updatedAt,
  });

  final String walletId;
  final String ownerId;

  /// `platform` | `lawyer`
  final String ownerType;
  final WalletBalance balance;
  final int historyCount;
  final WalletHistory? lastHistory;
  final DateTime? updatedAt;
}
