import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:intl/intl.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/data/models/chat_message.dart';

class AiMessageBubble extends StatelessWidget {
  const AiMessageBubble({
    super.key,
    required this.message,
  });

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final time = DateFormat('HH:mm').format(message.createdAt);

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: () => _copyMessage(context),
        child: Container(
          margin: EdgeInsets.fromLTRB(
            isUser ? 56 : 16,
            4,
            isUser ? 16 : 56,
            4,
          ),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          decoration: BoxDecoration(
            color: isUser
                ? HomeColors.burgundy
                : HomeColors.cardSurface,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(isUser ? 18 : 6),
              bottomRight: Radius.circular(isUser ? 6 : 18),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (message.attachments.isNotEmpty) ...[
                ...message.attachments.map(_buildAttachmentPreview),
                if (message.content.isNotEmpty) const SizedBox(height: 8),
              ],
              if (message.content.isNotEmpty)
                SelectionArea(
                  child: isUser
                      ? SelectableText(
                          message.content,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            height: 1.45,
                          ),
                        )
                      : MarkdownBody(
                          data: message.content,
                          selectable: true,
                          styleSheet: MarkdownStyleSheet(
                            p: const TextStyle(
                              color: HomeColors.titleText,
                              fontSize: 14,
                              height: 1.45,
                            ),
                            strong: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: HomeColors.titleText,
                            ),
                          ),
                        ),
                ),
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    time,
                    style: TextStyle(
                      fontSize: 10,
                      color: isUser
                          ? Colors.white.withValues(alpha: 0.75)
                          : HomeColors.mutedText,
                    ),
                  ),
                  if (message.hasFailed) ...[
                    const SizedBox(width: 6),
                    Icon(
                      Icons.error_outline_rounded,
                      size: 12,
                      color: isUser ? Colors.white : Colors.red,
                    ),
                  ],
                  const Spacer(),
                  InkWell(
                    onTap: () => _copyMessage(context),
                    child: Icon(
                      Icons.copy_rounded,
                      size: 14,
                      color: isUser
                          ? Colors.white.withValues(alpha: 0.75)
                          : HomeColors.mutedText,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAttachmentPreview(ChatAttachment attachment) {
    if (attachment.isImage) {
      if (!kIsWeb && attachment.localPath != null) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(
            File(attachment.localPath!),
            height: 120,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        );
      }
      if (attachment.bytes != null) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            Uint8List.fromList(attachment.bytes!),
            height: 120,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        );
      }
    }

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: HomeColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            attachment.type == ChatAttachmentType.pdf
                ? Icons.picture_as_pdf_rounded
                : Icons.description_rounded,
            color: HomeColors.burgundy,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              attachment.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: HomeColors.titleText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _copyMessage(BuildContext context) async {
    final buffer = StringBuffer(message.content);
    if (message.attachments.isNotEmpty) {
      for (final attachment in message.attachments) {
        buffer.writeln('\n📎 ${attachment.name}');
      }
    }

    await Clipboard.setData(ClipboardData(text: buffer.toString().trim()));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Nusxa olindi'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 1),
      ),
    );
  }
}
