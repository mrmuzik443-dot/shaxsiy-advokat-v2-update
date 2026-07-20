import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/app_update/data/models/force_update_config.dart';
import 'package:url_launcher/url_launcher.dart';

const _defaultUpdateMessage =
    'Ilovaning yangi versiyasi mavjud. Davom etish uchun ilovani yangilang.';

/// Update dialog shown before Home.
/// When [ForceUpdateConfig.updateRequired] is true: Yangilash only, cannot dismiss.
/// When false: also shows Keyinroq so testers can continue after acknowledging.
Future<void> showForceUpdateDialog(
  BuildContext context, {
  required ForceUpdateConfig config,
}) {
  final message =
      config.updateMessage.isNotEmpty ? config.updateMessage : _defaultUpdateMessage;
  final mandatory = config.updateRequired;
  debugPrint(
    'FORCE_UPDATE: showForceUpdateDialog entered '
    'mandatory=$mandatory downloadUrlEmpty=${config.downloadUrl.isEmpty}',
  );

  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return PopScope(
        canPop: !mandatory,
        child: AlertDialog(
          title: const Text('Yangi versiya mavjud'),
          content: Text(message),
          actions: [
            if (!mandatory)
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Keyinroq'),
              ),
            TextButton(
              onPressed: () => _openUpdateUrl(config.downloadUrl),
              style: TextButton.styleFrom(
                foregroundColor: HomeColors.burgundy,
              ),
              child: const Text('Yangilash'),
            ),
          ],
        ),
      );
    },
  );
}

/// Opens the Firebase-configured URL (APK download or Play Store).
Future<void> _openUpdateUrl(String downloadUrl) async {
  final raw = downloadUrl.trim();
  if (raw.isEmpty) return;

  final uri = Uri.tryParse(raw);
  if (uri == null) return;

  final ok = await launchUrl(
    uri,
    mode: LaunchMode.externalApplication,
  );

  if (!ok) {
    throw Exception("Cannot open update URL");
  }
}
