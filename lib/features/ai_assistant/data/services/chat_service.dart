import 'package:shaxsiy_advokat_v2/features/ai_assistant/data/models/chat_message.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/data/repositories/chat_repository.dart';
import 'package:uuid/uuid.dart';

/// Orchestrates legal intake chat flow.
/// UI and providers depend on this service, not the repository directly.
class ChatService {
  ChatService({required this._repository, Uuid? uuid})
      : _uuid = uuid ?? const Uuid();

  final ChatRepository _repository;
  final Uuid _uuid;

  Future<ChatConversation?> findActiveConversation() {
    return _repository.getActiveConversation();
  }

  Future<ChatConversation> createConversation() {
    return _repository.createConversation();
  }

  Future<ChatConversation> getOrCreateConversation() async {
    final existing = await _repository.getActiveConversation();
    return existing ?? await _repository.createConversation();
  }

  Stream<ChatConversation?> watchConversation(String conversationId) {
    return _repository.watchConversation(conversationId);
  }

  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    return _repository.watchMessages(conversationId);
  }

  Future<ChatMessage> sendUserMessage({
    required String conversationId,
    required String content,
    List<ChatAttachment> attachments = const [],
  }) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty && attachments.isEmpty) {
      throw ArgumentError('Message content or attachment is required.');
    }

    final userMessage = ChatMessage(
      id: _uuid.v4(),
      conversationId: conversationId,
      role: ChatMessageRole.user,
      content: trimmed,
      createdAt: DateTime.now(),
      status: ChatMessageStatus.sending,
      attachments: attachments,
    );

    return _repository.saveMessage(
      userMessage.copyWith(status: ChatMessageStatus.sent),
    );
  }

  /// Reserved for a future repository that triggers AI via Cloud Function.
  Future<ChatMessage> requestAssistantReply({
    required String conversationId,
    required List<ChatMessage> history,
  }) {
    return _repository.generateAssistantReply(
      conversationId: conversationId,
      history: history,
    );
  }

  Future<ChatMessage> markMessageFailed({
    required ChatMessage message,
  }) {
    return _repository.updateMessage(
      message.copyWith(status: ChatMessageStatus.error),
    );
  }

  Future<ChatMessage> retryMessage({
    required ChatMessage message,
    required List<ChatMessage> history,
  }) async {
    await _repository.updateMessage(
      message.copyWith(status: ChatMessageStatus.sending),
    );

    try {
      final updated = message.copyWith(status: ChatMessageStatus.sent);
      await _repository.updateMessage(updated);
      return updated;
    } catch (_) {
      return _repository.updateMessage(
        message.copyWith(status: ChatMessageStatus.error),
      );
    }
  }
}
