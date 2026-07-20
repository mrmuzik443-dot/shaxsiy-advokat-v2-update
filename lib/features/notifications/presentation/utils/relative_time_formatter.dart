String formatRelativeTime(DateTime? dateTime) {
  if (dateTime == null) return '';

  final now = DateTime.now();
  final local = dateTime.toLocal();
  final difference = now.difference(local);

  if (difference.isNegative || difference.inSeconds < 60) {
    return 'Hozirgina';
  }
  if (difference.inMinutes < 60) {
    return '${difference.inMinutes} daqiqa oldin';
  }
  if (difference.inHours < 24 &&
      now.day == local.day &&
      now.month == local.month &&
      now.year == local.year) {
    return '${difference.inHours} soat oldin';
  }

  final yesterday = DateTime(now.year, now.month, now.day - 1);
  final localDay = DateTime(local.year, local.month, local.day);
  if (localDay == yesterday) {
    return 'Kecha';
  }
  if (difference.inDays < 7) {
    return '${difference.inDays} kun oldin';
  }

  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  return '$day.$month.${local.year}';
}
