package com.unstalk.unstalk

import android.accessibilityservice.AccessibilityServiceInfo
import android.content.Intent
import android.provider.Settings
import android.view.accessibility.AccessibilityManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Bridge between the Flutter UI and the native detection layer.
 * Channel "com.unstalk/native" is mirrored by lib/native/native_bridge.dart.
 */
class MainActivity : FlutterActivity() {

    private val sirenPreview by lazy { SirenPlayer(this) }

    override fun onStop() {
        sirenPreview.stop()
        super.onStop()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.unstalk/native")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getTargets" -> result.success(TargetStore.getTargets(this))

                    "setTargets" -> {
                        val targets = call.argument<List<String>>("targets")
                        if (targets == null) {
                            result.error("bad_args", "targets list missing", null)
                        } else {
                            TargetStore.setTargets(this, targets)
                            result.success(null)
                        }
                    }

                    "getProtection" -> result.success(TargetStore.isProtectionOn(this))

                    "setProtection" -> {
                        val on = call.argument<Boolean>("on")
                        if (on == null) {
                            result.error("bad_args", "'on' missing", null)
                        } else {
                            TargetStore.setProtection(this, on)
                            result.success(null)
                        }
                    }

                    "getSiren" -> result.success(TargetStore.isSirenEnabled(this))

                    "setSiren" -> {
                        val on = call.argument<Boolean>("on")
                        if (on == null) {
                            result.error("bad_args", "'on' missing", null)
                        } else {
                            TargetStore.setSirenEnabled(this, on)
                            result.success(null)
                        }
                    }

                    // Lets the user check the volume without opening Instagram.
                    // Returns false when silent/vibrate muted it.
                    "previewSiren" -> result.success(sirenPreview.start())

                    "getEvents" -> result.success(
                        EventLog.all(this).map { mapOf("t" to it.timestampMs, "type" to it.type) }
                    )

                    "getProtectionSince" -> result.success(TargetStore.getProtectionSince(this))

                    "clearHistory" -> {
                        EventLog.clear(this)
                        result.success(null)
                    }

                    "isAccessibilityEnabled" -> result.success(isServiceEnabled())

                    "openAccessibilitySettings" -> {
                        startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                        result.success(null)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun isServiceEnabled(): Boolean {
        val manager = getSystemService(ACCESSIBILITY_SERVICE) as AccessibilityManager
        return manager
            .getEnabledAccessibilityServiceList(AccessibilityServiceInfo.FEEDBACK_ALL_MASK)
            .any {
                it.resolveInfo.serviceInfo.packageName == packageName &&
                        it.resolveInfo.serviceInfo.name ==
                        UnstalkAccessibilityService::class.java.name
            }
    }
}
