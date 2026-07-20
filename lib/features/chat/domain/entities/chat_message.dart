class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderRole,
    required this.text,
    required this.attachments,
    required this.readBy,
    required this.type,
    this.createdAt,
  });

  final String id;
  final String senderId;
  final String senderRole;
  final String text;
  final List<String> attachments;
  final List<String> readBy;
  final String type;
  final DateTime? createdAt;

  bool isReadBy(String userId) => readBy.contains(userId);
}
