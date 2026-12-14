package com.ghon4.field_notes_java;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;

/**
 * The app this module builds. Without the register call the Java would compile
 * and never be reached, and the app would answer NotSupported on a device.
 */
public class MainActivity extends FlutterActivity {
    @Override
    public void configureFlutterEngine(FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        StorageInfoPlugin.register(
                flutterEngine.getDartExecutor().getBinaryMessenger(),
                getApplicationContext());
    }
}
