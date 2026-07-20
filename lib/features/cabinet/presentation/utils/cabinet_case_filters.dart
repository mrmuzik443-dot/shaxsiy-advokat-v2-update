import 'package:shaxsiy_advokat_v2/features/cabinet/data/constants/case_status.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/models/legal_case.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/models/cabinet_case_tab.dart';

abstract final class CabinetCaseFilters {
  static bool matchesTab(LegalCase legalCase, CabinetCaseTab tab) {
    switch (tab) {
      case CabinetCaseTab.active:
        return isActive(legalCase);
      case CabinetCaseTab.completed:
        return CaseStatus.isCompleted(legalCase.status);
      case CabinetCaseTab.cancelled:
        return CaseStatus.isCancelled(legalCase.status);
    }
  }

  static bool isActive(LegalCase legalCase) {
    return !CaseStatus.isCompleted(legalCase.status) &&
        !CaseStatus.isCancelled(legalCase.status);
  }

  static Map<CabinetCaseTab, int> countByTab(List<LegalCase> cases) {
    return {
      for (final tab in CabinetCaseTab.values)
        tab: cases.where((legalCase) => matchesTab(legalCase, tab)).length,
    };
  }

  /// Tab-only filter, used when there is no active search query. Returns
  /// every case in [cases] that belongs to [tab].
  static List<LegalCase> filterCases(
    List<LegalCase> cases, {
    required CabinetCaseTab tab,
  }) {
    final filtered = cases.where((legalCase) => matchesTab(legalCase, tab)).toList();
    filtered.sort(_comparePinnedThenRecent);
    return filtered;
  }

  /// Global search across EVERY one of the user's own cases, regardless of
  /// status/tab. Matches if [query] appears anywhere inside any searchable
  /// field of the case (title, category, lawyer, case number, last message,
  /// document names, payment notes, status label, ...).
  ///
  /// [cases] must already be scoped to the current user (the Firestore
  /// query behind `userCasesStreamProvider` only returns cases where the
  /// signed-in user is the client or the lawyer), so this never searches
  /// another user's data. No separate search index/cache is created —
  /// filtering happens in-memory over the same real-time stream already
  /// used to render the list.
  static List<LegalCase> searchCases(List<LegalCase> cases, String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return const [];

    final matches = cases
        .where((legalCase) => _searchHaystack(legalCase).contains(normalized))
        .toList();
    matches.sort(_comparePinnedThenRecent);
    return matches;
  }

  static String _searchHaystack(LegalCase legalCase) {
    final fileNames = legalCase.files.map((file) => file.fileName).join(' ');
    return [
      legalCase.title,
      legalCase.category,
      legalCase.caseNumber,
      legalCase.lawyerName,
      legalCase.clientName,
      legalCase.description,
      legalCase.lastMessage,
      CaseStatus.labelFor(legalCase.status),
      legalCase.paymentServiceName,
      legalCase.paymentComment,
      fileNames,
    ].join(' ').toLowerCase();
  }

  // Pinned (bookmarked) cases always float to the top, then everything is
  // ordered by most recent activity (updatedAt DESC).
  static int _comparePinnedThenRecent(LegalCase a, LegalCase b) {
    if (a.isPinned != b.isPinned) {
      return a.isPinned ? -1 : 1;
    }
    final aDate = a.updatedAt;
    final bDate = b.updatedAt;
    return bDate.compareTo(aDate);
  }
}
