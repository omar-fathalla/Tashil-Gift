package com.tashil.gift

import android.content.Intent
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        // TAG-244: Android starts the app again with its old link after it was
        // closed in the background or opened from the recent apps. That link
        // was opened already; a new one arrives in onNewIntent.
        val again = savedInstanceState != null ||
            intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (again) intent.data = null
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // TAG-243: the screen stays on while a receipt is read and saved. Dart
        // counts who still needs it (lib/core/utils/screen_wake_lock_stub.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tashil/screen_awake")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "acquire" -> {
                        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        result.success(null)
                    }
                    "release" -> {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
