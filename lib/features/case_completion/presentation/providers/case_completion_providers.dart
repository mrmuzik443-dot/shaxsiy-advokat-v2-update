import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/features/case_completion/data/repositories/firestore_case_completion_repository.dart';
import 'package:shaxsiy_advokat_v2/features/case_completion/domain/repositories/case_completion_repository.dart';

final caseCompletionRepositoryProvider = Provider<CaseCompletionRepository>(
  (ref) => FirestoreCaseCompletionRepository(),
);
