import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/data/models/chat_message.dart';

class AiAttachmentPreviewBar extends StatelessWidget {
  const AiAttachmentPreviewBar({
    super.key,
    required this.attachments,
    required this.onRemove,
  });

  final List<ChatAttachment> attachments;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    if (attachments.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 72,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: attachments.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final attachment = attachments[index];
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: HomeColors.cardSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: HomeColors.burgundy.withValues(alpha: 0.12),
                  ),
                ),
                child: attachment.isImage
                    ? (attachment.bytes != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(11),
                            child: Image.memory(
                              Uint8List.fromList(attachment.bytes!),
                              fit: BoxFit.cover,
                              width: 64,
                              height: 64,
                            ),
                          )
                        : (!kIsWeb && attachment.localPath != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(11),
                                child: Image.file(
                                  File(attachment.localPath!),
                                  fit: BoxFit.cover,
                                  width: 64,
                                  height: 64,
                                ),
                              )
                            : const Icon(
                                Icons.image_rounded,
                                color: HomeColors.burgundy,
                              )))
                    : const Icon(
                        Icons.insert_drive_file_rounded,
                        color: HomeColors.burgundy,
                      ),
              ),
              Positioned(
                top: -6,
                right: -6,
                child: GestureDetector(
                  onTap: () => onRemove(attachment.id),
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: HomeColors.burgundy,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
