import 'package:shaxsiy_advokat_v2/features/payment/domain/wallet/models/wallet_balance.dart';

/// Lawyer-owned wallet.
class LawyerWallet {
  const LawyerWallet({
    required this.id,
    required this.lawyerId,
    required this.balance,
    this.updatedAt,
  });

  final String id;
  final String lawyerId;
  final WalletBalance balance;
  final DateTime? updatedAt;

  LawyerWallet copyWith({
    String? id,
    String? lawyerId,
    WalletBalance? balance,
    DateTime? updatedAt,
  }) {
    return LawyerWallet(
      id: id ?? this.id,
      lawyerId: lawyerId ?? this.lawyerId,
      balance: balance ?? this.balance,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
