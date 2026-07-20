import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/data/repositories/firestore_lawyer_legal_request_repository.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/repositories/lawyer_legal_request_repository.dart';

final lawyerLegalRequestRepositoryProvider =
    Provider<LawyerLegalRequestRepository>(
  (ref) => FirestoreLawyerLegalRequestRepository(),
);
