import 'package:shaxsiy_advokat_v2/features/payment/domain/models/payment_history_entry.dart';

/// Ordered payment status history for a single payment.
class Timeline {
  const Timeline({
    required this.paymentId,
    required this.entries,
  });

  final String paymentId;

  /// Immutable history entries, oldest → newest convention for callers.
  final List<PaymentHistoryEntry> entries;

  bool get isEmpty => entries.isEmpty;

  int get length => entries.length;
}
