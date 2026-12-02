package com.example.mobile

import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.solvzie.fess/instagram_story"
        private const val INSTAGRAM_PACKAGE = "com.instagram.android"
        private const val ADD_TO_STORY_ACTION = "com.instagram.share.ADD_TO_STORY"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "shareToInstagramStory") {
                    val filePath = call.argument<String>("filePath")
                    val facebookAppId = call.argument<String>("facebookAppId") ?: ""
                    if (filePath.isNullOrBlank()) {
                        result.error("INVALID_ARGS", "Missing story image file path.", null)
                        return@setMethodCallHandler
                    }
                    shareToInstagramStory(filePath, facebookAppId, result)
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun shareToInstagramStory(
        filePath: String,
        facebookAppId: String,
        result: MethodChannel.Result,
    ) {
        if (!isInstagramInstalled()) {
            result.error("INSTAGRAM_NOT_INSTALLED", "Instagram belum terpasang.", null)
            return
        }

        val imageFile = File(filePath)
        if (!imageFile.exists()) {
            result.error("FILE_NOT_FOUND", "File gambar story tidak ditemukan.", null)
            return
        }

        val backgroundUri: Uri = FileProvider.getUriForFile(
            this,
            "${applicationContext.packageName}.fileprovider",
            imageFile,
        )

        val intent = Intent(ADD_TO_STORY_ACTION).apply {
            setPackage(INSTAGRAM_PACKAGE)
            setDataAndType(backgroundUri, "image/png")
            putExtra("background_asset_uri", backgroundUri)
            putExtra("source_application", facebookAppId)
            clipData = ClipData.newRawUri("story_background", backgroundUri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }

        grantUriPermission(
            INSTAGRAM_PACKAGE,
            backgroundUri,
            Intent.FLAG_GRANT_READ_URI_PERMISSION,
        )

        val resolved = packageManager.resolveActivity(intent, PackageManager.MATCH_DEFAULT_ONLY)
        if (resolved == null) {
            result.error("INSTAGRAM_NOT_INSTALLED", "Instagram Story tidak tersedia.", null)
            return
        }

        startActivity(intent)
        result.success(true)
    }

    private fun isInstagramInstalled(): Boolean {
        return try {
            packageManager.getPackageInfo(INSTAGRAM_PACKAGE, 0)
            true
        } catch (_: PackageManager.NameNotFoundException) {
            false
        }
    }
}
