/// Thrown when [TestUserResetService] safety checks fail (missing uid, target
/// is a lawyer, user doc missing, etc.).
class DeveloperResetException implements Exception {
  const DeveloperResetException(this.message);

  final String message;

  @override
  String toString() => 'DeveloperResetException: $message';
}
