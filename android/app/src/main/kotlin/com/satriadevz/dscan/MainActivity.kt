package com.satriadevz.dscan

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.webkit.MimeTypeMap
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private var shareChannel: MethodChannel? = null
    private val pendingSharedImages = ArrayList<String>()
    private var canDeliverToFlutter = false
    private var sharedFileCounter = 0
    private val mainHandler = Handler(Looper.getMainLooper())
    private val imageExecutor = Executors.newFixedThreadPool(2)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "dscan/file"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "copyContentUri" -> {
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
                }
                "processImage" -> {
                    val args = call.arguments as? Map<*, *>
                    val sourcePath = args?.get("sourcePath") as? String
                    val outputPath = args?.get("outputPath") as? String
                    val maxDimension = (args?.get("maxDimension") as? Number)?.toInt() ?: 2600
                    val jpegQuality = (args?.get("jpegQuality") as? Number)?.toInt() ?: 90
                    val quarterTurns = (args?.get("quarterTurns") as? Number)?.toInt() ?: 0
                    val corners = (args?.get("corners") as? List<*>)
                        ?.mapNotNull { (it as? Number)?.toDouble() }
                        ?.toDoubleArray()
                    if (sourcePath.isNullOrEmpty() || outputPath.isNullOrEmpty()) {
                        result.error("INVALID_ARGS", "Missing image paths", null)
                        return@setMethodCallHandler
                    }
                    imageExecutor.execute {
                        val processed = try {
                            ImageProcessor.process(
                                sourcePath = sourcePath,
                                outputPath = outputPath,
                                maxDimension = maxDimension,
                                jpegQuality = jpegQuality,
                                corners = corners,
                                quarterTurns = quarterTurns
                            )
                        } catch (t: Throwable) {
                            false
                        }
                        mainHandler.post {
                            if (processed) {
                                result.success(outputPath)
                            } else {
                                result.error(
                                    "PROCESS_FAILED",
                                    "Could not process image",
                                    null
                                )
                            }
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }

        val channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "dscan/share_intent"
        )
        shareChannel = channel
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialSharedImages" -> {
                    val paths = ArrayList(pendingSharedImages)
                    pendingSharedImages.clear()
                    canDeliverToFlutter = true
                    result.success(paths)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleShareIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleShareIntent(intent)
    }

    override fun onDestroy() {
        imageExecutor.shutdownNow()
        super.onDestroy()
    }

    private fun handleShareIntent(intent: Intent?) {
        if (intent == null) return
        val uris = extractSharedImageUris(intent)
        if (uris.isEmpty()) return

        val copied = ArrayList<String>()
        for (uri in uris) {
            val path = copyUriToCache(uri)
            if (path != null) copied.add(path)
        }

        // Consume the intent so it is not processed again on configuration changes.
        intent.action = Intent.ACTION_MAIN
        intent.removeExtra(Intent.EXTRA_STREAM)
        intent.data = null

        if (copied.isEmpty()) return

        val channel = shareChannel
        if (canDeliverToFlutter && channel != null) {
            channel.invokeMethod("onSharedImages", copied)
        } else {
            pendingSharedImages.addAll(copied)
        }
    }

    private fun extractSharedImageUris(intent: Intent): List<Uri> {
        val uris = LinkedHashSet<Uri>()

        fun addStreamExtra() {
            val extra = intent.extras?.get(Intent.EXTRA_STREAM) ?: return
            when (extra) {
                is Uri -> uris.add(extra)
                is ArrayList<*> -> {
                    for (item in extra) {
                        if (item is Uri) uris.add(item)
                    }
                }
                is Array<*> -> {
                    for (item in extra) {
                        if (item is Uri) uris.add(item)
                    }
                }
            }
        }

        fun addClipData() {
            val clipData = intent.clipData ?: return
            for (i in 0 until clipData.itemCount) {
                clipData.getItemAt(i).uri?.let { uris.add(it) }
            }
        }

        when (intent.action) {
            Intent.ACTION_SEND, Intent.ACTION_SEND_MULTIPLE -> {
                val type = intent.type
                if (type != null && type != "*/*" && !type.startsWith("image/")) {
                    return emptyList()
                }
                addStreamExtra()
                addClipData()
            }
            Intent.ACTION_VIEW -> {
                val data = intent.data
                val type = intent.type ?: data?.let { contentResolver.getType(it) }
                if (type != null && type != "*/*" && !type.startsWith("image/")) {
                    return emptyList()
                }
                data?.let { uris.add(it) }
            }
            else -> return emptyList()
        }

        return uris.toList()
    }

    private fun copyUriToCache(uri: Uri): String? {
        try {
            if (uri.scheme == "file") {
                val path = uri.path ?: return null
                return if (File(path).exists()) path else null
            }
            val mimeType = contentResolver.getType(uri)
            if (mimeType != null && !mimeType.startsWith("image/")) return null

            val outDir = File(cacheDir, "shared_images")
            if (!outDir.exists()) outDir.mkdirs()
            cleanupOldSharedFiles(outDir)

            val extension = extensionForMimeType(mimeType)
            val outFile = File(
                outDir,
                "shared_${System.currentTimeMillis()}_${sharedFileCounter++}.$extension"
            )
            contentResolver.openInputStream(uri).use { input ->
                if (input == null) return null
                outFile.outputStream().use { output ->
                    input.copyTo(output)
                }
            }
            return outFile.absolutePath
        } catch (e: Exception) {
            return null
        }
    }

    private fun cleanupOldSharedFiles(dir: File) {
        val cutoff = System.currentTimeMillis() - 24 * 60 * 60 * 1000L
        dir.listFiles()?.forEach { file ->
            if (file.lastModified() < cutoff) {
                file.delete()
            }
        }
    }

    private fun extensionForMimeType(mimeType: String?): String {
        if (mimeType != null) {
            val ext = MimeTypeMap.getSingleton().getExtensionFromMimeType(mimeType)
            if (!ext.isNullOrEmpty()) return ext
            return when (mimeType) {
                "image/jpeg" -> "jpg"
                "image/png" -> "png"
                "image/webp" -> "webp"
                "image/heic", "image/heif" -> "heic"
                "image/gif" -> "gif"
                else -> "jpg"
            }
        }
        return "jpg"
    }
}
