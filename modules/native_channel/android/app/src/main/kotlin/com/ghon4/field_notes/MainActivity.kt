package com.ghon4.field_notes

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * The app this module builds, with the channel registered before the Dart side
 * runs. Without this line the Kotlin file would compile and never be reached,
 * and the app would answer NotSupported on a real device.
 */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        DeviceInfoPlugin.register(
            flutterEngine.dartExecutor.binaryMessenger,
            applicationContext,
        )
    }
}
