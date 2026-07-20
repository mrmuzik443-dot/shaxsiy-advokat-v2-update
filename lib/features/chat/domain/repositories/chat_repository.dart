import 'package:shaxsiy_advokat_v2/features/chat/domain/entities/chat_message.dart';
import 'package:shaxsiy_advokat_v2/features/chat/domain/entities/conversation.dart';

abstract class ChatRepository {
  Stream<List<ChatMessage>> watchMessages(String caseId);

  Stream<Conversation?> watchCaseConversation(String caseId);

  Future<void> sendMessage({
    required String caseId,
    required String clientId,
    required String lawyerId,
    required String senderId,
    required String senderRole,
    required String text,
  });

  Future<void> markMessagesAsRead({
    required String caseId,
    required String userId,
  });
}
