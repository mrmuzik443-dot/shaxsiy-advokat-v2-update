import 'package:flutter/material.dart';

IconData calendarEventIcon(String type) {
  switch (type.toLowerCase()) {
    case 'video':
    case 'video_consultation':
    case 'video_maslahat':
      return Icons.videocam_outlined;
    case 'court':
    case 'sud':
    case 'sud_majlisi':
      return Icons.balance_outlined;
    case 'document':
    case 'documents':
    case 'hujjat':
      return Icons.description_outlined;
    case 'task':
    case 'tasks':
    case 'topshiriq':
      return Icons.assignment_outlined;
    default:
      return Icons.event_outlined;
  }
}
