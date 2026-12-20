package net.mumcu.viki

import android.Manifest
import android.app.Activity
import android.app.NotificationManager
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.AtomicFile
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileNotFoundException

private const val PERMISSION_REQUEST = 1
private const val SAVE_REQUEST = 2
private const val OPEN_REQUEST = 3
private const val MAX_IMPORT_BYTES = 20 * 1024 * 1024

class MainActivity : FlutterActivity() {
    companion object {
        /** Set while the app is open, so that a confirmed dose shows at once. */
        var channel: MethodChannel? = null
            private set
    }

    private var permissionResult: MethodChannel.Result? = null
    private var fileResult: MethodChannel.Result? = null
    private var fileContent: ByteArray? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "net.mumcu.viki/native").apply {
            setMethodCallHandler { call, result ->
                try {
                    handle(call, result)
                } catch (e: Exception) {
                    result.error("native", e.message, null)
                }
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        channel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "read" -> result.success(
                try {
                    dataFile(call).readFully().toString(Charsets.UTF_8)
                } catch (_: FileNotFoundException) {
                    null
                }
            )
            "write" -> {
                val file = dataFile(call)
                val out = file.startWrite()
                try {
                    out.write(call.argument<String>("data")!!.toByteArray())
                    file.finishWrite(out)
                } catch (e: Exception) {
                    file.failWrite(out)
                    throw e
                }
                result.success(null)
            }
            "openUrl" -> {
                startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(call.argument<String>("url"))))
                result.success(null)
            }
            "syncReminders" -> {
                Reminders.replaceAll(this, call.argument("items")!!, call.argument("settings")!!)
                result.success(null)
            }
            "readInbox" -> result.success(Reminders.inbox(this).toString())
            "clearInbox" -> {
                Reminders.clearInbox(this, call.argument("count")!!)
                result.success(null)
            }
            "requestNotifications" -> requestNotifications(result)
            "canRemindExactly" -> result.success(Reminders.canBeExact(this))
            "canBackUp" -> result.success(CloudBackup.isPossible(this))
            "pinWidget" -> result.success(NextDoseWidget.pin(this))
            "openExactSettings" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    startActivity(
                        Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, Uri.parse("package:$packageName"))
                    )
                }
                result.success(null)
            }
            "saveFile" -> {
                val content = call.argument<String>("text")?.toByteArray()
                    ?: Pdf.draw(call.argument("pages")!!)
                val intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
                    .setType(call.argument("mime"))
                    .putExtra(Intent.EXTRA_TITLE, call.argument<String>("name"))
                pickFile(intent, SAVE_REQUEST, result)
                fileContent = content
            }
            "openFile" -> pickFile(Intent(Intent.ACTION_OPEN_DOCUMENT).setType("*/*"), OPEN_REQUEST, result)
            else -> result.notImplemented()
        }
    }

    @Suppress("DEPRECATION")
    private fun pickFile(intent: Intent, request: Int, result: MethodChannel.Result) {
        startActivityForResult(intent.addCategory(Intent.CATEGORY_OPENABLE), request)
        fileResult?.success(null)
        fileResult = result
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != SAVE_REQUEST && requestCode != OPEN_REQUEST) return
        val result = fileResult ?: return
        val content = fileContent
        fileResult = null
        fileContent = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        try {
            if (requestCode == SAVE_REQUEST) {
                // "wt" cuts off the rest of a longer file that is overwritten.
                contentResolver.openOutputStream(uri, "wt")!!.use { it.write(content!!) }
                result.success(true)
            } else {
                val size = contentResolver.openAssetFileDescriptor(uri, "r")?.use { it.length } ?: 0
                require(size <= MAX_IMPORT_BYTES) { "File too large" }
                result.success(
                    contentResolver.openInputStream(uri)!!.use { it.readBytes().toString(Charsets.UTF_8) }
                )
            }
        } catch (e: Exception) {
            result.error("file", e.message, null)
        }
    }

    private fun notificationsEnabled() =
        getSystemService(NotificationManager::class.java).areNotificationsEnabled()

    private fun requestNotifications(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU || notificationsEnabled()) {
            result.success(notificationsEnabled())
            return
        }
        permissionResult?.success(false)
        permissionResult = result
        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), PERMISSION_REQUEST)
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, grants: IntArray) {
        super.onRequestPermissionsResult(code, permissions, grants)
        if (code != PERMISSION_REQUEST) return
        permissionResult?.success(notificationsEnabled())
        permissionResult = null
    }

    private fun dataFile(call: MethodCall) =
        AtomicFile(File(filesDir, call.argument<String>("file")!!))
}
