class ForceUpdateConfig {
  const ForceUpdateConfig({
    required this.enabled,
    required this.latestVersion,
    required this.minimumSupportedVersion,
    required this.updateRequired,
    required this.updateMessage,
    required this.downloadUrl,
    required this.allowedPhones,
  });

  final bool enabled;
  final String latestVersion;
  final String minimumSupportedVersion;
  final bool updateRequired;
  final String updateMessage;

  /// APK download URL, or later the Play Store listing URL.
  final String downloadUrl;
  final List<String> allowedPhones;

  factory ForceUpdateConfig.fromFirestore(Map<String, dynamic> data) {
    final rawPhones = data['allowedPhones'];
    final phones = <String>[];
    if (rawPhones is Iterable) {
      for (final entry in rawPhones) {
        if (entry == null) continue;
        final value = entry.toString().trim();
        if (value.isNotEmpty) phones.add(value);
      }
    }

    final downloadUrl = _asString(data['downloadUrl']).isNotEmpty
        ? _asString(data['downloadUrl'])
        : _asString(data['playStoreUrl']);

    return ForceUpdateConfig(
      // Default false when missing so a partial/corrupt doc cannot bricks apps.
      // Production docs must set enabled: true explicitly.
      enabled: _asBool(data['enabled'], fallback: false),
      latestVersion: _asString(data['latestVersion']),
      minimumSupportedVersion: _asString(data['minimumSupportedVersion']),
      updateRequired: _asBool(data['updateRequired'], fallback: false),
      updateMessage: _asString(data['updateMessage']),
      downloadUrl: downloadUrl,
      allowedPhones: phones,
    );
  }

  static String _asString(dynamic value) {
    if (value == null) return '';
    if (value is String) return value.trim();
    return value.toString().trim();
  }

  static bool _asBool(dynamic value, {required bool fallback}) {
    if (value is bool) return value;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true' || normalized == '1') return true;
      if (normalized == 'false' || normalized == '0') return false;
    }
    if (value is num) return value != 0;
    return fallback;
  }
}
