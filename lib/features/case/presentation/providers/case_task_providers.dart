import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/features/case/data/models/case_task.dart';
import 'package:shaxsiy_advokat_v2/features/case/data/repositories/firestore_case_task_repository.dart';

final caseTaskRepositoryProvider = Provider<FirestoreCaseTaskRepository>(
  (ref) => FirestoreCaseTaskRepository(),
);

/// Realtime list of tasks for a single case.
final caseTasksStreamProvider =
    StreamProvider.family<List<CaseTask>, String>((ref, caseId) {
  return ref.watch(caseTaskRepositoryProvider).watchTasks(caseId);
});
