import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/data/models/chat_message.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/presentation/constants/ai_chat_constants.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/presentation/widgets/ai_attachment_sheet.dart';

class AiChatInputBar extends StatefulWidget {
  const AiChatInputBar({
    super.key,
    required this.onSend,
    required this.onAttachmentPicked,
    this.enabled = true,
    this.hasPendingAttachments = false,
  });

  final ValueChanged<String> onSend;
  final ValueChanged<ChatAttachment> onAttachmentPicked;
  final bool enabled;
  final bool hasPendingAttachments;

  @override
  State<AiChatInputBar> createState() => _AiChatInputBarState();
}

class _AiChatInputBarState extends State<AiChatInputBar> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _canSend =>
      (_controller.text.trim().isNotEmpty || widget.hasPendingAttachments) &&
      widget.enabled;

  void _submit() {
    if (!_canSend) return;
    widget.onSend(_controller.text);
    _controller.clear();
    setState(() {});
  }

  Future<void> _openAttachmentSheet() async {
    final attachment = await AiAttachmentSheet.show(context);
    if (attachment != null) {
      widget.onAttachmentPicked(attachment);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        12,
        10,
        12,
        10 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Material(
            color: HomeColors.burgundy.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: widget.enabled ? _openAttachmentSheet : null,
              borderRadius: BorderRadius.circular(14),
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(Icons.add_rounded, color: HomeColors.burgundy),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _controller,
              enabled: widget.enabled,
              minLines: 1,
              maxLines: 4,
              onChanged: (_) => setState(() {}),
              onSubmitted: widget.enabled ? (_) => _submit() : null,
              style: const TextStyle(
                color: HomeColors.titleText,
                fontSize: 14,
              ),
              decoration: InputDecoration(
                hintText: AiChatConstants.inputPlaceholder,
                hintStyle: const TextStyle(
                  color: HomeColors.mutedText,
                  fontSize: 14,
                ),
                filled: true,
                fillColor: HomeColors.background,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide(
                    color: HomeColors.burgundy.withValues(alpha: 0.1),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: const BorderSide(color: HomeColors.burgundy),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: _canSend ? HomeColors.burgundy : HomeColors.mutedText.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: _canSend ? _submit : null,
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  Icons.send_rounded,
                  color: _canSend ? Colors.white : HomeColors.mutedText,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
