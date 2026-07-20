class LegalRequestFileDraft {
  const LegalRequestFileDraft({
    required this.id,
    required this.name,
    required this.mimeType,
    required this.extension,
    this.localPath,
    this.bytes,
    this.fileSize = 0,
  });

  final String id;
  final String name;
  final String mimeType;
  final String extension;
  final String? localPath;
  final List<int>? bytes;
  final int fileSize;

  bool get isImage {
    final ext = extension.toLowerCase();
    return ext == 'png' || ext == 'jpg' || ext == 'jpeg';
  }
}

class LegalRequestFileRecord {
  const LegalRequestFileRecord({
    required this.id,
    required this.fileName,
    required this.downloadUrl,
    required this.mimeType,
    required this.storagePath,
    required this.fileSize,
  });

  final String id;
  final String fileName;
  final String downloadUrl;
  final String mimeType;
  final String storagePath;
  final int fileSize;

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'fileName': fileName,
      'downloadUrl': downloadUrl,
      'mimeType': mimeType,
      'storagePath': storagePath,
      'fileSize': fileSize,
    };
  }
}
