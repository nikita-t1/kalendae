package lol.soymilk.kalendae

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

class MainActivity : FlutterActivity() {
    private val saveCalendar = 4821
    private var pending: Pair<ByteArray, MethodChannel.Result>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kalendae/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "cancelSync" -> {
                        SyncJob.cancel(applicationContext)
                        result.success(true)
                    }
                    "scheduleSync" -> result.success(SyncJob.schedule(applicationContext))
                    "timeZone" -> result.success(TimeZone.getDefault().id)
                    "export" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        if (pending != null || bytes == null) {
                            result.error("export", "Cannot start export", null)
                            return@setMethodCallHandler
                        }
                        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "text/calendar"
                            putExtra(Intent.EXTRA_TITLE, call.argument<String>("name"))
                        }
                        pending = bytes to result
                        try {
                            startActivityForResult(intent, saveCalendar)
                        } catch (_: Exception) {
                            pending = null
                            result.error("export", "Cannot open file picker", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != saveCalendar) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val (bytes, result) = pending ?: return
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(false)
            return
        }
        Thread {
            try {
                checkNotNull(contentResolver.openOutputStream(uri, "wt")).use { it.write(bytes) }
                runOnUiThread { result.success(true) }
            } catch (_: Exception) {
                runOnUiThread { result.error("export", "Write failed", null) }
            }
        }.start()
    }
}
