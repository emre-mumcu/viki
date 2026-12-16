package net.mumcu.viki

import android.content.Intent
import android.net.Uri
import android.util.AtomicFile
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileNotFoundException

class MainActivity : FlutterActivity() {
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
            else -> result.notImplemented()
        }
    }

    private fun dataFile(call: MethodCall) =
        AtomicFile(File(filesDir, call.argument<String>("file")!!))
}
