import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/data/models/chat_message.dart';
import 'package:uuid/uuid.dart';

class AiAttachmentSheet {
  static Future<ChatAttachment?> show(BuildContext context) {
    return showModalBottomSheet<ChatAttachment>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => const _AiAttachmentSheetBody(),
    );
  }
}

class _AiAttachmentSheetBody extends StatelessWidget {
  const _AiAttachmentSheetBody();

  static const _uuid = Uuid();
  static final _imagePicker = ImagePicker();

  Future<void> _pickImage(BuildContext context, ImageSource source) async {
    final file = await _imagePicker.pickImage(source: source, imageQuality: 85);
    if (file == null || !context.mounted) return;

    Navigator.of(context).pop(
      ChatAttachment(
        id: _uuid.v4(),
        name: file.name,
        type: ChatAttachmentType.image,
        mimeType: 'image/jpeg',
        localPath: file.path,
      ),
    );
  }

  Future<void> _pickDocument(
    BuildContext context, {
    required List<String> extensions,
    required ChatAttachmentType attachmentType,
    required String mimeType,
  }) async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: extensions,
      allowMultiple: false,
      withData: true,
    );
    if (result == null || result.files.isEmpty || !context.mounted) return;

    final file = result.files.first;
    Navigator.of(context).pop(
      ChatAttachment(
        id: _uuid.v4(),
        name: file.name,
        type: attachmentType,
        mimeType: mimeType,
        localPath: file.path,
        bytes: file.bytes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: HomeColors.cardSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: HomeColors.mutedText.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Fayl biriktirish',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: HomeColors.titleText,
                ),
              ),
              const SizedBox(height: 16),
              _AttachmentOption(
                icon: Icons.photo_library_outlined,
                label: 'Galereya',
                onTap: () => _pickImage(context, ImageSource.gallery),
              ),
              _AttachmentOption(
                icon: Icons.photo_camera_outlined,
                label: 'Kamera',
                onTap: () => _pickImage(context, ImageSource.camera),
              ),
              _AttachmentOption(
                icon: Icons.image_outlined,
                label: 'Photo',
                onTap: () => _pickImage(context, ImageSource.gallery),
              ),
              _AttachmentOption(
                icon: Icons.picture_as_pdf_outlined,
                label: 'PDF',
                onTap: () => _pickDocument(
                  context,
                  extensions: ['pdf'],
                  attachmentType: ChatAttachmentType.pdf,
                  mimeType: 'application/pdf',
                ),
              ),
              _AttachmentOption(
                icon: Icons.description_outlined,
                label: 'Word',
                onTap: () => _pickDocument(
                  context,
                  extensions: ['doc', 'docx'],
                  attachmentType: ChatAttachmentType.word,
                  mimeType:
                      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttachmentOption extends StatelessWidget {
  const _AttachmentOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: HomeColors.burgundy.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: HomeColors.burgundy, size: 22),
      ),
      title: Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: HomeColors.titleText,
        ),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
