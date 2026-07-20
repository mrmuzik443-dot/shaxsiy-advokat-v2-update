import 'package:shaxsiy_advokat_v2/features/cabinet/data/models/cabinet_document.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/models/legal_case.dart';

abstract class CabinetRepository {
  Stream<List<LegalCase>> watchUserCases();

  Stream<LegalCase?> watchCase(String caseId);

  Stream<List<CabinetDocument>> watchUserDocuments();

  Future<void> setCasePinned({
    required String caseId,
    required bool isPinned,
  });
}
