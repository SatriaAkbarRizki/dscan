package com.example.dscan

import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "dscan/file"
        ).setMethodCallHandler { call, result ->
            if (call.method == "copyContentUri") {
                val uriString = call.arguments as? String
                if (uriString.isNullOrEmpty()) {
                    result.error("INVALID_URI", "Missing content URI", null)
                    return@setMethodCallHandler
                }
                try {
                    val uri = Uri.parse(uriString)
                    val outDir = File(cacheDir, "content_uri_cache")
                    if (!outDir.exists()) outDir.mkdirs()
                    val outFile = File(
                        outDir,
                        "scan_${System.currentTimeMillis()}_${System.nanoTime()}.jpg"
                    )
                    contentResolver.openInputStream(uri).use { input ->
                        if (input == null) {
                            result.error("OPEN_FAILED", "Unable to open URI", null)
                            return@setMethodCallHandler
                        }
                        outFile.outputStream().use { output ->
                            input.copyTo(output)
                        }
                    }
                    result.success(outFile.absolutePath)
                } catch (e: Exception) {
                    result.error("COPY_FAILED", e.message, null)
                }
            } else {
                result.notImplemented()
            }
        }
    }
}
