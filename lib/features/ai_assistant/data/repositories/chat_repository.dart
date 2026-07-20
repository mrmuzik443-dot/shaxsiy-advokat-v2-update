import 'package:shaxsiy_advokat_v2/features/ai_assistant/data/models/chat_message.dart';

/// Abstraction for legal intake chat persistence and AI generation.
///
/// UI and [ChatService] depend on this interface only.
/// Swap the provider binding to change persistence/AI backend.
abstract class ChatRepository {
  /// Returns the user's latest active conversation, if any.
  Future<ChatConversation?> getActiveConversation();

  Future<ChatConversation> createConversation();

  Future<ChatConversation?> getConversation(String conversationId);

  Stream<ChatConversation?> watchConversation(String conversationId);

  Stream<List<ChatMessage>> watchMessages(String conversationId);

  /// Persists a user message and updates conversation metadata.
  Future<ChatMessage> saveMessage(ChatMessage message);

  Future<ChatMessage> updateMessage(ChatMessage message);

  Future<void> deleteMessage(String conversationId, String messageId);

  /// Reserved for a future implementation that triggers AI via Cloud Function.
  /// Assistant replies are written to Firestore by Cloud Functions in production.
  Future<ChatMessage> generateAssistantReply({
    required String conversationId,
    required List<ChatMessage> history,
  });
}
