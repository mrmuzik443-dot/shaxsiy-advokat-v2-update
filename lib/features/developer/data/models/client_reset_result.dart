/// Summary of documents removed during a [TestUserResetService.resetClientActivity]
/// run. Keys match Firestore collection / subcollection names.
class ClientResetResult {
  const ClientResetResult({
    required this.clientId,
    required this.deletedCounts,
  });

  final String clientId;

  /// Per-target delete counts (e.g. `legal_requests`, `messages`, `tasks`).
  final Map<String, int> deletedCounts;

  int get totalDeleted =>
      deletedCounts.values.fold(0, (sum, count) => sum + count);

  @override
  String toString() =>
      'ClientResetResult(clientId: $clientId, totalDeleted: $totalDeleted, '
      'breakdown: $deletedCounts)';
}
