import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/data/models/chat_message.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/presentation/providers/ai_chat_provider.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/presentation/widgets/ai_attachment_preview_bar.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/presentation/widgets/ai_chat_header.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/presentation/widgets/ai_chat_input_bar.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/presentation/widgets/ai_error_banner.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/presentation/widgets/ai_message_bubble.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/presentation/widgets/ai_typing_indicator.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/presentation/widgets/ai_welcome_section.dart';
import 'package:shaxsiy_advokat_v2/features/guest/guest_auth_gate.dart';
import 'package:shaxsiy_advokat_v2/features/guest/guest_auth_helper.dart';

class AiAssistantPage extends ConsumerStatefulWidget {
  const AiAssistantPage({
    super.key,
    this.onBack,
  });

  final VoidCallback? onBack;

  @override
  ConsumerState<AiAssistantPage> createState() => _AiAssistantPageState();
}

class _AiAssistantPageState extends ConsumerState<AiAssistantPage> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    });
  }

  /// Guests may view the AI screen; starting a chat requires auth.
  Future<bool> _ensureCanChat() async {
    return GuestAuthHelper.requireAuth(
      context,
      GuestPendingAction.openAiChat,
    );
  }

  Future<void> _sendMessage(String text) async {
    if (!await _ensureCanChat()) return;
    if (!mounted) return;

    final trimmed = text.trim();
    final state = ref.read(aiChatControllerProvider);
    if (trimmed.isEmpty && state.pendingAttachments.isEmpty) return;

    await ref.read(aiChatControllerProvider.notifier).sendText(trimmed);
    _scrollToBottom();
  }

  Future<void> _sendQuickAction(String message) async {
    if (!await _ensureCanChat()) return;
    if (!mounted) return;

    await ref.read(aiChatControllerProvider.notifier).sendQuickAction(message);
    _scrollToBottom();
  }

  Future<void> _onAttachmentPicked(ChatAttachment attachment) async {
    if (!await _ensureCanChat()) return;
    if (!mounted) return;
    ref.read(aiChatControllerProvider.notifier).addPendingAttachment(attachment);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AiChatState>(aiChatControllerProvider, (previous, next) {
      if (previous?.messages.length != next.messages.length ||
          previous?.isTyping != next.isTyping) {
        _scrollToBottom();
      }
    });

    final chatState = ref.watch(aiChatControllerProvider);
    final controller = ref.read(aiChatControllerProvider.notifier);
    final isBusy = chatState.isTyping || chatState.isInitializing;

    return ColoredBox(
      color: HomeColors.background,
      child: Column(
        children: [
          AiChatHeader(onBack: widget.onBack),
          if (chatState.errorMessage != null)
            AiErrorBanner(
              onRetry: controller.retry,
              onDismiss: controller.clearError,
            ),
          Expanded(
            child: chatState.isInitializing
                ? const Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: HomeColors.burgundy,
                    ),
                  )
                : ListView(
                    controller: _scrollController,
                    padding: const EdgeInsets.only(top: 12, bottom: 12),
                    children: [
                      if (chatState.showWelcome)
                        AiWelcomeSection(
                          onQuickAction: _sendQuickAction,
                        ),
                      ...chatState.messages.map(
                        (message) => AiMessageBubble(message: message),
                      ),
                      if (chatState.isTyping) const AiTypingIndicator(),
                    ],
                  ),
          ),
          AiAttachmentPreviewBar(
            attachments: chatState.pendingAttachments,
            onRemove: controller.removePendingAttachment,
          ),
          AiChatInputBar(
            enabled: !isBusy,
            hasPendingAttachments: chatState.pendingAttachments.isNotEmpty,
            onSend: _sendMessage,
            onAttachmentPicked: _onAttachmentPicked,
          ),
        ],
      ),
    );
  }
}
