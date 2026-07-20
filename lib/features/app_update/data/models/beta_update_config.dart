class BetaUpdateConfig {
  const BetaUpdateConfig({
    required this.enabled,
    required this.latestVersion,
    required this.minimumSupportedVersion,
    required this.updateRequired,
    required this.message,
    required this.downloadUrl,
    required this.allowedPhones,
  });

  final bool enabled;
  final String latestVersion;
  final String minimumSupportedVersion;
  final bool updateRequired;
  final String message;
  final String downloadUrl;
  final List<String> allowedPhones;

  factory BetaUpdateConfig.fromFirestore(Map<String, dynamic> data) {
    final rawPhones = data['allowedPhones'];
    final phones = <String>[];
    if (rawPhones is Iterable) {
      for (final entry in rawPhones) {
        if (entry == null) continue;
        final value = entry.toString().trim();
        if (value.isNotEmpty) phones.add(value);
      }
    }

    return BetaUpdateConfig(
      enabled: data['enabled'] as bool? ?? false,
      latestVersion: (data['latestVersion'] as String?)?.trim() ?? '',
      minimumSupportedVersion:
          (data['minimumSupportedVersion'] as String?)?.trim() ?? '',
      updateRequired: data['updateRequired'] as bool? ?? false,
      message: (data['message'] as String?)?.trim() ?? '',
      downloadUrl: (data['downloadUrl'] as String?)?.trim() ?? '',
      allowedPhones: phones,
    );
  }
}
