package lol.soymilk.kalendae

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

class MainActivity : FlutterActivity() {
    private val openCalendar = 4822
    private var reading: MethodChannel.Result? = null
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
                    "import" -> {
                        if (reading != null) {
                            result.error("busy", "Picker already open", null)
                            return@setMethodCallHandler
                        }
                        reading = result
                        try {
                            startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type = "*/*"
                            }, openCalendar)
                        } catch (_: Exception) {
                            reading = null
                            result.error("import", "Cannot open file picker", null)
                        }
                    }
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
        if (requestCode == openCalendar) {
            val result = reading ?: return
            reading = null
            val uri = data?.data
            if (resultCode != Activity.RESULT_OK || uri == null) {
                result.success(null)
                return
            }
            Thread {
                try {
                    val bytes = java.io.ByteArrayOutputStream()
                    checkNotNull(contentResolver.openInputStream(uri)).use { input ->
                        val buffer = ByteArray(8192)
                        while (true) {
                            val count = input.read(buffer)
                            if (count < 0) break
                            require(bytes.size() + count <= 1500000)
                            bytes.write(buffer, 0, count)
                        }
                    }
                    runOnUiThread { result.success(bytes.toByteArray()) }
                } catch (_: Exception) {
                    runOnUiThread { result.error("import", "Read failed", null) }
                }
            }.start()
            return
        }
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
