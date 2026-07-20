import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/chat/domain/entities/chat_message.dart';
import 'package:shaxsiy_advokat_v2/features/chat/presentation/utils/chat_time_formatter.dart';

class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.isMine,
    required this.isRead,
    required this.timeLabel,
  });

  final ChatMessage message;
  final bool isMine;
  final bool isRead;
  final String timeLabel;

  @override
  Widget build(BuildContext context) {
    final bubbleColor = isMine
        ? HomeColors.burgundy
        : HomeColors.cardSurface;
    final textColor = isMine ? Colors.white : HomeColors.titleText;
    final metaColor = isMine
        ? Colors.white.withValues(alpha: 0.75)
        : HomeColors.mutedText;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.72,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isMine ? 16 : 4),
              bottomRight: Radius.circular(isMine ? 4 : 16),
            ),
            boxShadow: isMine
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message.text,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.35,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    timeLabel.isNotEmpty
                        ? timeLabel
                        : ChatTimeFormatter.formatMessageTime(
                            message.createdAt,
                          ),
                    style: TextStyle(
                      fontSize: 10,
                      color: metaColor,
                    ),
                  ),
                  if (isMine) ...[
                    const SizedBox(width: 4),
                    Icon(
                      isRead ? Icons.done_all_rounded : Icons.done_rounded,
                      size: 14,
                      color: isRead
                          ? Colors.white.withValues(alpha: 0.95)
                          : metaColor,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
