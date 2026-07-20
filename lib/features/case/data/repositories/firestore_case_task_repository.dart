import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shaxsiy_advokat_v2/features/case/data/constants/case_collections.dart';
import 'package:shaxsiy_advokat_v2/features/case/data/models/case_task.dart';
import 'package:uuid/uuid.dart';

/// CRUD + realtime stream for the per-case CRM tasks stored under
/// `legal_requests/{caseId}/tasks`.
class FirestoreCaseTaskRepository {
  FirestoreCaseTaskRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    Uuid? uuid,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _uuid = uuid ?? const Uuid();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final Uuid _uuid;

  static const _tasksSubcollection = 'tasks';

  CollectionReference<Map<String, dynamic>> _tasksRef(String caseId) {
    return _firestore
        .collection(CaseCollections.legalRequests)
        .doc(caseId)
        .collection(_tasksSubcollection);
  }

  Stream<List<CaseTask>> watchTasks(String caseId) {
    if (caseId.isEmpty) return Stream.value(const []);
    return _tasksRef(caseId).snapshots().map((snapshot) {
      final tasks = snapshot.docs
          .map((doc) => CaseTask.fromFirestore(doc.id, doc.data()))
          .toList();
      // Newest first; incomplete before completed.
      tasks.sort((a, b) {
        if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
        final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });
      return tasks;
    });
  }

  Future<void> createTask({
    required String caseId,
    required String title,
    String description = '',
    DateTime? deadline,
    String priority = CaseTaskPriority.medium,
  }) async {
    final id = _uuid.v4();
    final task = CaseTask(
      id: id,
      title: title.trim(),
      description: description.trim(),
      deadline: deadline,
      priority: priority,
      status: CaseTaskStatus.todo,
      createdBy: _auth.currentUser?.uid ?? '',
    );
    await _tasksRef(caseId).doc(id).set(task.toFirestore());
  }

  Future<void> updateTask({
    required String caseId,
    required String taskId,
    required String title,
    String description = '',
    DateTime? deadline,
    String priority = CaseTaskPriority.medium,
  }) async {
    await _tasksRef(caseId).doc(taskId).update({
      'title': title.trim(),
      'description': description.trim(),
      'deadline': deadline != null ? Timestamp.fromDate(deadline) : null,
      'priority': priority,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setStatus({
    required String caseId,
    required String taskId,
    required String status,
  }) async {
    await _tasksRef(caseId).doc(taskId).update({
      'status': status,
      'completedAt': status == CaseTaskStatus.done
          ? FieldValue.serverTimestamp()
          : null,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteTask({
    required String caseId,
    required String taskId,
  }) async {
    await _tasksRef(caseId).doc(taskId).delete();
  }
}
