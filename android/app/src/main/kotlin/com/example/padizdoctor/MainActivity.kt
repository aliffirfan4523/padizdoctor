package com.example.padizdoctor

import android.app.ActivityManager
import android.content.Context
import android.os.Build
import android.os.StatFs
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // What the app needs to suggest a description model (PhoneSpec).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "padizdoctor/phone")
            .setMethodCallHandler { call, result ->
                if (call.method != "spec") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val memory = ActivityManager.MemoryInfo()
                (getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager)
                    .getMemoryInfo(memory)
                result.success(
                    mapOf(
                        "sdk" to Build.VERSION.SDK_INT,
                        "arm64" to Build.SUPPORTED_64_BIT_ABIS.contains("arm64-v8a"),
                        "ramBytes" to memory.totalMem,
                        "freeBytes" to StatFs(filesDir.path).availableBytes,
                    )
                )
            }
    }
}
