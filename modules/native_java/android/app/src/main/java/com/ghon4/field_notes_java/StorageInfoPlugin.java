package com.ghon4.field_notes_java;

import android.content.Context;
import android.os.StatFs;

import androidx.annotation.NonNull;

import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

import java.io.File;
import java.util.HashMap;
import java.util.Map;

/**
 * The Java half of the storage channel.
 *
 * Why Java and why this job: Dart has no API for the device's free space, and
 * the one that exists on Android (StatFs) is a synchronous call that has to
 * happen off the UI thread. Flutter's answer would be a plugin, a channel and
 * a Java file anyway; this module is that file, with the typing done once on
 * the Dart side.
 *
 * Every answer is either the map the Dart side expects or a PlatformException
 * with one of the codes the Dart side maps to a sentence: UNAVAILABLE.
 */
public final class StorageInfoPlugin implements MethodChannel.MethodCallHandler {

    public static final String CHANNEL = "flutter_field_notes/storage";

    private final Context context;

    public StorageInfoPlugin(Context context) {
        this.context = context;
    }

    public static void register(BinaryMessenger messenger, Context context) {
        MethodChannel channel = new MethodChannel(messenger, CHANNEL);
        channel.setMethodCallHandler(new StorageInfoPlugin(context));
    }

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        if (!"storageInfo".equals(call.method)) {
            result.notImplemented();
            return;
        }
        try {
            result.success(storageInfo());
        } catch (IllegalStateException error) {
            result.error("UNAVAILABLE", error.getMessage(), null);
        }
    }

    private Map<String, Object> storageInfo() {
        File dir = context.getFilesDir();
        if (dir == null) {
            throw new IllegalStateException("no files directory");
        }
        StatFs stat = new StatFs(dir.getAbsolutePath());
        long freeBytes = stat.getAvailableBytes();
        long totalBytes = stat.getTotalBytes();
        if (totalBytes <= 0 || freeBytes < 0) {
            throw new IllegalStateException("the filesystem answered nonsense");
        }
        Map<String, Object> map = new HashMap<>();
        map.put("freeBytes", freeBytes);
        map.put("totalBytes", totalBytes);
        return map;
    }
}
