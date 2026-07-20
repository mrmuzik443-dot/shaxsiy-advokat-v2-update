import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/constants/notification_types.dart';
import 'package:uuid/uuid.dart';

/// Single writer used by both the Client and Lawyer apps. Every event stores
/// the unified notification schema (recipientUid/recipientRole/targetScreen/…)
/// into the existing `notifications` collection.
class FirestoreNotificationWriter {
  FirestoreNotificationWriter({
    FirebaseFirestore? firestore,
    Uuid? uuid,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _uuid = uuid ?? const Uuid();

  final FirebaseFirestore _firestore;
  final Uuid _uuid;

  static const _collection = 'notifications';

  Future<void> notifyRequestAccepted({
    required String clientId,
    required String requestId,
    required String caseId,
    required String caseNumber,
  }) {
    return _create(
      userId: clientId,
      role: NotificationRoles.client,
      type: NotificationTypes.requestAccepted,
      title: 'Advokat murojaatingizni qabul qildi',
      body: '$caseNumber yaratildi.\nKabinet → Ishlarim bo\'limiga o\'ting.',
      caseId: caseId,
      requestId: requestId,
      targetScreen: NotificationTargets.caseWorkspace,
    );
  }

  Future<void> notifyRequestRejected({
    required String clientId,
    required String requestId,
  }) {
    return _create(
      userId: clientId,
      role: NotificationRoles.client,
      type: NotificationTypes.requestRejected,
      title: 'Murojaat rad etildi',
      body: 'Afsuski advokat murojaatingizni rad etdi. '
          'Xuddi shu murojaatni boshqa advokatga yuborishingiz mumkin.',
      caseId: requestId,
      requestId: requestId,
      targetScreen: NotificationTargets.caseWorkspace,
    );
  }

  Future<void> notifyDirectLegalRequest({
    required String lawyerId,
    required String requestId,
    required String clientName,
    required String title,
  }) {
    return _create(
      userId: lawyerId,
      role: NotificationRoles.lawyer,
      type: NotificationTypes.directLegalRequest,
      title: 'Yangi shaxsiy murojaat',
      body: '$clientName: $title',
      requestId: requestId,
    );
  }

  Future<void> notifyNewMessage({
    required String receiverId,
    required String caseId,
    required String messagePreview,
    String recipientRole = '',
  }) {
    final preview = messagePreview.length > 120
        ? '${messagePreview.substring(0, 120)}...'
        : messagePreview;

    return _create(
      userId: receiverId,
      role: recipientRole,
      type: NotificationTypes.newMessage,
      title: 'Yangi xabar',
      body: preview,
      caseId: caseId,
      chatId: caseId,
      targetScreen: NotificationTargets.chat,
    );
  }

  Future<void> notifyPaymentRequested({
    required String clientId,
    required String caseId,
    required String caseNumber,
    required double amount,
  }) {
    return _create(
      userId: clientId,
      role: NotificationRoles.client,
      type: NotificationTypes.paymentRequested,
      title: 'To\'lov talabi',
      body:
          '$caseNumber uchun ${amount.toStringAsFixed(0)} so\'m to\'lov talab qilindi. Ish maydonidagi To\'lov bo\'limiga o\'ting.',
      caseId: caseId,
      targetScreen: NotificationTargets.payment,
    );
  }

  Future<void> notifyPaymentCompleted({
    required String lawyerId,
    required String caseId,
    required String caseNumber,
    required double amount,
    String? paymentId,
  }) {
    return _create(
      userId: lawyerId,
      role: NotificationRoles.lawyer,
      type: NotificationTypes.paymentCompleted,
      title: 'To\'lov amalga oshirildi',
      body:
          '$caseNumber bo\'yicha ${amount.toStringAsFixed(0)} so\'m to\'lov qabul qilindi.',
      caseId: caseId,
      paymentId: paymentId,
      targetScreen: NotificationTargets.caseWorkspace,
    );
  }

  Future<void> notifyCaseCompleted({
    required String receiverId,
    required String caseId,
    required String caseNumber,
    required bool completedByClient,
  }) {
    // If the client completed the case, the receiver is the lawyer and we send
    // them into the workspace; otherwise the client is asked to rate.
    return _create(
      userId: receiverId,
      role: completedByClient
          ? NotificationRoles.lawyer
          : NotificationRoles.client,
      type: NotificationTypes.caseCompleted,
      title: 'Ish yakunlandi',
      body: completedByClient
          ? '$caseNumber mijoz tomonidan yakunlandi.'
          : '$caseNumber advokat tomonidan yakunlandi. Iltimos, advokatni baholang.',
      caseId: caseId,
      targetScreen: completedByClient
          ? NotificationTargets.caseWorkspace
          : NotificationTargets.rating,
    );
  }

  Future<void> notifyDocumentUploaded({
    required String receiverId,
    required String recipientRole,
    required String caseId,
    required String caseNumber,
    required String uploaderName,
  }) {
    return _create(
      userId: receiverId,
      role: recipientRole,
      type: NotificationTypes.newDocument,
      title: 'Yangi hujjat yuklandi',
      body: '$caseNumber: $uploaderName hujjat yukladi.',
      caseId: caseId,
      targetScreen: NotificationTargets.documents,
    );
  }

  Future<void> notifyTaskAssigned({
    required String receiverId,
    required String recipientRole,
    required String caseId,
    required String caseNumber,
    required String taskTitle,
  }) {
    return _create(
      userId: receiverId,
      role: recipientRole,
      type: NotificationTypes.taskAssigned,
      title: 'Yangi vazifa',
      body: '$caseNumber: $taskTitle',
      caseId: caseId,
      targetScreen: NotificationTargets.caseWorkspace,
    );
  }

  Future<void> notifyCaseStatusChanged({
    required String receiverId,
    required String recipientRole,
    required String caseId,
    required String caseNumber,
    required String statusLabel,
  }) {
    return _create(
      userId: receiverId,
      role: recipientRole,
      type: NotificationTypes.caseStatusChanged,
      title: 'Ish holati o\'zgardi',
      body: '$caseNumber: $statusLabel',
      caseId: caseId,
      targetScreen: NotificationTargets.caseWorkspace,
    );
  }

  Future<void> _create({
    required String userId,
    required String type,
    required String title,
    required String body,
    String role = '',
    String? caseId,
    String? chatId,
    String? paymentId,
    String? requestId,
    String targetScreen = NotificationTargets.none,
    Map<String, dynamic>? targetArguments,
  }) async {
    if (userId.isEmpty) return;

    final notificationId = _uuid.v4();

    // Deep-link arguments default to the referenced case when not provided.
    final args = <String, dynamic>{
      ...?targetArguments,
    };
    if (!args.containsKey('caseId') && caseId != null && caseId.isNotEmpty) {
      args['caseId'] = caseId;
    }

    await _firestore.collection(_collection).doc(notificationId).set({
      // Unified schema.
      'notificationId': notificationId,
      'recipientUid': userId,
      'recipientRole': role,
      'type': type,
      'title': title,
      'body': body,
      if (caseId != null && caseId.isNotEmpty) 'caseId': caseId,
      if (chatId != null && chatId.isNotEmpty) 'chatId': chatId,
      if (paymentId != null && paymentId.isNotEmpty) 'paymentId': paymentId,
      if (requestId != null && requestId.isNotEmpty) 'requestId': requestId,
      'targetScreen': targetScreen,
      'targetArguments': args,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
      // Legacy fields kept for backward compatibility with existing docs.
      'id': notificationId,
      'userId': userId,
      'role': role,
    });
  }
}
