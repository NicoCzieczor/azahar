package org.citra.citra_emu.pokehub

import android.annotation.SuppressLint
import android.app.Activity
import android.app.DownloadManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageInstaller
import android.net.Uri
import android.os.Build
import android.util.Log
import android.widget.Toast
import androidx.core.content.ContextCompat
import com.google.android.material.dialog.MaterialAlertDialogBuilder
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import okhttp3.OkHttpClient
import okhttp3.Request
import org.citra.citra_emu.BuildConfig
import java.io.File
import java.io.FileInputStream
import java.lang.ref.WeakReference
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread

/**
 * PokéHub 3DS: Schlanker In-App-Updater über GitHub Releases (NicoCzieczor/azahar).
 * Prüft einmal pro App-Start im Hintergrund auf ein neueres Release, zeigt die deutschen Release-Notes
 * und lädt/installiert die signierte APK per DownloadManager + PackageInstaller (wie PokéHub Emu Android).
 */
object PokeHubUpdater {
    private const val TAG = "PokeHub"
    private const val LATEST_RELEASE_URL = "https://api.github.com/repos/NicoCzieczor/azahar/releases/latest"
    private const val APK_MIME = "application/vnd.android.package-archive"
    private const val PREFS = "pokehub_updates"
    private const val KEY_SKIP = "skip_version"
    private const val EXTRA_DOWNLOAD_ID = "pokehub_download_id"

    private val checkedThisLaunch = AtomicBoolean(false)

    private val http: OkHttpClient by lazy {
        OkHttpClient.Builder()
            .connectTimeout(10, TimeUnit.SECONDS)
            .readTimeout(10, TimeUnit.SECONDS)
            .callTimeout(15, TimeUnit.SECONDS)
            .build()
    }

    private data class SemVer(val major: Int, val minor: Int, val patch: Int) : Comparable<SemVer> {
        override fun compareTo(other: SemVer): Int =
            compareValuesBy(this, other, SemVer::major, SemVer::minor, SemVer::patch)

        override fun toString(): String = "$major.$minor.$patch"

        companion object {
            private val REGEX = Regex("""(\d+)\.(\d+)(?:\.(\d+))?""")
            fun parse(raw: String): SemVer? {
                val m = REGEX.find(raw) ?: return null
                return SemVer(
                    m.groupValues[1].toIntOrNull() ?: return null,
                    m.groupValues[2].toIntOrNull() ?: return null,
                    m.groupValues[3].toIntOrNull() ?: 0,
                )
            }
        }
    }

    private data class ReleaseInfo(
        val version: SemVer,
        val tag: String,
        val notes: String,
        val apkUrl: String,
    )

    /** Einmal pro App-Start aus MainActivity.onCreate() aufrufen. */
    fun checkOnStartup(activity: Activity) {
        if (!checkedThisLaunch.compareAndSet(false, true)) return
        val appContext = activity.applicationContext
        val activityRef = WeakReference(activity)
        val current = SemVer.parse(BuildConfig.VERSION_NAME) ?: return

        thread(name = "PokeHub-UpdateCheck", isDaemon = true) {
            val release = fetchLatestRelease() ?: return@thread
            if (release.version <= current) return@thread

            val skipped = appContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .getString(KEY_SKIP, null)?.let { SemVer.parse(it) }
            if (skipped != null && skipped >= release.version) return@thread

            val act = activityRef.get() ?: return@thread
            act.runOnUiThread {
                if (act.isFinishing || act.isDestroyed) return@runOnUiThread
                showUpdateDialog(act, release)
            }
        }
    }

    private fun fetchLatestRelease(): ReleaseInfo? {
        return try {
            val req = Request.Builder()
                .url(LATEST_RELEASE_URL)
                .header("Accept", "application/vnd.github+json")
                .header("User-Agent", "PokeHub3DS/${BuildConfig.VERSION_NAME}")
                .build()
            http.newCall(req).execute().use { resp ->
                if (!resp.isSuccessful) return null
                val body = resp.body?.string() ?: return null
                val root = Json.parseToJsonElement(body) as? JsonObject ?: return null
                val tag = (root["tag_name"] as? JsonPrimitive)?.content ?: return null
                val ver = SemVer.parse(tag) ?: return null
                val notes = (root["body"] as? JsonPrimitive)?.content?.trim().orEmpty()
                val assets = root["assets"] as? JsonArray ?: return null
                val apkUrl = assets.firstNotNullOfOrNull { el ->
                    val obj = el as? JsonObject ?: return@firstNotNullOfOrNull null
                    val name = (obj["name"] as? JsonPrimitive)?.content.orEmpty()
                    val mime = (obj["content_type"] as? JsonPrimitive)?.content.orEmpty()
                    val url = (obj["browser_download_url"] as? JsonPrimitive)?.content.orEmpty()
                    if (url.isNotEmpty() && (mime == APK_MIME || name.endsWith(".apk", ignoreCase = true))) url else null
                } ?: return null
                ReleaseInfo(ver, tag, notes, apkUrl)
            }
        } catch (e: Exception) {
            Log.d(TAG, "Update-Prüfung übersprungen: ${e.message}")
            null
        }
    }

    private fun showUpdateDialog(activity: Activity, release: ReleaseInfo) {
        val message = release.notes.ifEmpty { "Eine neue Version von PokéHub 3DS ist verfügbar." }
        MaterialAlertDialogBuilder(activity)
            .setTitle("Update verfügbar (${release.version})")
            .setMessage(message)
            .setPositiveButton("Aktualisieren") { _, _ ->
                startDownloadAndInstall(activity.applicationContext, release)
            }
            .setNegativeButton("Später", null)
            .setNeutralButton("Überspringen") { _, _ ->
                activity.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                    .edit()
                    .putString(KEY_SKIP, release.version.toString())
                    .apply()
            }
            .show()
    }

    private fun startDownloadAndInstall(appContext: Context, release: ReleaseInfo) {
        val updatesDir = appContext.externalCacheDir?.let { File(it, "updates") }
        if (updatesDir == null || (!updatesDir.isDirectory && !updatesDir.mkdirs())) {
            Toast.makeText(appContext, "Update-Ordner konnte nicht angelegt werden.", Toast.LENGTH_LONG).show()
            return
        }
        val destFile = File(updatesDir, "PokeHub3DS.apk")
        if (destFile.exists()) destFile.delete()

        val dm = appContext.getSystemService(DownloadManager::class.java)
        if (dm == null) {
            Toast.makeText(appContext, "DownloadManager nicht verfügbar.", Toast.LENGTH_LONG).show()
            return
        }

        val request = DownloadManager.Request(Uri.parse(release.apkUrl)).apply {
            setDestinationUri(Uri.fromFile(destFile))
            setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
            setMimeType(APK_MIME)
            setTitle("PokéHub 3DS ${release.version}")
        }
        val downloadId = dm.enqueue(request)
        Toast.makeText(appContext, "Update ${release.version} wird heruntergeladen …", Toast.LENGTH_SHORT).show()

        val installAction = "${appContext.packageName}.POKEHUB_INSTALL_RESULT"
        val installReceiver = object : BroadcastReceiver() {
            override fun onReceive(ctx: Context, intent: Intent?) {
                if (intent == null) return
                val status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)
                val dlId = intent.getLongExtra(EXTRA_DOWNLOAD_ID, -1L)
                when (status) {
                    PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                        val confirmIntent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            intent.getParcelableExtra(Intent.EXTRA_INTENT, Intent::class.java)
                        } else {
                            @Suppress("DEPRECATION")
                            intent.getParcelableExtra(Intent.EXTRA_INTENT)
                        }
                        if (confirmIntent != null) {
                            confirmIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            @SuppressLint("UnsafeIntentLaunch")
                            ctx.startActivity(confirmIntent)
                        }
                    }

                    PackageInstaller.STATUS_SUCCESS -> {
                        runCatching { appContext.unregisterReceiver(this) }
                        if (dlId != -1L) dm.remove(dlId)
                    }

                    PackageInstaller.STATUS_FAILURE_ABORTED -> {
                        runCatching { appContext.unregisterReceiver(this) }
                        Toast.makeText(ctx, "Update abgebrochen.", Toast.LENGTH_LONG).show()
                    }

                    else -> {
                        runCatching { appContext.unregisterReceiver(this) }
                        Log.w(TAG, "Update-Installation fehlgeschlagen: Status $status, ${intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE)}")
                        Toast.makeText(ctx, "Update fehlgeschlagen (Fehler $status).", Toast.LENGTH_LONG).show()
                    }
                }
            }
        }
        ContextCompat.registerReceiver(
            appContext,
            installReceiver,
            IntentFilter(installAction),
            ContextCompat.RECEIVER_NOT_EXPORTED,
        )

        val downloadReceiver = object : BroadcastReceiver() {
            override fun onReceive(ctx: Context?, intent: Intent?) {
                val id = intent?.getLongExtra(DownloadManager.EXTRA_DOWNLOAD_ID, -1L) ?: return
                if (id != downloadId) return
                runCatching { appContext.unregisterReceiver(this) }
                thread(name = "PokeHub-UpdateInstall", isDaemon = true) {
                    installDownloadedApk(appContext, dm, downloadId, installAction)
                }
            }
        }
        ContextCompat.registerReceiver(
            appContext,
            downloadReceiver,
            IntentFilter(DownloadManager.ACTION_DOWNLOAD_COMPLETE),
            ContextCompat.RECEIVER_EXPORTED,
        )
    }

    private fun installDownloadedApk(
        appContext: Context,
        dm: DownloadManager,
        downloadId: Long,
        installAction: String,
    ) {
        val installer = appContext.packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        val sessionId = installer.createSession(params)
        try {
            installer.openSession(sessionId).use { session ->
                dm.openDownloadedFile(downloadId).use { pfd ->
                    FileInputStream(pfd.fileDescriptor).use { input ->
                        session.openWrite("pokehub3ds_update", 0, -1).use { output ->
                            input.copyTo(output)
                            session.fsync(output)
                        }
                    }
                }
                val statusIntent = Intent(installAction).apply {
                    setPackage(appContext.packageName)
                    putExtra(EXTRA_DOWNLOAD_ID, downloadId)
                }
                val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    PendingIntent.FLAG_MUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
                } else {
                    PendingIntent.FLAG_UPDATE_CURRENT
                }
                val pending = PendingIntent.getBroadcast(appContext, sessionId, statusIntent, flags)
                @SuppressLint("RequestInstallPackagesPolicy")
                session.commit(pending.intentSender)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Update-APK konnte nicht installiert werden", e)
            runCatching { installer.abandonSession(sessionId) }
        }
    }
}
