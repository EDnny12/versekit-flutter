package com.ednny.versekit

import android.content.Intent
import com.google.mlkit.genai.common.FeatureStatus
import com.google.mlkit.genai.common.DownloadStatus
import io.flutter.plugin.common.EventChannel
import com.google.mlkit.genai.prompt.Generation
import com.google.mlkit.genai.prompt.TextPart
import com.google.mlkit.genai.prompt.generateContentRequest
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.TimeoutCancellationException
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.withTimeout
import kotlinx.coroutines.withContext

class MainActivity : FlutterActivity() {
    companion object {
        private val recoveryExecutor = java.util.concurrent.Executors.newCachedThreadPool()
    }
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private val modelHolder = lazy { Generation.getClient() }
    private val model by modelHolder
    private var operation: Job? = null
    private var started = false
    private var downloadSink: EventChannel.EventSink? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "versekit/finding_photo")
            .setMethodCallHandler { call, result ->
                val id = call.argument<String>("requestId")
                if (id == null) {
                    result.error("invalid", "Missing request", null)
                    return@setMethodCallHandler
                }
                scope.launch {
                    try {
                        when (call.method) {
                            "launch" -> {
                                val source = call.argument<String>("source") ?: throw IllegalArgumentException()
                                val issuedAt = call.argument<Number>("issuedAt")?.toLong() ?: throw IllegalArgumentException()
                                val accepted = withContext(Dispatchers.IO) {
                                    FindingPhotoJournal.reserve(applicationContext, id, source, issuedAt)
                                }
                                if (accepted) startActivity(Intent(this@MainActivity, FindingPhotoActivity::class.java).putExtra("requestId", id))
                                result.success(accepted)
                            }
                            "read" -> {
                                val (value, uri) = withContext(Dispatchers.IO) { FindingPhotoJournal.readForRecovery(applicationContext, id) }
                                if (uri == null) {
                                    result.success(withContext(Dispatchers.IO) { FindingPhotoJournal.delivery(id, value) })
                                } else {
                                    val context = applicationContext
                                    FindingPhotoCopyClient.startFinalized(context, id, android.net.Uri.parse(uri)) { _ ->
                                        recoveryExecutor.execute {
                                            try {
                                                val recovered = FindingPhotoJournal.read(context, id)
                                                val delivered = FindingPhotoJournal.delivery(id, recovered)
                                                runOnUiThread { result.success(delivered) }
                                            } catch (_: Exception) {
                                                runOnUiThread { result.error("finding_photo", "Photo operation failed", null) }
                                            }
                                        }
                                    }
                                }
                            }
                            "ack", "abandon" -> {
                                FindingPhotoJournal.suppressLaunch(id)
                                FindingPhotoCopyClient.cancel(id)
                                withContext(Dispatchers.IO) { FindingPhotoJournal.retire(applicationContext, id) }
                                result.success(null)
                            }
                            else -> result.notImplemented()
                        }
                    } catch (_: Exception) {
                        result.error("finding_photo", "Photo operation failed", null)
                    }
                }
            }
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "versekit/nano_download")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) { downloadSink = events }
                override fun onCancel(arguments: Any?) { downloadSink = null }
            })
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "versekit/nano")
            .setMethodCallHandler { call, result ->
                if (call.method == "cancel") {
                    operation?.cancel()
                    result.success(null)
                    return@setMethodCallHandler
                }
                if (!started) {
                    result.error("background", "Model is available only in foreground", null)
                    return@setMethodCallHandler
                }
                if (operation?.isActive == true) {
                    result.error("busy", "Another operation is active", null)
                    return@setMethodCallHandler
                }
                operation = scope.launch {
                    try {
                        when (call.method) {
                            "status" -> result.success(status())
                            "prepare" -> {
                                if (model.checkStatus() != FeatureStatus.DOWNLOADABLE) {
                                    result.error("unavailable", "Model cannot be prepared", null)
                                } else {
                                    var failed = false
                                    var completed = false
                                    withTimeout(600_000) {
                                        model.download().collect { event ->
                                            when (event) {
                                                is DownloadStatus.DownloadStarted, is DownloadStatus.DownloadProgress -> downloadSink?.success("downloading")
                                                is DownloadStatus.DownloadCompleted -> { completed = true; downloadSink?.success("available") }
                                                is DownloadStatus.DownloadFailed -> { failed = true; downloadSink?.success("failed") }
                                            }
                                        }
                                    }
                                    result.success(if (failed || !completed) "failed" else status())
                                }
                            }
                            "generate" -> {
                                val prompt = call.argument<String>("prompt")
                                if (prompt == null || prompt.length > 1024 || model.checkStatus() != FeatureStatus.AVAILABLE) {
                                    result.error("unavailable", "Model is not ready", null)
                                } else {
                                    val request = generateContentRequest(TextPart(prompt)) { maxOutputTokens = 128 }
                                    val response = withTimeout(20_000) { model.generateContent(request) }
                                    result.success(response.candidates.firstOrNull()?.text)
                                }
                            }
                            else -> result.notImplemented()
                        }
                    } catch (_: TimeoutCancellationException) {
                        if (call.method == "prepare") downloadSink?.success("failed")
                        result.error("timeout", "Model operation timed out", null)
                    } catch (_: CancellationException) {
                        result.error("cancelled", "Operation cancelled", null)
                    } catch (_: Exception) {
                        if (call.method == "prepare") downloadSink?.success("failed")
                        result.error("unavailable", "Model operation failed", null)
                    }
                }
            }
    }

    private suspend fun status(): String = when (model.checkStatus()) {
        FeatureStatus.AVAILABLE -> "available"
        FeatureStatus.DOWNLOADABLE -> "downloadable"
        FeatureStatus.DOWNLOADING -> "downloading"
        else -> "unavailable"
    }

    override fun onStart() {
        super.onStart()
        started = true
    }

    override fun onStop() {
        started = false
        operation?.cancel()
        super.onStop()
    }

    override fun onDestroy() {
        operation?.cancel()
        scope.cancel()
        if (modelHolder.isInitialized()) model.close()
        super.onDestroy()
    }
}
