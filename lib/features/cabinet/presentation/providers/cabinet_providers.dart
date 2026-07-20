import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:shaxsiy_advokat_v2/features/cabinet/data/models/legal_case.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/repositories/cabinet_repository.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/repositories/firestore_cabinet_repository.dart';
import 'package:shaxsiy_advokat_v2/features/chat/domain/entities/conversation.dart';
import 'package:shaxsiy_advokat_v2/features/chat/presentation/providers/chat_providers.dart';

final cabinetRepositoryProvider = Provider<CabinetRepository>((ref) {
  return FirestoreCabinetRepository();
});

final userCasesStreamProvider = StreamProvider<List<LegalCase>>((ref) {
  return ref.watch(cabinetRepositoryProvider).watchUserCases();
});

final caseStreamProvider = StreamProvider.family<LegalCase?, String>((ref, caseId) {
  return ref.watch(cabinetRepositoryProvider).watchCase(caseId);
});

final caseConversationProvider =
    StreamProvider.family<Conversation?, String>((ref, caseId) {
  return ref.watch(chatRepositoryProvider).watchCaseConversation(caseId);
});
