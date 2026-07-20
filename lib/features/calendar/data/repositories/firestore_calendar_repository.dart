import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shaxsiy_advokat_v2/features/calendar/data/models/calendar_event.dart';

class FirestoreCalendarRepository {
  FirestoreCalendarRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const _collection = 'calendar_events';

  CollectionReference<Map<String, dynamic>> get _events =>
      _firestore.collection(_collection);

  String? get _lawyerId => _auth.currentUser?.uid;

  static DateTime startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static DateTime endOfDay(DateTime date) =>
      startOfDay(date).add(const Duration(days: 1));

  Stream<List<CalendarEvent>> watchTodayEvents({DateTime? day}) {
    final lawyerId = _lawyerId;
    if (lawyerId == null) return Stream.value(const []);

    final targetDay = day ?? DateTime.now();
    final rangeStart = startOfDay(targetDay);
    final rangeEnd = endOfDay(targetDay);

    return _events.where('lawyerId', isEqualTo: lawyerId).snapshots().map(
      (snapshot) {
        final events = snapshot.docs
            .map((doc) => CalendarEvent.fromFirestore(doc.id, doc.data()))
            .where((event) => _isToday(event, rangeStart, rangeEnd))
            .toList();

        events.sort(_compareByStartTime);
        return events;
      },
    ).transform(
      StreamTransformer<List<CalendarEvent>, List<CalendarEvent>>.fromHandlers(
        handleData: (data, sink) => sink.add(data),
        handleError: (_, _, sink) => sink.add(const []),
      ),
    );
  }

  bool _isToday(CalendarEvent event, DateTime start, DateTime end) {
    final eventDay = event.date ?? event.startTime;
    if (eventDay == null) return false;
    final local = eventDay.toLocal();
    return !local.isBefore(start) && local.isBefore(end);
  }

  int _compareByStartTime(CalendarEvent a, CalendarEvent b) {
    final aTime = a.startTime ?? a.date;
    final bTime = b.startTime ?? b.date;
    if (aTime == null && bTime == null) return 0;
    if (aTime == null) return 1;
    if (bTime == null) return -1;
    return aTime.compareTo(bTime);
  }
}
