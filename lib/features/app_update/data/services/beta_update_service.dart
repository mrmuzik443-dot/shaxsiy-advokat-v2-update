import 'package:package_info_plus/package_info_plus.dart';
import 'package:shaxsiy_advokat_v2/core/utils/phone_formatter.dart';
import 'package:shaxsiy_advokat_v2/features/app_update/data/models/beta_update_config.dart';
import 'package:shaxsiy_advokat_v2/features/app_update/data/repositories/firestore_beta_update_repository.dart';
import 'package:shaxsiy_advokat_v2/features/app_update/data/services/force_update_service.dart';

/// Beta-only update gate driven by Firestore `app_config/beta_update`.
///
/// Normal users and guests are never prompted. Only authenticated phones that
/// appear in remote [BetaUpdateConfig.allowedPhones] can see the dialog.
/// No phone numbers or download URLs are hardcoded here.
class BetaUpdateService {
  BetaUpdateService({
    FirestoreBetaUpdateRepository? repository,
  }) : _repository = repository ?? FirestoreBetaUpdateRepository();

  final FirestoreBetaUpdateRepository _repository;

  Future<BetaUpdateDecision> evaluate({
    required String? authenticatedPhone,
  }) async {
    final config = await _repository.fetchConfig();
    if (config == null || !config.enabled) {
      return const BetaUpdateDecision.skip();
    }

    if (authenticatedPhone == null || authenticatedPhone.trim().isEmpty) {
      return const BetaUpdateDecision.skip();
    }

    if (!isPhoneAllowed(authenticatedPhone, config.allowedPhones)) {
      return const BetaUpdateDecision.skip();
    }

    final packageInfo = await PackageInfo.fromPlatform();
    final installed = packageInfo.version.trim();

    final behindLatest = config.latestVersion.isNotEmpty &&
        ForceUpdateService.compareVersions(installed, config.latestVersion) < 0;

    final belowMinimum = config.minimumSupportedVersion.isNotEmpty &&
        ForceUpdateService.compareVersions(
              installed,
              config.minimumSupportedVersion,
            ) <
            0;

    // Spec: prompt when updateRequired OR installed < latestVersion.
    // minimumSupportedVersion also prompts when the install is below the floor.
    final shouldPrompt =
        config.updateRequired || behindLatest || belowMinimum;

    if (!shouldPrompt) {
      return BetaUpdateDecision.skip(config: config, installedVersion: installed);
    }

    return BetaUpdateDecision.prompt(
      config: config,
      installedVersion: installed,
      // Keyinroq only when updateRequired is false.
      mandatory: config.updateRequired,
    );
  }

  /// Compares Auth / Firestore phone forms by normalizing to 9-digit local.
  static bool isPhoneAllowed(String phone, List<String> allowedPhones) {
    final needle = PhoneFormatter.normalize(phone);
    if (needle.isEmpty) return false;
    for (final entry in allowedPhones) {
      if (PhoneFormatter.normalize(entry) == needle) return true;
    }
    return false;
  }
}

class BetaUpdateDecision {
  const BetaUpdateDecision._({
    required this.shouldPrompt,
    required this.mandatory,
    this.config,
    this.installedVersion = '',
  });

  const BetaUpdateDecision.skip({
    BetaUpdateConfig? config,
    String installedVersion = '',
  }) : this._(
          shouldPrompt: false,
          mandatory: false,
          config: config,
          installedVersion: installedVersion,
        );

  const BetaUpdateDecision.prompt({
    required BetaUpdateConfig config,
    required String installedVersion,
    required bool mandatory,
  }) : this._(
          shouldPrompt: true,
          mandatory: mandatory,
          config: config,
          installedVersion: installedVersion,
        );

  final bool shouldPrompt;

  /// When true, dialog has no "Keyinroq" and cannot be dismissed.
  final bool mandatory;
  final BetaUpdateConfig? config;
  final String installedVersion;
}
