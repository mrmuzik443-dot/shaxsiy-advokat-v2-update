import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/constants/notification_types.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/models/app_notification.dart';

class FirestoreNotificationRepository {
  FirestoreNotificationRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const _collection = 'notifications';
  static const _guestAppUpdateNotificationId = 'app_update_guest';

  static AppNotification? _guestAppUpdateNotification;
  static final _guestNotificationsController =
      StreamController<List<AppNotification>>.broadcast();

  CollectionReference<Map<String, dynamic>> get _notifications =>
      _firestore.collection(_collection);

  String? get _currentUserId => _auth.currentUser?.uid;

  String _appUpdateNotificationId(String userId) => 'app_update_$userId';

  Stream<List<AppNotification>> watchClientNotifications() {
    return watchNotificationsForCurrentUser();
  }

  Stream<List<AppNotification>> watchLawyerNotifications() {
    return watchNotificationsForCurrentUser();
  }

  /// Notification Center feed: only UNREAD notifications. As soon as a
  /// notification is marked read it drops out of this stream, which removes it
  /// from the list instantly. Filtering is done client-side on top of the
  /// existing single-field query so no extra composite index is required.
  Stream<List<AppNotification>> watchUnreadNotificationsForCurrentUser() {
    return watchNotificationsForCurrentUser().map(
      (notifications) =>
          notifications.where((n) => !n.isRead).toList(growable: false),
    );
  }

  Stream<List<AppNotification>> watchNotificationsForCurrentUser() {
    final userId = _currentUserId;
    if (userId == null) return _watchGuestNotifications();

    return _notifications
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map(
          (snapshot) {
            final notifications = snapshot.docs
                .map(
                  (doc) => AppNotification.fromFirestore(doc.id, doc.data()),
                )
                .toList();
            notifications.sort(_compareByCreatedAtDesc);
            return notifications;
          },
        )
        .transform(
          StreamTransformer<List<AppNotification>, List<AppNotification>>
              .fromHandlers(
            handleData: (data, sink) => sink.add(data),
            handleError: (_, _, sink) => sink.add(const []),
          ),
        );
  }

  int _compareByCreatedAtDesc(AppNotification a, AppNotification b) {
    final aTime = a.createdAt;
    final bTime = b.createdAt;
    if (aTime == null && bTime == null) return 0;
    if (aTime == null) return 1;
    if (bTime == null) return -1;
    return bTime.compareTo(aTime);
  }

  Stream<int> watchClientUnreadCount() {
    return watchClientNotifications().map(_countUnread);
  }

  Stream<int> watchUnreadCount() {
    return watchLawyerNotifications().map(_countUnread);
  }

  int _countUnread(List<AppNotification> notifications) {
    return notifications.where((notification) => !notification.isRead).length;
  }

  Future<void> markAsRead(String notificationId) async {
    if (notificationId == _guestAppUpdateNotificationId) {
      final notification = _guestAppUpdateNotification;
      if (notification == null) return;
      _guestAppUpdateNotification = AppNotification(
        id: notification.id,
        userId: notification.userId,
        title: notification.title,
        body: notification.body,
        type: notification.type,
        isRead: true,
        createdAt: notification.createdAt,
        role: notification.role,
        caseId: notification.caseId,
        chatId: notification.chatId,
        paymentId: notification.paymentId,
        requestId: notification.requestId,
        targetScreen: notification.targetScreen,
        targetArguments: notification.targetArguments,
      );
      _emitGuestNotifications();
      return;
    }

    await _notifications.doc(notificationId).update({'isRead': true});
  }

  Future<void> deleteNotification(String notificationId) async {
    if (notificationId == _guestAppUpdateNotificationId) {
      _guestAppUpdateNotification = null;
      _emitGuestNotifications();
      return;
    }

    await _notifications.doc(notificationId).delete();
  }

  Future<void> syncAppUpdateNotification({
    required bool shouldNotify,
    required String latestVersion,
    required String downloadUrl,
    String role = '',
  }) async {
    final userId = _currentUserId;
    if (userId == null) {
      _syncGuestAppUpdateNotification(
        shouldNotify: shouldNotify,
        latestVersion: latestVersion,
        downloadUrl: downloadUrl,
      );
      return;
    }

    final notificationId = _appUpdateNotificationId(userId);
    final notificationRef = _notifications.doc(notificationId);

    if (!shouldNotify) {
      await notificationRef.delete();
      return;
    }

    final snapshot = await notificationRef.get();
    final existingData = snapshot.data();
    final targetArguments = existingData?['targetArguments'];
    final existingVersion = targetArguments is Map
        ? targetArguments['latestVersion'] as String?
        : null;
    final shouldResetUnread = !snapshot.exists || existingVersion != latestVersion;

    await notificationRef.set(
      {
        'notificationId': notificationId,
        'recipientUid': userId,
        'recipientRole': role,
        'type': NotificationTypes.appUpdate,
        'title': 'Ilovaning yangi versiyasi mavjud',
        'body': 'Yangi versiyani o\'rnatish tavsiya etiladi.',
        'targetScreen': NotificationTargets.appUpdate,
        'targetArguments': {
          'latestVersion': latestVersion,
          'downloadUrl': downloadUrl,
        },
        'isRead': false,
        'createdAt': shouldResetUnread
            ? FieldValue.serverTimestamp()
            : existingData?['createdAt'] ?? FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'id': notificationId,
        'userId': userId,
        'role': role,
      },
      SetOptions(merge: true),
    );

    await _deleteDuplicateAppUpdateNotifications(userId, notificationId);
  }

  Future<void> _deleteDuplicateAppUpdateNotifications(
    String userId,
    String keepId,
  ) async {
    final snapshot = await _notifications.where('userId', isEqualTo: userId).get();
    final batch = _firestore.batch();
    var hasDeletes = false;
    for (final doc in snapshot.docs) {
      if (doc.id == keepId) continue;
      if (doc.data()['type'] != NotificationTypes.appUpdate) continue;
      batch.delete(doc.reference);
      hasDeletes = true;
    }
    if (hasDeletes) {
      await batch.commit();
    }
  }

  Stream<List<AppNotification>> _watchGuestNotifications() async* {
    yield _guestNotificationsSnapshot();
    yield* _guestNotificationsController.stream;
  }

  void _syncGuestAppUpdateNotification({
    required bool shouldNotify,
    required String latestVersion,
    required String downloadUrl,
  }) {
    if (!shouldNotify) {
      _guestAppUpdateNotification = null;
      _emitGuestNotifications();
      return;
    }

    final existing = _guestAppUpdateNotification;
    final existingVersion = existing?.targetArguments['latestVersion'] as String?;
    final shouldResetUnread = existing == null || existingVersion != latestVersion;

    _guestAppUpdateNotification = AppNotification(
      id: _guestAppUpdateNotificationId,
      userId: 'guest',
      title: 'Ilovaning yangi versiyasi mavjud',
      body: 'Yangi versiyani o\'rnatish tavsiya etiladi.',
      type: NotificationTypes.appUpdate,
      isRead: false,
      createdAt: shouldResetUnread ? DateTime.now() : existing.createdAt,
      targetScreen: NotificationTargets.appUpdate,
      targetArguments: {
        'latestVersion': latestVersion,
        'downloadUrl': downloadUrl,
      },
    );
    _emitGuestNotifications();
  }

  List<AppNotification> _guestNotificationsSnapshot() {
    final notification = _guestAppUpdateNotification;
    if (notification == null) return const [];
    return [notification];
  }

  void _emitGuestNotifications() {
    if (_guestNotificationsController.isClosed) return;
    _guestNotificationsController.add(_guestNotificationsSnapshot());
  }
}
