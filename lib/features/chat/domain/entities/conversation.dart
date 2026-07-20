class Conversation {
  const Conversation({
    required this.caseId,
    required this.clientId,
    required this.lawyerId,
    required this.lastMessage,
    this.lastMessageAt,
    this.lastSenderId,
    this.createdAt,
    this.updatedAt,
  });

  final String caseId;
  final String clientId;
  final String lawyerId;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final String? lastSenderId;
  final DateTime? createdAt;
  final DateTime? updatedAt;
}
