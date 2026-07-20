import 'package:cloud_firestore/cloud_firestore.dart';

/// A single entry in the append-only `payments` ledger.
///
/// The case document keeps only summary fields (`paidAmount`,
/// `paymentStatus`, ...); every individual transaction is recorded here so
/// revenue / monthly / per-lawyer statistics are computable directly from
/// Firestore without restructuring.
class CasePayment {
  const CasePayment({
    required this.id,
    required this.caseId,
    required this.caseNumber,
    required this.clientId,
    required this.lawyerId,
    required this.amount,
    required this.status,
    required this.method,
    this.createdAt,
    this.serviceId = '',
    this.serviceName = '',
    this.comment = '',
    this.createdBy = '',
    this.requestedBy = '',
    this.requestedAt,
    this.paidAt,
    this.paymentMethod = '',
    this.currency = 'UZS',
  });

  final String id;
  final String caseId;
  final String caseNumber;
  final String clientId;
  final String lawyerId;
  final double amount;
  final String status;
  final String method;
  final DateTime? createdAt;

  /// Which of the lawyer's own services this transaction/request is for.
  final String serviceId;
  final String serviceName;

  /// Optional lawyer note (e.g. "Dastlabki to'lov", "Davlat boji").
  final String comment;

  /// Who created this ledger entry: `lawyer` (payment request) or `client`
  /// (an actual payment submission).
  final String createdBy;

  /// CRM/Admin/Analytics-ready fields (uid who requested the payment, when it
  /// was requested/paid, standardized method + currency). Additive only —
  /// [createdBy]/[method]/[createdAt] above are kept unchanged for existing
  /// readers.
  final String requestedBy;
  final DateTime? requestedAt;
  final DateTime? paidAt;
  final String paymentMethod;
  final String currency;

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'caseId': caseId,
      'caseNumber': caseNumber,
      'clientId': clientId,
      'lawyerId': lawyerId,
      'amount': amount,
      'status': status,
      'method': method,
      'serviceId': serviceId,
      'serviceName': serviceName,
      'comment': comment,
      'createdBy': createdBy,
      'createdAt': FieldValue.serverTimestamp(),
      'requestedBy': requestedBy,
      'requestedAt':
          requestedAt != null ? Timestamp.fromDate(requestedAt!) : null,
      'paidAt': paidAt != null ? Timestamp.fromDate(paidAt!) : null,
      'paymentMethod': paymentMethod.isNotEmpty ? paymentMethod : method,
      'currency': currency,
    };
  }

  factory CasePayment.fromFirestore(String id, Map<String, dynamic> data) {
    return CasePayment(
      id: data['id'] as String? ?? id,
      caseId: data['caseId'] as String? ?? '',
      caseNumber: data['caseNumber'] as String? ?? '',
      clientId: data['clientId'] as String? ?? '',
      lawyerId: data['lawyerId'] as String? ?? '',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      status: data['status'] as String? ?? '',
      method: data['method'] as String? ?? '',
      serviceId: data['serviceId'] as String? ?? '',
      serviceName: data['serviceName'] as String? ?? '',
      comment: data['comment'] as String? ?? '',
      createdBy: data['createdBy'] as String? ?? '',
      createdAt: _readDate(data['createdAt']),
      requestedBy: data['requestedBy'] as String? ?? '',
      requestedAt: _readDate(data['requestedAt']),
      paidAt: _readDate(data['paidAt']),
      paymentMethod:
          data['paymentMethod'] as String? ?? data['method'] as String? ?? '',
      currency: data['currency'] as String? ?? 'UZS',
    );
  }

  static DateTime? _readDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
