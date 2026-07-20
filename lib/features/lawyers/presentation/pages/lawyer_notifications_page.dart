import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/widgets/cabinet_empty_state.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/constants/notification_types.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/models/app_notification.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/repositories/firestore_notification_repository.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/presentation/utils/notification_navigator.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/utils/profile_stream_utils.dart';

class LawyerNotificationsPage extends StatefulWidget {
  const LawyerNotificationsPage({super.key});

  @override
  State<LawyerNotificationsPage> createState() =>
      _LawyerNotificationsPageState();
}

class _LawyerNotificationsPageState extends State<LawyerNotificationsPage> {
  final _repository = FirestoreNotificationRepository();

  Future<void> _openNotification(AppNotification notification) async {
    // App update reminders stay unread until "Yangilash" opens successfully.
    if (!notification.isRead && notification.type != NotificationTypes.appUpdate) {
      await _repository.markAsRead(notification.id);
    }

    if (!mounted) return;

    await NotificationNavigator.open(context, notification);
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day.$month $hour:$minute';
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

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: notifications.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final notification = notifications[index];
              return _NotificationCard(
                notification: notification,
                dateLabel: _formatDate(notification.createdAt),
                onTap: () => _openNotification(notification),
              );
            },
          );
        },
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.notification,
    required this.dateLabel,
    required this.onTap,
  });

  final AppNotification notification;
  final String dateLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomeColors.cardSurface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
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
                if (!notification.isRead)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(top: 6, right: 10),
                    decoration: const BoxDecoration(
                      color: HomeColors.burgundy,
                      shape: BoxShape.circle,
                    ),
                  )
                else
                  const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification.title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: notification.isRead
                              ? FontWeight.w600
                              : FontWeight.w700,
                          color: HomeColors.titleText,
                        ),
                      ),
                      if (notification.body.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          notification.body,
                          style: const TextStyle(
                            fontSize: 13,
                            color: HomeColors.mutedText,
                            height: 1.35,
                          ),
                        ),
                      ],
                      if (dateLabel.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          dateLabel,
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
