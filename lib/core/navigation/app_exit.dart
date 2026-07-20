import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Sends the app to the background (like the device Home button) instead of
/// finishing/killing the Activity. Used by root screens (Client/Lawyer/Admin
/// home) so Android back never exits the app unexpectedly — see
/// android/app/.../MainActivity.kt for the native `moveTaskToBack` handler.
abstract final class AppExit {
  static const MethodChannel _channel = MethodChannel(
    'com.shaxsiyadvokat/navigation',
  );

  static Future<void> minimizeApp() async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod<void>('moveTaskToBack');
    } catch (_) {
      // Native channel unavailable (e.g. iOS, or platform not wired up yet)
      // — fall back to the standard "leave app" signal rather than crashing.
      await SystemNavigator.pop();
    }
  }
}
