package com.example.shaxsiy_advokat_v2

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// Root screens (Client/Lawyer/Admin home) must minimize the app on Android
// back instead of finishing the Activity — see lib/core/navigation/app_exit.dart.
// FlutterActivity's default back handling calls Activity.finish() via
// SystemNavigator.pop, which on many devices/nav-modes fully kills the task
// instead of backgrounding it, so we expose moveTaskToBack explicitly.
class MainActivity : FlutterActivity() {
    private val channelName = "com.shaxsiyadvokat/navigation"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "moveTaskToBack") {
                    moveTaskToBack(true)
                    result.success(true)
                } else {
                    result.notImplemented()
                }
            }
    }
}
