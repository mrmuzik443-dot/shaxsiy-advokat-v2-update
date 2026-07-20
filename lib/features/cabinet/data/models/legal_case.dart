import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/constants/case_status.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/models/case_file.dart';
import 'package:shaxsiy_advokat_v2/features/payment/data/constants/payment_status.dart';
class LegalCase {
  const LegalCase({
    required this.id,
    required this.caseNumber,
    required this.requestId,
    required this.clientId,
    required this.clientName,
    this.clientPhone = '',
    this.clientPhotoUrl,
    required this.lawyerId,
    required this.lawyerName,
    this.lawyerPhone = '',
    this.lawyerPhotoUrl,
    required this.category,
    required this.title,
    required this.description,
    required this.status,
    required this.files,
    required this.updatedAt,
    required this.paymentStatus,
    this.paymentAmount,
    this.paidAmount = 0,
    this.paymentMethod,
    this.paymentRequestedAt,
    this.paymentPaidAt,
    this.paymentRequestedBy,
    this.paymentServiceId = '',
    this.paymentServiceName = '',
    this.paymentComment = '',
    this.completedAt,
    this.closedAt,
    this.completedBy,
    this.createdAt,
    this.deadline,
    this.budget,
    this.isPinned = false,
    this.agreedPrice,
    this.lastMessage = '',
    this.lastMessageTime,
    this.lastSenderId,
    this.lastSenderRole,
    this.lastActivity,
    this.unreadClient = 0,
    this.unreadLawyer = 0,
    this.isArchived = false,
    this.isDeleted = false,
    this.requestType = '',
    this.targetLawyerId,
    this.rejectedLawyerIds = const [],
    this.invitedLawyerIds = const [],
    this.assignedLawyerIds = const [],
  });

  final String id;
  final String caseNumber;
  final String requestId;
  final String clientId;
  final String clientName;
  final String clientPhone;
  final String? clientPhotoUrl;
  final String lawyerId;
  final String lawyerName;
  final String lawyerPhone;
  final String? lawyerPhotoUrl;
  final String category;
  final String title;
  final String description;
  final String status;
  final List<CaseFile> files;
  final DateTime updatedAt;
  final String paymentStatus;
  final double? paymentAmount;
  final double paidAmount;
  final String? paymentMethod;
  final DateTime? paymentRequestedAt;
  final DateTime? paymentPaidAt;
  final String? paymentRequestedBy;

  /// Which lawyer service the latest payment request was created for.
  final String paymentServiceId;
  final String paymentServiceName;
  final String paymentComment;
  final DateTime? completedAt;
  final DateTime? closedAt;
  final String? completedBy;
  final DateTime? createdAt;
  final DateTime? deadline;
  final double? budget;
  final bool isPinned;
  final double? agreedPrice;
  final String lastMessage;
  final DateTime? lastMessageTime;
  final String? lastSenderId;
  final String? lastSenderRole;
  final DateTime? lastActivity;
  final int unreadClient;
  final int unreadLawyer;
  final bool isArchived;
  final bool isDeleted;
  final String requestType;
  final String? targetLawyerId;
  final List<String> rejectedLawyerIds;

  /// CRM/Admin/Analytics bookkeeping (not yet used by any UI): every lawyer
  /// that ever received this case, and every lawyer that accepted/worked on
  /// it, respectively.
  final List<String> invitedLawyerIds;
  final List<String> assignedLawyerIds;

  /// The private ("Advokatga ish topshirish") case was declined by its
  /// targeted lawyer and is waiting for the client to pick a new lawyer.
  bool get isLawyerRejected => status == CaseStatus.lawyerRejected;

  double get agreedAmount => paymentAmount ?? 0;
  double get remainingAmount {
    final remaining = agreedAmount - paidAmount;
    return remaining > 0 ? remaining : 0;
  }

  bool get isPaymentPending => paymentStatus == PaymentStatus.pending;
  bool get isPaymentRequested => paymentStatus == PaymentStatus.requested;
  bool get isPaymentPaid => paymentStatus == PaymentStatus.paid;
  bool get isCompleted => CaseStatus.isCompleted(status);
  bool get canCompleteCase => isPaymentPaid && !isCompleted;
  factory LegalCase.fromFirestore(String id, Map<String, dynamic> data) {
    return LegalCase(
      id: id,
      caseNumber: data['caseNumber'] as String? ?? '',
      requestId: data['requestId'] as String? ?? id,
      clientId: data['clientId'] as String? ?? data['userId'] as String? ?? '',
      clientName: data['clientName'] as String? ?? '',
      clientPhone: data['clientPhone'] as String? ?? '',
      clientPhotoUrl: _readClientPhotoUrl(data),
      lawyerId:
          data['lawyerId'] as String? ?? data['assignedLawyerId'] as String? ?? '',
      lawyerName: data['lawyerName'] as String? ?? '',
      lawyerPhone: data['lawyerPhone'] as String? ?? '',
      lawyerPhotoUrl: _readPhotoUrl(data),
      category: data['category'] as String? ?? '',
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      status: data['status'] as String? ?? '',
      files: _readFiles(data['files'] ?? data['attachments']),
      updatedAt: _readDate(data['updatedAt']),
      paymentStatus:
          data['paymentStatus'] as String? ?? PaymentStatus.pending,
      paymentAmount: _readAmount(data['paymentAmount']),
      paidAmount: _readAmount(data['paidAmount']) ?? 0,
      paymentMethod: data['paymentMethod'] as String?,
      paymentRequestedAt: _readOptionalDate(data['paymentRequestedAt']),
      paymentPaidAt: _readOptionalDate(data['paymentPaidAt']),
      paymentRequestedBy: data['paymentRequestedBy'] as String?,
      paymentServiceId: data['paymentServiceId'] as String? ?? '',
      paymentServiceName: data['paymentServiceName'] as String? ?? '',
      paymentComment: data['paymentComment'] as String? ?? '',
      completedAt: _readOptionalDate(data['completedAt']),
      closedAt: _readOptionalDate(data['closedAt'] ?? data['completedAt']),
      completedBy: data['completedBy'] as String?,
      createdAt: data['createdAt'] != null ? _readDate(data['createdAt']) : null,
      deadline: _readOptionalDate(data['deadline']),
      budget: _readAmount(data['budget']),
      isPinned: data['isPinned'] as bool? ?? data['isFavorite'] as bool? ?? false,
      agreedPrice:
          _readAmount(data['agreedPrice']) ?? _readAmount(data['paymentAmount']),
      lastMessage: data['lastMessage'] as String? ?? '',
      lastMessageTime:
          _readOptionalDate(data['lastMessageTime'] ?? data['lastMessageAt']),
      lastSenderId: data['lastSenderId'] as String?,
      lastSenderRole: data['lastSenderRole'] as String?,
      lastActivity: _readOptionalDate(data['lastActivity']),
      unreadClient: (data['unreadClient'] as num?)?.toInt() ?? 0,
      unreadLawyer: (data['unreadLawyer'] as num?)?.toInt() ?? 0,
      isArchived: data['isArchived'] as bool? ?? false,
      isDeleted: data['isDeleted'] as bool? ?? false,
      requestType: data['requestType'] as String? ?? '',
      targetLawyerId: data['targetLawyerId'] as String?,
      rejectedLawyerIds: _readStringList(data['rejectedLawyerIds']),
      invitedLawyerIds: _readStringList(data['invitedLawyerIds']),
      assignedLawyerIds: _readStringList(data['assignedLawyerIds']),
    );
  }

  static List<String> _readStringList(Object? value) {
    if (value is! List) return const [];
    return value
        .map((item) => item?.toString() ?? '')
        .where((item) => item.isNotEmpty)
        .toList();
  }

  static DateTime _readDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.now();
  }

  static DateTime? _readOptionalDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  static double? _readAmount(Object? value) {
    if (value is num) return value.toDouble();
    return null;
  }

  static String? _readClientPhotoUrl(Map<String, dynamic> data) {
    for (final key in [
      'clientPhotoUrl',
      'clientPhoto',
      'clientAvatarUrl',
      'userPhotoUrl',
      'userPhoto',
    ]) {
      final value = data[key] as String?;
      if (value != null && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return null;
  }

  static String? _readPhotoUrl(Map<String, dynamic> data) {
    for (final key in [
      'lawyerPhotoUrl',
      'lawyerPhoto',
      'targetLawyerPhoto',
      'lawyerAvatarUrl',
    ]) {
      final value = data[key] as String?;
      if (value != null && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return null;
  }

  static List<CaseFile> _readFiles(Object? value) {
    if (value is! List) return const [];

    return value
        .whereType<Map>()
        .map((file) => CaseFile.fromMap(Map<String, dynamic>.from(file)))
        .toList();
  }
}
