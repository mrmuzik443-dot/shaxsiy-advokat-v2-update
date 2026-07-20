import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/models/cabinet_document.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/utils/cabinet_formatters.dart';
import 'package:url_launcher/url_launcher.dart';

class DocumentPreviewPage extends StatelessWidget {
  const DocumentPreviewPage({
    super.key,
    required this.document,
  });

  final CabinetDocument document;

  Future<void> _openDocument(BuildContext context) async {
    final url = document.downloadUrl;
    if (url == null || url.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hujjat havolasi topilmadi.')),
      );
      return;
    }

    final uri = Uri.tryParse(url);
    if (uri == null) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hujjat havolasi noto\'g\'ri.')),
      );
      return;
    }

    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hujjatni ochib bo\'lmadi.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeColors.background,
      appBar: AppBar(
        backgroundColor: HomeColors.background,
        elevation: 0,
        title: const Text(
          'Hujjat',
          style: TextStyle(
            color: HomeColors.titleText,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: HomeColors.titleText),
        actions: [
          IconButton(
            onPressed: () => _openDocument(context),
            icon: const Icon(Icons.open_in_new_rounded),
            tooltip: 'Ochish',
            color: HomeColors.burgundy,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (document.isImage &&
              document.downloadUrl != null &&
              document.downloadUrl!.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: InteractiveViewer(
                child: Image.network(
                  document.downloadUrl!,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return Container(
                      height: 240,
                      alignment: Alignment.center,
                      child: const CircularProgressIndicator(strokeWidth: 2),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return _FilePlaceholder(document: document);
                  },
                ),
              ),
            )
          else
            _FilePlaceholder(document: document),
          const SizedBox(height: 16),
          _DetailCard(
            child: Column(
              children: [
                _InfoRow(label: 'Fayl nomi', value: document.fileName),
                const Divider(height: 20),
                _InfoRow(
                  label: 'Yuklangan sana',
                  value: CabinetFormatters.formatDateTime(document.createdAt),
                ),
                const Divider(height: 20),
                _InfoRow(
                  label: 'Hajmi',
                  value: CabinetFormatters.formatFileSize(document.fileSize),
                ),
                if (document.mimeType != null &&
                    document.mimeType!.isNotEmpty) ...[
                  const Divider(height: 20),
                  _InfoRow(label: 'Turi', value: document.mimeType!),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _openDocument(context),
              style: FilledButton.styleFrom(
                backgroundColor: HomeColors.burgundy,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.download_rounded),
              label: const Text(
                'Yuklab olish / Ochish',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilePlaceholder extends StatelessWidget {
  const _FilePlaceholder({required this.document});

  final CabinetDocument document;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 48),
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(
            document.isPdf
                ? Icons.picture_as_pdf_rounded
                : document.isWordDocument
                    ? Icons.description_rounded
                    : Icons.insert_drive_file_rounded,
            size: 56,
            color: HomeColors.burgundy,
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              document.fileName,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: HomeColors.titleText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: HomeColors.mutedText,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: HomeColors.titleText,
            ),
          ),
        ),
      ],
    );
  }
}
