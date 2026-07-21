import 'package:shaxsiy_advokat_v2/features/payment/domain/wallet/models/wallet_balance.dart';

/// Platform-owned wallet (commissions, fees, adjustments).
class PlatformWallet {
  const PlatformWallet({
    required this.id,
    required this.balance,
    this.updatedAt,
  });

  /// Canonical singleton id for the platform wallet document.
  static const defaultId = 'platform';

  final String id;
  final WalletBalance balance;
  final DateTime? updatedAt;

  PlatformWallet copyWith({
    String? id,
    WalletBalance? balance,
    DateTime? updatedAt,
  }) {
    return PlatformWallet(
      id: id ?? this.id,
      balance: balance ?? this.balance,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
