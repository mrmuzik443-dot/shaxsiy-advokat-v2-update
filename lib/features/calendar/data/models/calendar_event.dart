import 'package:cloud_firestore/cloud_firestore.dart';

class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.lawyerId,
    required this.title,
    required this.description,
    required this.type,
    required this.startTime,
    required this.endTime,
    required this.date,
    required this.status,
  });

  final String id;
  final String lawyerId;
  final String title;
  final String description;
  final String type;
  final DateTime? startTime;
  final DateTime? endTime;
  final DateTime? date;
  final String status;

  String get timeLabel {
    if (startTime == null) return '--:--';
    final time = startTime!.toLocal();
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  factory CalendarEvent.fromFirestore(String id, Map<String, dynamic> data) {
    return CalendarEvent(
      id: id,
      lawyerId: data['lawyerId'] as String? ?? '',
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      type: data['type'] as String? ?? '',
      startTime: _readDate(data['startTime']),
      endTime: _readDate(data['endTime']),
      date: _readDate(data['date']),
      status: data['status'] as String? ?? '',
    );
  }

  static DateTime? _readDate(Object? value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}
