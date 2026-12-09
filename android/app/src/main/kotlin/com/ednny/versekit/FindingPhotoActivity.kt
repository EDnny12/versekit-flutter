package com.ednny.versekit

import android.app.Activity
import android.content.ClipData
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.MediaStore
import android.view.Gravity
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.ScrollView
import android.widget.TextView
import androidx.activity.ComponentActivity
import androidx.activity.OnBackPressedCallback
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.FileProvider
import java.util.concurrent.Executors

internal class FindingPhotoActivity : ComponentActivity() {
    private val id: String by lazy { intent.getStringExtra("requestId") ?: "" }
    private var pickerLaunched = false
    private var cancelled = false
    private var terminalState: String? = null
    private val stateObserver: (String) -> Unit = { state ->
        if (state in setOf("photo", "delivered", "cancelled", "error", "retired")) {
            runOnUiThread {
                if (!isDestroyed && !isFinishing && !FindingPhotoJournal.cancellationPending(id)) finish()
            }
        }
    }
    private val gallery = registerForActivityResult(ActivityResultContracts.PickVisualMedia()) { uri ->
        if (uri == null) finishWith("cancelled") else process(uri)
    }
    private val camera = registerForActivityResult(ActivityResultContracts.StartActivityForResult()) { result ->
        if (result.resultCode != Activity.RESULT_OK) finishWith("cancelled")
        else process(Uri.fromFile(FindingPhotoJournal.camera(applicationContext, id)))
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(ScrollView(this).apply {
            isFillViewport = true
            addView(LinearLayout(context).apply {
                orientation = LinearLayout.VERTICAL
                gravity = Gravity.CENTER
                val padding = (32 * resources.displayMetrics.density).toInt()
                setPadding(padding, padding, padding, padding)
                addView(ProgressBar(context).apply { contentDescription = getString(R.string.finding_photo_progress) })
                addView(TextView(context).apply {
                    text = getString(R.string.finding_photo_progress)
                    textSize = 18f
                    gravity = Gravity.CENTER
                    accessibilityLiveRegion = android.view.View.ACCESSIBILITY_LIVE_REGION_POLITE
                })
                addView(Button(context).apply {
                    text = getString(R.string.finding_photo_cancel)
                    setOnClickListener { finishWith("cancelled") }
                })
            })
        })
        pickerLaunched = savedInstanceState?.getBoolean("pickerLaunched") == true
        val restoredTerminal = savedInstanceState?.getString("terminalState")
        val requestId = id
        val context = applicationContext
        FindingPhotoJournal.observe(requestId, stateObserver)
        onBackPressedDispatcher.addCallback(this, object : OnBackPressedCallback(true) {
            override fun handleOnBackPressed() = finishWith("cancelled")
        })
        if (restoredTerminal != null) finishWith(restoredTerminal)
        controlExecutor.execute {
            if (pickerLaunched) {
                try { FindingPhotoJournal.adoptStarted(context, requestId) } catch (_: Exception) { }
            }
            val source = try {
                FindingPhotoJournal.begin(context, requestId)
                    ?: if (!pickerLaunched) FindingPhotoJournal.undispatchedSource(context, requestId) else null
            } catch (_: Exception) { null }
            val (state, uri) = if (source == null) {
                try { FindingPhotoJournal.detail(context, requestId) } catch (_: Exception) { "error" to null }
            } else "launch" to null
            val cameraUri = if (source == "camera") try {
                val file = FindingPhotoJournal.camera(context, requestId)
                check(file.parentFile!!.isDirectory || file.parentFile!!.mkdirs())
                FileProvider.getUriForFile(context, "${context.packageName}.finding-photo", file)
            } catch (_: Exception) { null } else null
            var publicationFailed = false
            val copied = state == "processing" && try {
                FindingPhotoJournal.publishCompletedCopy(context, requestId)
            } catch (_: Exception) {
                publicationFailed = FindingPhotoJournal.completedCopyExists(context, requestId)
                false
            }
            if (state == "launch") beforeDispatch?.invoke()
            runOnUiThread {
                if (cancelled || FindingPhotoJournal.launchSuppressed(requestId) || isFinishing || isDestroyed) return@runOnUiThread
                when (state) {
                    "started" -> if (!pickerLaunched && !FindingPhotoJournal.pickerWasLaunched(requestId) && !FindingPhotoJournal.resultPending(requestId) && !FindingPhotoJournal.isProcessing(requestId)) finishWith("error")
                    "processing" -> when {
                        copied || publicationFailed -> finish()
                        uri == null -> finishWith("error")
                        else -> process(Uri.parse(uri), resume = true)
                    }
                    "launch" -> if (source == "camera" && cameraUri == null) finishWith("error") else launchPicker(source!!, cameraUri)
                    else -> finish()
                }
            }
        }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        outState.putBoolean("pickerLaunched", pickerLaunched)
        outState.putString("terminalState", terminalState)
        super.onSaveInstanceState(outState)
    }

    override fun onDestroy() {
        FindingPhotoJournal.unobserve(id, stateObserver)
        super.onDestroy()
    }

    override fun finish() {
        // Every asynchronous exit must leave the retry UI available until a
        // cancellation with an uncertain durable outcome has been resolved.
        if (!FindingPhotoJournal.cancellationPending(id)) super.finish()
    }

    private fun launchPicker(source: String, cameraUri: Uri?) {
        if (cancelled || isFinishing || isDestroyed) return
        try {
            val launched = FindingPhotoJournal.launchIfStarted(id) {
                val override = dispatchOverride
                if (override != null) {
                    override(source)
                } else if (source == "gallery") {
                    gallery.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly))
                } else {
                    val uri = requireNotNull(cameraUri)
                    val capture = Intent(MediaStore.ACTION_IMAGE_CAPTURE).apply {
                        putExtra(MediaStore.EXTRA_OUTPUT, uri)
                        clipData = ClipData.newRawUri("photo", uri)
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                    }
                    camera.launch(capture)
                }
            }
            if (launched) pickerLaunched = true
            else if (!FindingPhotoJournal.pickerWasLaunched(id)) finish()
        } catch (_: Exception) {
            finishWith("error")
        }
    }

    private fun finishWith(state: String) {
        if (cancelled) return
        if (state == "cancelled") {
            if (!FindingPhotoJournal.beginCancellation(id)) {
                if (!FindingPhotoJournal.cancellationPending(id)) finish()
                return
            }
        }
        cancelled = true
        terminalState = state
        if (state != "cancelled") FindingPhotoJournal.suppressLaunch(id)
        val context = applicationContext
        controlExecutor.execute {
            if (state == "cancelled") {
                try {
                    FindingPhotoJournal.completeCancellation(context, id)
                } catch (_: Exception) {
                    val photoReady = try { FindingPhotoJournal.detail(context, id).first == "photo" } catch (_: Exception) { false }
                    runOnUiThread {
                        cancelled = false
                        terminalState = null
                        if (!isDestroyed) {
                            android.widget.Toast.makeText(this, R.string.finding_photo_cancel_failed, android.widget.Toast.LENGTH_LONG).show()
                            if (photoReady && !FindingPhotoJournal.cancellationPending(id)) finish()
                        }
                    }
                    return@execute
                }
            }
            val marked = try {
                FindingPhotoJournal.markTerminal(context, id, state)
            } catch (_: Exception) {
                // Retain the request for explicit retry or discard.
                false
            }
            runOnUiThread {
                if (marked) FindingPhotoCopyClient.cancel(id)
                controlExecutor.execute {
                    try {
                        if (marked) FindingPhotoJournal.cleanupTerminal(context, id, state)
                    } catch (_: Exception) { }
                    runOnUiThread { finish() }
                }
            }
        }
    }

    private fun process(uri: Uri, resume: Boolean = false) {
        val context = applicationContext
        FindingPhotoJournal.beginResult(id)
        controlExecutor.execute {
            val allowed = try {
                resume || FindingPhotoJournal.processing(context, id, uri.toString())
            } catch (_: Exception) { false }
            FindingPhotoJournal.endResult(id)
            if (!allowed) {
                if (!resume && !FindingPhotoJournal.launchSuppressed(id)) try { FindingPhotoJournal.terminal(context, id, "error") } catch (_: Exception) { }
                runOnUiThread { finish() }
                return@execute
            }
            runOnUiThread {
                // The delivered result belongs to the request, not this Activity
                // instance. A recreation must not strand a durable processing record.
                if (!FindingPhotoJournal.isProcessing(id)) {
                    if (!FindingPhotoJournal.cancellationPending(id)) finish()
                    return@runOnUiThread
                }
                FindingPhotoCopyClient.startFinalized(context, id, uri) { _ ->
                    if (cancelled) return@startFinalized
                    finish()
                }
            }
        }
    }

    companion object {
        private val controlExecutor = Executors.newCachedThreadPool()
        @Volatile internal var beforeDispatch: (() -> Unit)? = null
        @Volatile internal var dispatchOverride: ((String) -> Unit)? = null
    }
}
