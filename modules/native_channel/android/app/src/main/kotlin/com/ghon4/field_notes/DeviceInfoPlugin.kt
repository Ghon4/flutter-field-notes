package com.ghon4.field_notes

import android.content.Context
import android.os.BatteryManager
import android.os.Build
import android.os.PowerManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * The Kotlin half of the channel in lib/device_info_channel.dart.
 *
 * The channel name is the contract: it is asserted on the Dart side in a test,
 * so a rename on one side and not the other fails review rather than failing on
 * a device.
 *
 * Every answer is either a value the Dart side expects or a PlatformException
 * with one of the codes the Dart side maps to a sentence: UNAVAILABLE,
 * PERMISSION_DENIED, CHANNEL_ERROR.
 */
class DeviceInfoPlugin(private val context: Context) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "flutter_field_notes/device_info"

        fun register(messenger: BinaryMessenger, context: Context) {
            val channel = MethodChannel(messenger, CHANNEL)
            channel.setMethodCallHandler(DeviceInfoPlugin(context))
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "batteryLevel" -> result.success(batteryLevel())
            "thermalState" -> result.success(thermalState())
            else -> result.notImplemented()
        }
    }

    private fun batteryLevel(): Int {
        val manager = context.getSystemService(Context.BATTERY_SERVICE) as? BatteryManager
            ?: throw IllegalStateException("no battery service")
        // getIntProperty returns Integer.MIN_VALUE when the device cannot answer.
        val level = manager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
        if (level == Int.MIN_VALUE || level < 0) {
            throw ChannelFailure("UNAVAILABLE")
        }
        return level.coerceIn(0, 100)
    }

    private fun thermalState(): String {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            // Before API 29 there is no thermal status to read.
            throw ChannelFailure("UNAVAILABLE")
        }
        val power = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
            ?: throw ChannelFailure("UNAVAILABLE")
        return when (power.currentThermalStatus) {
            PowerManager.THERMAL_STATUS_NONE -> "nominal"
            PowerManager.THERMAL_STATUS_LIGHT,
            PowerManager.THERMAL_STATUS_MODERATE -> "fair"
            PowerManager.THERMAL_STATUS_SEVERE -> "serious"
            PowerManager.THERMAL_STATUS_CRITICAL,
            PowerManager.THERMAL_STATUS_EMERGENCY,
            PowerManager.THERMAL_STATUS_SHUTDOWN -> "critical"
            else -> "unknown"
        }
    }
}

/** A failure the Dart side has a code for. */
class ChannelFailure(val code: String) : RuntimeException(code)
