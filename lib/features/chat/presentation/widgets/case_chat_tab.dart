import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/constants/case_status.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/models/legal_case.dart';
import 'package:shaxsiy_advokat_v2/features/chat/data/constants/chat_constants.dart';
import 'package:shaxsiy_advokat_v2/features/chat/domain/entities/chat_message.dart';
import 'package:shaxsiy_advokat_v2/features/chat/presentation/providers/chat_providers.dart';
import 'package:shaxsiy_advokat_v2/features/chat/presentation/utils/chat_time_formatter.dart';
import 'package:shaxsiy_advokat_v2/features/chat/presentation/widgets/chat_message_bubble.dart';

class CaseChatTab extends ConsumerStatefulWidget {
  const CaseChatTab({
    super.key,
    required this.legalCase,
    this.readOnly = false,
  });

  final LegalCase legalCase;
  final bool readOnly;

  @override
  ConsumerState<CaseChatTab> createState() => _CaseChatTabState();
}

class _CaseChatTabState extends ConsumerState<CaseChatTab> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  bool _isSending = false;

  String? get _currentUserId => FirebaseAuth.instance.currentUser?.uid;

  String get _otherParticipantId {
    final currentUserId = _currentUserId ?? '';
    if (currentUserId == widget.legalCase.clientId) {
      return widget.legalCase.lawyerId;
    }
    return widget.legalCase.clientId;
  }

  String? get _senderRole {
    final currentUserId = _currentUserId;
    if (currentUserId == null) return null;
    if (currentUserId == widget.legalCase.clientId) {
      return ChatSenderRoles.client;
    }
    if (currentUserId == widget.legalCase.lawyerId) {
      return ChatSenderRoles.lawyer;
    }
    return null;
  }

  bool get _canParticipate => _senderRole != null;

  /// The request has been published but no lawyer has accepted it yet
  /// ("Takliflar kutilmoqda"). Until a lawyer is assigned the chat is locked.
  bool get _isAwaitingLawyer =>
      widget.legalCase.status == CaseStatus.waitingForOffers ||
      widget.legalCase.lawyerId.trim().isEmpty;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _markAsRead());
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _markAsRead() async {
    final userId = _currentUserId;
    if (userId == null || !_canParticipate) return;

    await ref.read(chatRepositoryProvider).markMessagesAsRead(
          caseId: widget.legalCase.id,
          userId: userId,
        );
  }

  void _maybeMarkAsRead(List<ChatMessage> messages) {
    final userId = _currentUserId;
    if (userId == null) return;

    final hasUnread = messages.any(
      (message) =>
          message.senderId != userId && !message.isReadBy(userId),
    );
    if (hasUnread) {
      _markAsRead();
    }
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  Future<void> _sendMessage() async {
    if (widget.readOnly || _isAwaitingLawyer) return;
    final text = _messageController.text;
    if (text.trim().isEmpty || _isSending) return;

    final currentUserId = _currentUserId;
    final senderRole = _senderRole;
    if (currentUserId == null || senderRole == null) return;

    setState(() => _isSending = true);

    try {
      await ref.read(chatRepositoryProvider).sendMessage(
            caseId: widget.legalCase.id,
            clientId: widget.legalCase.clientId,
            lawyerId: widget.legalCase.lawyerId,
            senderId: currentUserId,
            senderRole: senderRole,
            text: text,
          );
      _messageController.clear();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Xabar yuborilmadi: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  void _showAttachmentPlaceholder() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Fayl biriktirish tez orada ishga tushadi.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showComingSoonPlaceholder() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Ushbu funksiya keyingi yangilanishda qo\'shiladi.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    if (!_canParticipate) {
      return const Center(
        child: Text(
          'Chat faqat ish ishtirokchilari uchun.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: HomeColors.mutedText,
            fontWeight: FontWeight.w500,
          ),
        ),
      );
    }

    // Stage 1: request published, no lawyer accepted yet. The chat stays
    // empty and locked — no messages are shown or created, input disabled.
    if (_isAwaitingLawyer) {
      final lockedMessage =
          widget.legalCase.status == CaseStatus.lawyerRejected
              ? 'Advokat murojaatni rad etdi.\n'
                  'Boshqa advokat tanlaganingizdan so\'ng suhbat boshlanadi.'
              : 'Advokat hali biriktirilmagan.\n'
                  'Advokat ishni qabul qilgandan so\'ng suhbat boshlanadi.';
      return Column(
        children: [
          Expanded(
            child: _ChatLockedState(
              message: lockedMessage,
            ),
          ),
          _ChatInputBar(
            controller: _messageController,
            isSending: false,
            enabled: false,
            onSend: _sendMessage,
            onAttachment: _showAttachmentPlaceholder,
            onEmoji: _showComingSoonPlaceholder,
            onVoice: _showComingSoonPlaceholder,
          ),
        ],
      );
    }

    final messagesStream = ref
        .read(chatRepositoryProvider)
        .watchMessages(widget.legalCase.id);
    final viewerIsClient = _senderRole == ChatSenderRoles.client;

    return StreamBuilder<List<ChatMessage>>(
      stream: messagesStream,
      builder: (context, snapshot) {
        final isWaiting =
            snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData;
        final messages = snapshot.data ?? const <ChatMessage>[];

        // Business rule: the lawyer must send the first message after
        // accepting the case. The client cannot start the conversation.
        final clientMustWait = viewerIsClient && messages.isEmpty;
        final inputEnabled = !widget.readOnly && !clientMustWait;

        if (!isWaiting && messages.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _scrollToBottom();
            _maybeMarkAsRead(messages);
          });
        }

        return Column(
          children: [
            Expanded(
              child: _buildMessagesArea(
                isWaiting: isWaiting,
                messages: messages,
                clientMustWait: clientMustWait,
              ),
            ),
            if (!widget.readOnly)
              _ChatInputBar(
                controller: _messageController,
                isSending: _isSending,
                enabled: inputEnabled,
                onSend: _sendMessage,
                onAttachment: _showAttachmentPlaceholder,
                onEmoji: _showComingSoonPlaceholder,
                onVoice: _showComingSoonPlaceholder,
              ),
          ],
        );
      },
    );
  }

  Widget _buildMessagesArea({
    required bool isWaiting,
    required List<ChatMessage> messages,
    required bool clientMustWait,
  }) {
    if (isWaiting) {
      return const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: HomeColors.burgundy,
        ),
      );
    }

    if (messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            clientMustWait
                ? 'Advokat ishni qabul qildi.\n'
                    'Advokat suhbatni boshlashini kuting.'
                : 'Hozircha xabarlar mavjud emas',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: HomeColors.mutedText,
              fontWeight: FontWeight.w500,
              height: 1.4,
            ),
          ),
        ),
      );
    }

    final currentUserId = _currentUserId ?? '';
    final otherParticipantId = _otherParticipantId;

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final message = messages[index];
        final isMine = message.senderId == currentUserId;
        final isRead = isMine && message.isReadBy(otherParticipantId);

        return ChatMessageBubble(
          message: message,
          isMine: isMine,
          isRead: isRead,
          timeLabel: ChatTimeFormatter.formatMessageTime(
            message.createdAt,
          ),
        );
      },
    );
  }
}

class _ChatLockedState extends StatelessWidget {
  const _ChatLockedState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: HomeColors.burgundy.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.hourglass_empty_rounded,
                size: 34,
                color: HomeColors.burgundy,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: HomeColors.mutedText,
                fontWeight: FontWeight.w500,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatInputBar extends StatelessWidget {
  const _ChatInputBar({
    required this.controller,
    required this.isSending,
    required this.onSend,
    required this.onAttachment,
    required this.onEmoji,
    required this.onVoice,
    this.enabled = true,
  });

  final TextEditingController controller;
  final bool isSending;
  final bool enabled;
  final VoidCallback onSend;
  final VoidCallback onAttachment;
  final VoidCallback onEmoji;
  final VoidCallback onVoice;

  @override
  Widget build(BuildContext context) {
    final interactive = enabled && !isSending;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        border: Border(
          top: BorderSide(
            color: HomeColors.burgundy.withValues(alpha: 0.08),
          ),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: interactive ? onAttachment : null,
            icon: Icon(
              Icons.attach_file_rounded,
              color: interactive
                  ? HomeColors.burgundy.withValues(alpha: 0.85)
                  : HomeColors.mutedText.withValues(alpha: 0.5),
            ),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              enabled: interactive,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: 'Xabar yozing...',
                hintStyle: const TextStyle(
                  color: HomeColors.mutedText,
                  fontSize: 14,
                ),
                filled: true,
                fillColor: HomeColors.background,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                suffixIcon: IconButton(
                  onPressed: interactive ? onEmoji : null,
                  icon: Icon(
                    Icons.emoji_emotions_outlined,
                    color: interactive
                        ? HomeColors.mutedText
                        : HomeColors.mutedText.withValues(alpha: 0.5),
                    size: 22,
                  ),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              final hasText = value.text.trim().isNotEmpty;
              return _SendButton(
                isSending: isSending,
                enabled: enabled,
                hasText: hasText,
                onSend: onSend,
                onVoice: onVoice,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({
    required this.isSending,
    required this.enabled,
    required this.hasText,
    required this.onSend,
    required this.onVoice,
  });

  final bool isSending;
  final bool enabled;
  final bool hasText;
  final VoidCallback onSend;
  final VoidCallback onVoice;

  @override
  Widget build(BuildContext context) {
    final interactive = enabled && !isSending;

    return Material(
      color: enabled
          ? HomeColors.burgundy
          : HomeColors.mutedText.withValues(alpha: 0.3),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: interactive ? (hasText ? onSend : onVoice) : null,
        child: SizedBox(
          width: 46,
          height: 46,
          child: Center(
            child: isSending
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(
                    hasText ? Icons.send_rounded : Icons.mic_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
          ),
        ),
      ),
    );
  }
}
