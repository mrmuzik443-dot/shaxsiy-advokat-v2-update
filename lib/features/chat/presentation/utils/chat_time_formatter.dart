import 'package:intl/intl.dart';

abstract final class ChatTimeFormatter {
  static final _timeFormat = DateFormat('HH:mm');

  static String formatMessageTime(DateTime? dateTime) {
    if (dateTime == null) return '';
    return _timeFormat.format(dateTime.toLocal());
  }
}
