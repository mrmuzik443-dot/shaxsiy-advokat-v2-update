class CaseFile {
  const CaseFile({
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

  factory CaseFile.fromMap(Map<String, dynamic> data) {
    return CaseFile(
      id: data['id'] as String? ?? '',
      fileName: data['fileName'] as String? ?? '',
      downloadUrl: data['downloadUrl'] as String? ?? '',
      mimeType: data['mimeType'] as String? ?? '',
      fileSize: data['fileSize'] as int? ?? 0,
    );
  }
}
