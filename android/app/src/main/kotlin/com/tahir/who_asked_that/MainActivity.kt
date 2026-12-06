package com.tahir.who_asked_that

import android.Manifest
import android.content.ContentValues
import android.content.pm.PackageManager
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

/**
 * Saves generated PNG posters to the gallery: Pictures/Who Asked That/
 *  - Android 10+ : MediaStore + scoped storage, no permission needed.
 *  - Android 9 and below : WRITE_EXTERNAL_STORAGE (maxSdkVersion 28), requested at runtime.
 * Returns the saved URI/path only after the bytes are fully written.
 */
class MainActivity : FlutterActivity() {
    private val channelName = "who_asked_that/gallery"
    private val requestCode = 4207
    private var pendingBytes: ByteArray? = null
    private var pendingName: String? = null
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "saveImage" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    val name = call.argument<String>("name")
                    if (bytes == null || name == null) {
                        result.error("ARGS", "Missing bytes or name", null)
                        return@setMethodCallHandler
                    }
                    if (needsLegacyPermission()) {
                        pendingBytes = bytes
                        pendingName = name
                        pendingResult = result
                        requestPermissions(arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), requestCode)
                    } else {
                        save(bytes, name, result)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun needsLegacyPermission(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.Q &&
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
            checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED

    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(code, permissions, grantResults)
        if (code != requestCode) return
        val result = pendingResult ?: return
        val bytes = pendingBytes
        val name = pendingName
        pendingResult = null; pendingBytes = null; pendingName = null
        if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED && bytes != null && name != null) {
            save(bytes, name, result)
        } else {
            result.error("PERMISSION_DENIED", "Storage permission was denied", null)
        }
    }

    private fun save(bytes: ByteArray, name: String, result: MethodChannel.Result) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val values = ContentValues().apply {
                    put(MediaStore.Images.Media.DISPLAY_NAME, name)
                    put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                    put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/Who Asked That")
                    put(MediaStore.Images.Media.IS_PENDING, 1)
                }
                val resolver = contentResolver
                val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
                    ?: throw IllegalStateException("MediaStore insert failed")
                try {
                    resolver.openOutputStream(uri)?.use { it.write(bytes); it.flush() }
                        ?: throw IllegalStateException("Could not open output stream")
                    values.clear()
                    values.put(MediaStore.Images.Media.IS_PENDING, 0)
                    resolver.update(uri, values, null, null)
                } catch (e: Exception) {
                    resolver.delete(uri, null, null)
                    throw e
                }
                result.success(uri.toString())
            } else {
                @Suppress("DEPRECATION")
                val dir = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES), "Who Asked That")
                if (!dir.exists() && !dir.mkdirs()) throw IllegalStateException("Could not create folder")
                var file = File(dir, name)
                if (file.exists()) {
                    val base = name.substringBeforeLast(".")
                    file = File(dir, "${base}_${System.currentTimeMillis()}.png")
                }
                FileOutputStream(file).use { it.write(bytes); it.flush() }
                MediaScannerConnection.scanFile(this, arrayOf(file.absolutePath), arrayOf("image/png"), null)
                result.success(file.absolutePath)
            }
        } catch (e: Exception) {
            result.error("SAVE_FAILED", e.message, null)
        }
    }
}
