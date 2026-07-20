import 'package:cloud_firestore/cloud_firestore.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    required this.isRead,
    required this.createdAt,
    this.role = '',
    this.caseId,
    this.chatId,
    this.paymentId,
    this.requestId,
    this.targetScreen = '',
    this.targetArguments = const {},
  });

  final String id;

  /// Recipient uid. Read from `recipientUid` with a fallback to the legacy
  /// `userId` field so existing documents keep working.
  final String userId;

  /// Recipient role (`client` / `lawyer`).
  final String role;

  final String title;
  final String body;
  final String type;
  final bool isRead;
  final DateTime? createdAt;

  final String? caseId;
  final String? chatId;
  final String? paymentId;
  final String? requestId;

  /// Logical destination screen for deep-linking.
  final String targetScreen;

  /// Extra arguments used when resolving [targetScreen].
  final Map<String, dynamic> targetArguments;

  factory AppNotification.fromFirestore(String id, Map<String, dynamic> data) {
    return AppNotification(
      id: id,
      userId: (data['recipientUid'] as String?)?.trim().isNotEmpty == true
          ? data['recipientUid'] as String
          : data['userId'] as String? ?? '',
      role: (data['recipientRole'] as String?) ?? data['role'] as String? ?? '',
      title: data['title'] as String? ?? '',
      body: data['body'] as String? ?? '',
      type: data['type'] as String? ?? '',
      isRead: data['isRead'] as bool? ?? false,
      createdAt: _readDate(data['createdAt']),
      caseId: data['caseId'] as String?,
      chatId: data['chatId'] as String?,
      paymentId: data['paymentId'] as String?,
      requestId: data['requestId'] as String?,
      targetScreen: data['targetScreen'] as String? ?? '',
      targetArguments: _readArguments(data['targetArguments']),
    );
  }

  static Map<String, dynamic> _readArguments(Object? value) {
    if (value is Map) {
      return value.map((key, dynamic v) => MapEntry(key.toString(), v));
    }
    return const {};
  }

  static DateTime? _readDate(Object? value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
