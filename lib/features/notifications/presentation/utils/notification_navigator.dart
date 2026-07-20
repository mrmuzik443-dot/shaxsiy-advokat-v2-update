import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/case/presentation/pages/case_workspace_page.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/constants/notification_types.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/models/app_notification.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/repositories/firestore_notification_repository.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/presentation/utils/notification_type_icons.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/presentation/utils/relative_time_formatter.dart';
import 'package:shaxsiy_advokat_v2/features/payment/presentation/pages/payment_page.dart';
import 'package:shaxsiy_advokat_v2/features/rating/presentation/pages/case_rating_page.dart';
import 'package:url_launcher/url_launcher.dart';

/// Shared deep-link resolution used by BOTH the Client and Lawyer notification
/// centers so navigation behaves identically across apps.
///
/// Resolution order:
/// 1. `targetScreen` + `targetArguments` (unified schema).
/// 2. Legacy `type`-based routing (for documents created before the schema
///    upgrade).
abstract final class NotificationNavigator {
  static Future<void> open(
    BuildContext context,
    AppNotification notification,
  ) async {
    final caseId = _caseIdOf(notification);
    final target = notification.targetScreen.trim();

    if (target.isNotEmpty) {
      await _openTarget(context, notification, target, caseId);
      return;
    }

    await _openByType(context, notification, caseId);
  }

  static Future<void> _openTarget(
    BuildContext context,
    AppNotification notification,
    String target,
    String? caseId,
  ) async {
    switch (target) {
      case NotificationTargets.payment:
        if (caseId != null) {
          await _push(context, PaymentPage(caseId: caseId));
        }
        return;
      case NotificationTargets.rating:
        if (caseId != null) {
          await _push(context, CaseRatingPage(caseId: caseId));
        }
        return;
      case NotificationTargets.caseWorkspace:
      case NotificationTargets.chat:
      case NotificationTargets.documents:
      case NotificationTargets.cabinetCompleted:
        if (caseId != null) {
          await _push(context, CaseWorkspacePage(caseId: caseId));
        }
        return;
      case NotificationTargets.announcement:
        _showAnnouncement(context, notification);
        return;
      case NotificationTargets.appUpdate:
        _showAppUpdate(context, notification);
        return;
      default:
        return;
    }
  }

  static Future<void> _openByType(
    BuildContext context,
    AppNotification notification,
    String? caseId,
  ) async {
    switch (notification.type.trim()) {
      case NotificationTypes.paymentRequested:
      case NotificationTypes.paymentCompleted:
      case NotificationTypes.payment:
        if (caseId != null) {
          await _push(context, PaymentPage(caseId: caseId));
        }
        return;
      case NotificationTypes.caseCompleted:
        if (caseId != null) {
          await _push(context, CaseRatingPage(caseId: caseId));
        }
        return;
      case NotificationTypes.announcement:
      case NotificationTypes.admin:
      case NotificationTypes.system:
        _showAnnouncement(context, notification);
        return;
      case NotificationTypes.appUpdate:
        _showAppUpdate(context, notification);
        return;
      default:
        if (caseId != null) {
          await _push(context, CaseWorkspacePage(caseId: caseId));
        }
    }
  }

  static String? _caseIdOf(AppNotification notification) {
    final fromArgs = notification.targetArguments['caseId'];
    if (fromArgs is String && fromArgs.trim().isNotEmpty) return fromArgs;
    final caseId = notification.caseId;
    if (caseId != null && caseId.trim().isNotEmpty) return caseId;
    final chatId = notification.chatId;
    if (chatId != null && chatId.trim().isNotEmpty) return chatId;
    return null;
  }

  static Future<void> _push(BuildContext context, Widget page) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  static void _showAnnouncement(
    BuildContext context,
    AppNotification notification,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: HomeColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: notificationTypeIconColor(notification.type)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  notificationTypeIcon(notification.type),
                  color: notificationTypeIconColor(notification.type),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                notification.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: HomeColors.titleText,
                ),
              ),
              if (notification.body.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  notification.body,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: HomeColors.mutedText,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                formatRelativeTime(notification.createdAt),
                style: const TextStyle(
                  fontSize: 12,
                  color: HomeColors.mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static void _showAppUpdate(
    BuildContext context,
    AppNotification notification,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: HomeColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: notificationTypeIconColor(notification.type)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  notificationTypeIcon(notification.type),
                  color: notificationTypeIconColor(notification.type),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                notification.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: HomeColors.titleText,
                ),
              ),
              if (notification.body.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  notification.body,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: HomeColors.mutedText,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Kechinroq'),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () async {
                      await _openUpdateUrl(notification);
                      await FirestoreNotificationRepository()
                          .markAsRead(notification.id);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: HomeColors.burgundy,
                    ),
                    child: const Text('Yangilash'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Future<void> _openUpdateUrl(AppNotification notification) async {
    final raw = notification.targetArguments['downloadUrl'];
    if (raw is! String || raw.trim().isEmpty) return;

    final uri = Uri.tryParse(raw.trim());
    if (uri == null) return;

    final ok = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!ok) {
      throw Exception('Cannot open update URL');
    }
  }
}
