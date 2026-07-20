import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Internal CRM task attached to a case.
///
/// Stored as a document inside the `legal_requests/{caseId}/tasks`
/// subcollection (the case doc stays the single source of truth).
class CaseTask {
  const CaseTask({
    required this.id,
    required this.title,
    this.description = '',
    this.deadline,
    this.priority = CaseTaskPriority.medium,
    this.status = CaseTaskStatus.todo,
    this.completedAt,
    this.createdBy = '',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String description;
  final DateTime? deadline;
  final String priority;
  final String status;
  final DateTime? completedAt;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isDone => status == CaseTaskStatus.done;

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'deadline': deadline != null ? Timestamp.fromDate(deadline!) : null,
      'priority': priority,
      'status': status,
      'completedAt':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'createdBy': createdBy,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory CaseTask.fromFirestore(String id, Map<String, dynamic> data) {
    return CaseTask(
      id: data['id'] as String? ?? id,
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      deadline: _readDate(data['deadline']),
      priority: data['priority'] as String? ?? CaseTaskPriority.medium,
      status: data['status'] as String? ?? CaseTaskStatus.todo,
      completedAt: _readDate(data['completedAt']),
      createdBy: data['createdBy'] as String? ?? '',
      createdAt: _readDate(data['createdAt']),
      updatedAt: _readDate(data['updatedAt']),
    );
  }

  static DateTime? _readDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}

/// Task priority levels.
abstract final class CaseTaskPriority {
  static const low = 'low';
  static const medium = 'medium';
  static const high = 'high';

  static const values = [high, medium, low];

  static String labelFor(String priority) {
    switch (priority) {
      case high:
        return 'Yuqori';
      case low:
        return 'Past';
      case medium:
      default:
        return 'O\'rta';
    }
  }

  static Color colorFor(String priority) {
    switch (priority) {
      case high:
        return const Color(0xFFC62828);
      case low:
        return const Color(0xFF2E7D32);
      case medium:
      default:
        return const Color(0xFFF9A825);
    }
  }
}

/// Task lifecycle states.
abstract final class CaseTaskStatus {
  static const todo = 'todo';
  static const inProgress = 'in_progress';
  static const done = 'done';

  static String labelFor(String status) {
    switch (status) {
      case inProgress:
        return 'Jarayonda';
      case done:
        return 'Bajarildi';
      case todo:
      default:
        return 'Rejalashtirilgan';
    }
  }
}
