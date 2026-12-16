package net.mumcu.viki

import android.Manifest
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

class MainActivity : FlutterActivity() {
    private var permissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "net.mumcu.viki/native")
            .setMethodCallHandler { call, result ->
                try {
                    handle(call, result)
                } catch (e: Exception) {
                    result.error("native", e.message, null)
                }
            }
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
                Reminders.replaceAll(this, call.argument("channel")!!, call.argument("items")!!)
                result.success(null)
            }
            "requestNotifications" -> requestNotifications(result)
            "canRemindExactly" -> result.success(Reminders.canBeExact(this))
            "openExactSettings" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    startActivity(
                        Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, Uri.parse("package:$packageName"))
                    )
                }
                result.success(null)
            }
            else -> result.notImplemented()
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
