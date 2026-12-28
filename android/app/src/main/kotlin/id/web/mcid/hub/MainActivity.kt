package id.web.mcid.hub

import android.Manifest
import android.app.DownloadManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "id.web.mcid.hub/updater"
    private val notifChannelId = "mcidhub_updates"
    private val notifId = 7001

    private fun ensureNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val mgr = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (mgr.getNotificationChannel(notifChannelId) == null) {
                val ch = NotificationChannel(
                    notifChannelId,
                    "Pembaruan Aplikasi",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Progres unduhan pembaruan Mcid Hub"
                    setShowBadge(false)
                }
                mgr.createNotificationChannel(ch)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canRequestPackageInstalls" -> {
                        val allowed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            packageManager.canRequestPackageInstalls()
                        } else {
                            true
                        }
                        result.success(allowed)
                    }
                    "openUnknownSourcesSettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            val intent = Intent(
                                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                Uri.parse("package:$packageName")
                            ).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                        }
                        result.success(true)
                    }
                    "showUpdateNotification" -> {
                        try {
                            ensureNotificationChannel()
                            if (Build.VERSION.SDK_INT >= 33 &&
                                checkSelfPermission("android.permission.POST_NOTIFICATIONS") != 0
                            ) {
                                requestPermissions(arrayOf("android.permission.POST_NOTIFICATIONS"), 1)
                            }
                            val title = call.argument<String>("title") ?: "Mengunduh pembaruan"
                            val body = call.argument<String>("body") ?: ""
                            val progress = call.argument<Int>("progress") ?: 0
                            val ongoing = call.argument<Boolean>("ongoing") ?: true

                            val openIntent = Intent(this, MainActivity::class.java).apply {
                                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
                            }
                            val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                            } else {
                                PendingIntent.FLAG_UPDATE_CURRENT
                            }
                            val pending = PendingIntent.getActivity(this, 0, openIntent, pendingFlags)

                            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                Notification.Builder(this, notifChannelId)
                            } else {
                                @Suppress("DEPRECATION")
                                Notification.Builder(this)
                            }
                            builder
                                .setSmallIcon(applicationInfo.icon)
                                .setContentTitle(title)
                                .setContentText(body)
                                .setContentIntent(pending)
                                .setOnlyAlertOnce(true)
                                .setOngoing(ongoing)
                                .setAutoCancel(!ongoing)
                                .setProgress(100, progress.coerceIn(0, 100), progress <= 0 && ongoing)

                            val mgr = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                            mgr.notify(notifId, builder.build())
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    "cancelUpdateNotification" -> {
                        try {
                            val mgr = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                            mgr.cancel(notifId)
                        } catch (_: Exception) {}
                        result.success(true)
                    }
                    "requestNotificationPermission" -> {
                        if (Build.VERSION.SDK_INT >= 33) {
                            val granted = checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                                PackageManager.PERMISSION_GRANTED
                            if (!granted) {
                                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 7002)
                            }
                            result.success(granted)
                        } else {
                            result.success(true)
                        }
                    }
                    "enqueueDirectDownload" -> {
                        val url = call.argument<String>("url") ?: ""
                        val title = call.argument<String>("title") ?: "Mcid Hub File"
                        val fileName = call.argument<String>("fileName") ?: ""
                        if (!url.startsWith("https://")) {
                            result.error("INVALID_URL", "URL harus menggunakan HTTPS.", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val parsed = Uri.parse(url)
                            val fallbackName = parsed.lastPathSegment?.takeIf { it.isNotBlank() } ?: "mcidhub-download"
                            val safeName = (fileName.ifBlank { fallbackName })
                                .replace(Regex("[^a-zA-Z0-9._-]"), "-")
                                .take(96)
                            val req = DownloadManager.Request(parsed).apply {
                                setTitle(title)
                                setDescription("Mengunduh dari Mcid Hub")
                                setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                                setAllowedOverMetered(true)
                                setAllowedOverRoaming(true)
                                setDestinationInExternalPublicDir(Environment.DIRECTORY_DOWNLOADS, safeName)
                            }
                            val dm = getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
                            val id = dm.enqueue(req)
                            result.success(id.toString())
                        } catch (e: Exception) {
                            result.error("DOWNLOAD_ERROR", e.message ?: "Gagal memulai unduhan.", null)
                        }
                    }
                    "getUpdatesCacheDir" -> {
                        val dir = File(cacheDir, "updates")
                        if (!dir.exists()) dir.mkdirs()
                        result.success(dir.absolutePath)
                    }
                    "installApk" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrBlank()) {
                            result.error("INVALID_PATH", "Path APK kosong.", null)
                            return@setMethodCallHandler
                        }
                        val allowedDir = File(cacheDir, "updates")
                        if (!allowedDir.exists()) allowedDir.mkdirs()
                        val file = File(path)
                        if (!file.exists()) {
                            result.error("FILE_NOT_FOUND", "File APK tidak ditemukan.", null)
                            return@setMethodCallHandler
                        }
                        val canonicalDir = allowedDir.canonicalPath + File.separator
                        val canonicalFile = file.canonicalPath
                        if (!canonicalFile.startsWith(canonicalDir) || !canonicalFile.lowercase().endsWith(".apk")) {
                            result.error("INVALID_PATH", "Lokasi file APK tidak diizinkan.", null)
                            return@setMethodCallHandler
                        }
                        val archiveInfo = packageManager.getPackageArchiveInfo(canonicalFile, 0)
                        if (archiveInfo != null && archiveInfo.packageName != applicationContext.packageName) {
                            result.error("INVALID_PACKAGE", "Paket APK tidak cocok dengan Mcid Hub.", null)
                            return@setMethodCallHandler
                        }
                        try {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                                !packageManager.canRequestPackageInstalls()
                            ) {
                                val permIntent = Intent(
                                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                    Uri.parse("package:$packageName")
                                ).apply {
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                startActivity(permIntent)
                                result.error(
                                    "PERMISSION_REQUIRED",
                                    "Izinkan instalasi dari sumber ini, lalu kembali dan tekan Pasang Sekarang.",
                                    null
                                )
                                return@setMethodCallHandler
                            }

                            val uri = FileProvider.getUriForFile(
                                this,
                                "${applicationContext.packageName}.fileprovider",
                                file
                            )
                            val installIntent = Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(uri, "application/vnd.android.package-archive")
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(installIntent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("INSTALL_ERROR", e.message ?: "Gagal membuka installer APK.", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
