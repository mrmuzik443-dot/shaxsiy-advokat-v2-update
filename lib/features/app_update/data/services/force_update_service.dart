import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shaxsiy_advokat_v2/core/utils/phone_formatter.dart';
import 'package:shaxsiy_advokat_v2/features/app_update/data/models/force_update_config.dart';
import 'package:shaxsiy_advokat_v2/features/app_update/data/repositories/firestore_force_update_repository.dart';

/// Production update gate driven by Firestore `app_config/force_update`.
class ForceUpdateService {
  ForceUpdateService({
    FirestoreForceUpdateRepository? repository,
  }) : _repository = repository ?? FirestoreForceUpdateRepository();

  final FirestoreForceUpdateRepository _repository;

  Future<ForceUpdateDecision> evaluate({
    required String? authenticatedPhone,
  }) async {
    final config = await _repository.fetchConfig();
    if (config == null) {
      _log('decision=allow reason=config_null');
      return const ForceUpdateDecision.allow();
    }

    _log(
      'enabled=${config.enabled} '
      'latestVersion=${config.latestVersion} '
      'minimumSupportedVersion=${config.minimumSupportedVersion} '
      'updateRequired=${config.updateRequired} '
      'allowedPhonesCount=${config.allowedPhones.length} '
      'downloadUrlEmpty=${config.downloadUrl.isEmpty}',
    );

    if (!config.enabled) {
      _log('decision=allow reason=disabled');
      return ForceUpdateDecision.allow(config: config);
    }

    final phone = authenticatedPhone?.trim() ?? '';
    _log('phone=$phone');

    var phoneAllowed = true;
    if (config.allowedPhones.isNotEmpty) {
      phoneAllowed = phone.isEmpty || isPhoneAllowed(phone, config.allowedPhones);
      _log(
        'allowedPhoneResult=$phoneAllowed '
        'normalized=${phone.isEmpty ? 'guest' : PhoneFormatter.normalize(phone)}',
      );
      if (!phoneAllowed) {
        _log('decision=allow reason=phone_not_allowed');
        return ForceUpdateDecision.allow(config: config);
      }
    } else {
      _log('allowedPhoneResult=n/a (empty allow-list → all users)');
    }

    final packageInfo = await PackageInfo.fromPlatform();
    final installed = packageInfo.version.trim();
    _log('currentVersion=$installed latestVersion=${config.latestVersion}');

    final belowMinimum = config.minimumSupportedVersion.isNotEmpty &&
        compareVersions(installed, config.minimumSupportedVersion) < 0;

    final behindLatest = config.latestVersion.isNotEmpty &&
        compareVersions(installed, config.latestVersion) < 0;

    final mustUpdate =
        config.updateRequired || belowMinimum || behindLatest;

    _log(
      'updateRequiredResult=$mustUpdate '
      '(flag=${config.updateRequired} belowMin=$belowMinimum behindLatest=$behindLatest)',
    );

    if (!mustUpdate) {
      _log('decision=allow reason=up_to_date');
      return ForceUpdateDecision.allow(
        config: config,
        installedVersion: installed,
      );
    }

    _log('decision=block → show dialog');
    return ForceUpdateDecision.block(
      config: config,
      installedVersion: installed,
    );
  }

  static bool isPhoneAllowed(String phone, List<String> allowedPhones) {
    final needle = PhoneFormatter.normalize(phone);
    if (needle.isEmpty) return false;
    for (final entry in allowedPhones) {
      if (PhoneFormatter.normalize(entry) == needle) return true;
    }
    return false;
  }

  /// Returns <0 if [a] < [b], 0 if equal, >0 if [a] > [b].
  static int compareVersions(String a, String b) {
    final aParts = _parse(a);
    final bParts = _parse(b);
    final len = aParts.length > bParts.length ? aParts.length : bParts.length;
    for (var i = 0; i < len; i++) {
      final av = i < aParts.length ? aParts[i] : 0;
      final bv = i < bParts.length ? bParts[i] : 0;
      if (av != bv) return av.compareTo(bv);
    }
    return 0;
  }

  static List<int> _parse(String version) {
    final core = version.split('+').first.trim();
    return core
        .split(RegExp(r'[^0-9]+'))
        .where((part) => part.isNotEmpty)
        .map((part) => int.tryParse(part) ?? 0)
        .toList();
  }

  static void _log(String message) {
    debugPrint('FORCE_UPDATE: $message');
  }
}

class ForceUpdateDecision {
  const ForceUpdateDecision._({
    required this.mustUpdate,
    this.config,
    this.installedVersion = '',
  });

  const ForceUpdateDecision.allow({
    ForceUpdateConfig? config,
    String installedVersion = '',
  }) : this._(
          mustUpdate: false,
          config: config,
          installedVersion: installedVersion,
        );

  const ForceUpdateDecision.block({
    required ForceUpdateConfig config,
    required String installedVersion,
  }) : this._(
          mustUpdate: true,
          config: config,
          installedVersion: installedVersion,
        );

  final bool mustUpdate;
  final ForceUpdateConfig? config;
  final String installedVersion;
}
