import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/data/models/chat_message.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/data/repositories/chat_repository.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/data/repositories/firebase_chat_repository.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/data/services/chat_service.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return FirebaseChatRepository();
});

final chatServiceProvider = Provider<ChatService>((ref) {
  return ChatService(repository: ref.watch(chatRepositoryProvider));
});

class AiChatState {
  const AiChatState({
    this.conversation,
    this.messages = const [],
    this.isInitializing = true,
    this.isTyping = false,
    this.errorMessage,
    this.pendingAttachments = const [],
  });

  final ChatConversation? conversation;
  final List<ChatMessage> messages;
  final bool isInitializing;
  final bool isTyping;
  final String? errorMessage;
  final List<ChatAttachment> pendingAttachments;

  bool get showWelcome => messages.isEmpty && !isInitializing;

  AiChatState copyWith({
    ChatConversation? conversation,
    List<ChatMessage>? messages,
    bool? isInitializing,
    bool? isTyping,
    String? errorMessage,
    List<ChatAttachment>? pendingAttachments,
    bool clearError = false,
  }) {
    return AiChatState(
      conversation: conversation ?? this.conversation,
      messages: messages ?? this.messages,
      isInitializing: isInitializing ?? this.isInitializing,
      isTyping: isTyping ?? this.isTyping,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      pendingAttachments: pendingAttachments ?? this.pendingAttachments,
    );
  }
}

class AiChatController extends Notifier<AiChatState> {
  late ChatService _chatService;
  StreamSubscription<List<ChatMessage>>? _messagesSubscription;
  StreamSubscription<ChatConversation?>? _conversationSubscription;

  @override
  AiChatState build() {
    _chatService = ref.read(chatServiceProvider);
    ref.onDispose(_disposeSubscriptions);
    Future.microtask(_initialize);
    return const AiChatState();
  }

  void _disposeSubscriptions() {
    _messagesSubscription?.cancel();
    _conversationSubscription?.cancel();
  }

  void _subscribeToConversation(ChatConversation conversation) {
    _messagesSubscription?.cancel();
    _conversationSubscription?.cancel();

    _messagesSubscription = _chatService
        .watchMessages(conversation.id)
        .listen(
          (messages) {
            state = state.copyWith(messages: messages, clearError: true);
          },
          onError: (Object error) {
            state = state.copyWith(
              errorMessage: error.toString(),
              isTyping: false,
            );
          },
        );

    _conversationSubscription = _chatService
        .watchConversation(conversation.id)
        .listen(
          (conversation) {
            if (conversation == null) return;
            state = state.copyWith(
              conversation: conversation,
              isTyping: conversation.isProcessing,
            );
          },
          onError: (Object error) {
            state = state.copyWith(errorMessage: error.toString());
          },
        );
  }

  Future<void> _initialize() async {
    try {
      // Guests may view the AI UI without Firebase chat session setup.
      if (FirebaseAuth.instance.currentUser == null) {
        state = state.copyWith(isInitializing: false, clearError: true);
        return;
      }

      final conversation = await _chatService.findActiveConversation();

      if (conversation != null) {
        _subscribeToConversation(conversation);
      }

      state = state.copyWith(
        conversation: conversation,
        isInitializing: false,
        clearError: true,
      );
    } catch (error) {
      state = state.copyWith(
        isInitializing: false,
        errorMessage: error.toString(),
      );
    }
  }

  Future<ChatConversation> _ensureConversation() async {
    final existing = state.conversation;
    if (existing != null) return existing;

    final conversation = await _chatService.createConversation();
    _subscribeToConversation(conversation);
    state = state.copyWith(conversation: conversation, clearError: true);
    return conversation;
  }

  Future<void> sendText(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty && state.pendingAttachments.isEmpty) return;

    state = state.copyWith(clearError: true);

    try {
      final conversation = await _ensureConversation();

      await _chatService.sendUserMessage(
        conversationId: conversation.id,
        content: trimmed,
        attachments: state.pendingAttachments,
      );

      state = state.copyWith(pendingAttachments: []);
    } catch (error) {
      state = state.copyWith(errorMessage: error.toString());
    }
  }

  Future<void> sendQuickAction(String message) => sendText(message);

  Future<void> retry() async {
    state = state.copyWith(clearError: true);

    try {
      if (state.conversation == null && state.messages.isEmpty) {
        await _initialize();
        return;
      }

      if (state.conversation != null && _messagesSubscription == null) {
        _subscribeToConversation(state.conversation!);
      }
    } catch (error) {
      state = state.copyWith(errorMessage: error.toString());
    }
  }

  void addPendingAttachment(ChatAttachment attachment) {
    state = state.copyWith(
      pendingAttachments: [...state.pendingAttachments, attachment],
    );
  }

  void removePendingAttachment(String attachmentId) {
    state = state.copyWith(
      pendingAttachments: state.pendingAttachments
          .where((a) => a.id != attachmentId)
          .toList(),
    );
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}

final aiChatControllerProvider =
    NotifierProvider<AiChatController, AiChatState>(AiChatController.new);
