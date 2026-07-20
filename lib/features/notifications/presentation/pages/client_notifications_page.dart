import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/widgets/cabinet_empty_state.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/constants/notification_types.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/models/app_notification.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/repositories/firestore_notification_repository.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/presentation/utils/notification_navigator.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/presentation/utils/notification_type_icons.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/presentation/utils/relative_time_formatter.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/utils/profile_stream_utils.dart';

class ClientNotificationsPage extends StatefulWidget {
  const ClientNotificationsPage({super.key});

  @override
  State<ClientNotificationsPage> createState() =>
      _ClientNotificationsPageState();
}

class _ClientNotificationsPageState extends State<ClientNotificationsPage> {
  final _repository = FirestoreNotificationRepository();

  Future<void> _openNotification(AppNotification notification) async {
    // App update reminders stay unread until "Yangilash" opens successfully.
    if (!notification.isRead && notification.type != NotificationTypes.appUpdate) {
      await _repository.markAsRead(notification.id);
    }
    if (!mounted) return;
    await NotificationNavigator.open(context, notification);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeColors.background,
      appBar: AppBar(
        backgroundColor: HomeColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: const Text(
          'Bildirishnomalar',
          style: TextStyle(
            color: HomeColors.titleText,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: HomeColors.titleText),
      ),
      body: StreamBuilder<List<AppNotification>>(
        stream: _repository.watchUnreadNotificationsForCurrentUser(),
        builder: (context, snapshot) {
          if (isProfileStreamLoading(snapshot)) {
            return const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: HomeColors.burgundy,
              ),
            );
          }

          final notifications = snapshot.data ?? const [];

          if (notifications.isEmpty) {
            return const CabinetEmptyState(
              icon: Icons.notifications_none_outlined,
              message: 'Hozircha bildirishnomalar mavjud emas.',
            );
          }

          final groups = _groupNotifications(notifications);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              for (final group in groups) ...[
                _SectionHeader(title: group.title),
                const SizedBox(height: 10),
                for (final notification in group.items) ...[
                  _DismissibleNotification(
                    notification: notification,
                    onTap: () => _openNotification(notification),
                    onDelete: () =>
                        _repository.deleteNotification(notification.id),
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }

  List<_NotificationGroup> _groupNotifications(
    List<AppNotification> notifications,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    final todayItems = <AppNotification>[];
    final yesterdayItems = <AppNotification>[];
    final earlierItems = <AppNotification>[];

    for (final notification in notifications) {
      final created = notification.createdAt?.toLocal();
      if (created == null) {
        earlierItems.add(notification);
        continue;
      }
      final day = DateTime(created.year, created.month, created.day);
      if (day == today) {
        todayItems.add(notification);
      } else if (day == yesterday) {
        yesterdayItems.add(notification);
      } else {
        earlierItems.add(notification);
      }
    }

    return [
      if (todayItems.isNotEmpty)
        _NotificationGroup('Bugun', todayItems),
      if (yesterdayItems.isNotEmpty)
        _NotificationGroup('Kecha', yesterdayItems),
      if (earlierItems.isNotEmpty)
        _NotificationGroup('Avvalroq', earlierItems),
    ];
  }
}

class _NotificationGroup {
  const _NotificationGroup(this.title, this.items);

  final String title;
  final List<AppNotification> items;
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, top: 6),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: HomeColors.mutedText,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _DismissibleNotification extends StatelessWidget {
  const _DismissibleNotification({
    required this.notification,
    required this.onTap,
    required this.onDelete,
  });

  final AppNotification notification;
  final VoidCallback onTap;
  final Future<void> Function() onDelete;

  @override
  Widget build(BuildContext context) {
    final isAppUpdate = notification.type == NotificationTypes.appUpdate;
    return Dismissible(
      key: ValueKey(notification.id),
      direction:
          isAppUpdate ? DismissDirection.none : DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: const Color(0xFFC62828).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: Color(0xFFC62828),
        ),
      ),
      child: _NotificationCard(
        notification: notification,
        timeLabel: formatRelativeTime(notification.createdAt),
        onTap: onTap,
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.notification,
    required this.timeLabel,
    required this.onTap,
  });

  final AppNotification notification;
  final String timeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final iconColor = notificationTypeIconColor(notification.type);
    final isUnread = !notification.isRead;
    final backgroundColor = isUnread
        ? HomeColors.burgundy.withValues(alpha: 0.06)
        : HomeColors.cardSurface;

    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: isUnread
                ? Border.all(
                    color: HomeColors.burgundy.withValues(alpha: 0.14),
                  )
                : null,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    notificationTypeIcon(notification.type),
                    color: iconColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              notification.title,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: isUnread
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: isUnread
                                    ? HomeColors.titleText
                                    : HomeColors.titleText
                                        .withValues(alpha: 0.75),
                              ),
                            ),
                          ),
                          if (isUnread)
                            Container(
                              width: 9,
                              height: 9,
                              margin: const EdgeInsets.only(left: 6, top: 4),
                              decoration: const BoxDecoration(
                                color: HomeColors.burgundy,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      if (notification.body.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          notification.body,
                          style: TextStyle(
                            fontSize: 13,
                            color: isUnread
                                ? HomeColors.mutedText
                                : HomeColors.mutedText.withValues(alpha: 0.75),
                            height: 1.35,
                          ),
                        ),
                      ],
                      if (timeLabel.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          timeLabel,
                          style: const TextStyle(
                            fontSize: 11,
                            color: HomeColors.mutedText,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
