import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/app_update/data/models/beta_update_config.dart';
import 'package:url_launcher/url_launcher.dart';

const _defaultBetaMessage =
    'Ilovaning yangi beta versiyasi mavjud. Davom etish uchun ilovani yangilang.';

/// Beta-tester update dialog driven by `app_config/beta_update`.
///
/// [mandatory] true → Yangilash only; Back / barrier cannot dismiss.
/// [mandatory] false → also shows Keyinroq (continue without updating).
Future<void> showBetaUpdateDialog(
  BuildContext context, {
  required BetaUpdateConfig config,
  required bool mandatory,
}) {
  final message =
      config.message.isNotEmpty ? config.message : _defaultBetaMessage;

  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return PopScope(
        canPop: !mandatory,
        child: AlertDialog(
          title: const Text('Yangi beta versiya mavjud'),
          content: Text(message),
          actions: [
            if (!mandatory)
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Keyinroq'),
              ),
            TextButton(
              onPressed: () => _openDownloadUrl(config.downloadUrl),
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

/// Opens Firebase [downloadUrl] (APK link or later Play Store URL).
Future<void> _openDownloadUrl(String downloadUrl) async {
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
