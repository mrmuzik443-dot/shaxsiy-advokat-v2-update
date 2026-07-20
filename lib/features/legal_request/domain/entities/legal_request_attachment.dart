class LegalRequestAttachment {
  const LegalRequestAttachment({
    required this.id,
    required this.fileName,
    required this.downloadUrl,
    required this.mimeType,
    this.fileSize = 0,
  });

  final String id;
  final String fileName;
  final String downloadUrl;
  final String mimeType;
  final int fileSize;
}
