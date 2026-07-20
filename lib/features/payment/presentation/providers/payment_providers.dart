import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/firestore_lawyer_repository.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_service_entry.dart';
import 'package:shaxsiy_advokat_v2/features/payment/data/constants/payment_status.dart';
import 'package:shaxsiy_advokat_v2/features/payment/data/models/case_payment.dart';
import 'package:shaxsiy_advokat_v2/features/payment/data/repositories/firestore_case_payment_repository.dart';
import 'package:shaxsiy_advokat_v2/features/payment/data/repositories/firestore_payment_ledger_repository.dart';
import 'package:shaxsiy_advokat_v2/features/payment/data/services/simulated_payment_processor.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/repositories/case_payment_repository.dart';
import 'package:shaxsiy_advokat_v2/features/payment/domain/services/payment_processor.dart';

final casePaymentRepositoryProvider = Provider<CasePaymentRepository>(
  (ref) => FirestoreCasePaymentRepository(),
);

final paymentProcessorProvider = Provider<PaymentProcessor>(
  (ref) => const SimulatedPaymentProcessor(),
);

final paymentLedgerRepositoryProvider =
    Provider<FirestorePaymentLedgerRepository>(
  (ref) => FirestorePaymentLedgerRepository(),
);

/// Realtime payment history (ledger) for a single case.
final casePaymentsStreamProvider =
    StreamProvider.family<List<CasePayment>, String>((ref, caseId) {
  return ref.watch(paymentLedgerRepositoryProvider).watchCasePayments(caseId);
});

final lawyerRepositoryProvider = Provider<FirestoreLawyerRepository>(
  (ref) => FirestoreLawyerRepository(),
);

/// The lawyer's own enabled services, used to populate the "Xizmat turi"
/// dropdown when creating a payment request. Real-time from `lawyers/{uid}`.
final lawyerOwnServicesProvider =
    StreamProvider.family<List<LawyerServiceEntry>, String>((ref, lawyerId) {
  if (lawyerId.isEmpty) return Stream.value(const []);
  return ref.watch(lawyerRepositoryProvider).watchLawyerProfile(lawyerId).map(
        (profile) =>
            profile?.serviceEntries.where((s) => s.enabled).toList() ??
            const [],
      );
});

/// Realtime income for the current lawyer in the current calendar month.
///
/// Reads the append-only `payments` ledger for `lawyerId == currentUser` and
/// sums only successfully completed transfers (excludes pending / cancelled /
/// rejected / refunded). Recomputes automatically whenever a new payment is
/// recorded. Future-ready for the full income/analytics module.
final lawyerMonthlyIncomeProvider = StreamProvider<double>((ref) {
  final lawyerId = FirebaseAuth.instance.currentUser?.uid;
  if (lawyerId == null || lawyerId.isEmpty) {
    return Stream<double>.value(0);
  }

  return ref
      .watch(paymentLedgerRepositoryProvider)
      .watchLawyerPayments(lawyerId)
      .map((payments) {
    final now = DateTime.now();
    var total = 0.0;
    for (final payment in payments) {
      final date = payment.createdAt;
      if (date == null) continue;
      if (date.year != now.year || date.month != now.month) continue;
      if (!PaymentStatus.countsAsIncome(payment.status)) continue;
      total += payment.amount;
    }
    return total;
  });
});
