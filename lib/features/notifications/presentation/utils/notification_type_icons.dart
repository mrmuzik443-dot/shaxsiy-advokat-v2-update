import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';

IconData notificationTypeIcon(String type) {
  switch (type.trim()) {
    case 'requestAccepted':
    case 'lawyer_accepted':
      return Icons.check_circle_outline_rounded;
    case 'requestRejected':
      return Icons.cancel_outlined;
    case 'newMessage':
    case 'lawyer_message':
      return Icons.chat_bubble_outline_rounded;
    case 'paymentRequested':
    case 'paymentCompleted':
    case 'payment':
      return Icons.payments_outlined;
    case 'caseCompleted':
      return Icons.task_alt_outlined;
    case 'directLegalRequest':
    case 'new_offer':
      return Icons.mail_outline_rounded;
    case 'announcement':
      return Icons.campaign_outlined;
    case 'admin':
      return Icons.admin_panel_settings_outlined;
    case 'lawyer':
      return Icons.gavel_outlined;
    case 'application':
    case 'app_update':
      return Icons.description_outlined;
    case 'chat':
      return Icons.chat_bubble_outline_rounded;
    case 'document':
      return Icons.insert_drive_file_outlined;
    case 'calendar':
      return Icons.event_outlined;
    case 'system':
    default:
      return Icons.notifications_none_outlined;
  }
}

Color notificationTypeIconColor(String type) {
  switch (type.trim()) {
    case 'requestAccepted':
    case 'lawyer_accepted':
      return const Color(0xFF2E7D32);
    case 'requestRejected':
      return const Color(0xFFC62828);
    case 'newMessage':
    case 'lawyer_message':
      return const Color(0xFF2E7D32);
    case 'paymentRequested':
      return const Color(0xFFF57C00);
    case 'paymentCompleted':
      return const Color(0xFF2E7D32);
    case 'caseCompleted':
      return const Color(0xFF2E7D32);
    case 'directLegalRequest':
    case 'new_offer':
      return HomeColors.burgundy;
    case 'announcement':
      return const Color(0xFF1565C0);
    case 'admin':
      return const Color(0xFF6A1B9A);
    case 'lawyer':
      return HomeColors.burgundy;
    case 'application':
    case 'app_update':
      return const Color(0xFF1565C0);
    case 'chat':
      return const Color(0xFF2E7D32);
    case 'payment':
      return const Color(0xFFF57C00);
    case 'document':
      return const Color(0xFF6A1B9A);
    case 'calendar':
      return const Color(0xFF00838F);
    case 'system':
    default:
      return HomeColors.mutedText;
  }
}
