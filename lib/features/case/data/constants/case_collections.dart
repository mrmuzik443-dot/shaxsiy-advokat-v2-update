abstract final class CaseCollections {
  /// The single source of truth for every case (client + lawyer + admin).
  /// A "case" is the same document as the original legal request.
  static const legalRequests = 'legal_requests';

  /// Append-only payment ledger. Summary fields stay on the case doc.
  static const payments = 'payments';
}

abstract final class CaseCounterPaths {
  static const collection = '_counters';
  static const caseNumberDocument = 'caseNumber';
}
