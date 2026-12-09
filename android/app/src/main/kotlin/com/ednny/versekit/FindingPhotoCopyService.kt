package com.ednny.versekit

import android.app.Service
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.Message
import android.os.Messenger
import android.os.Process
import androidx.exifinterface.media.ExifInterface
import java.io.File
import java.io.FileOutputStream
import java.util.UUID

/** Only copies and decodes; the application process exclusively owns journal transitions. */
internal class FindingPhotoCopyService : Service() {
    private val handler: Handler by lazy { Handler(Looper.getMainLooper()) { message ->
        when (message.what) {
            START -> {
                val id = message.data.getString("id")
                val uri = message.data.getString("uri")
                val reply = message.replyTo
                if (busy || id == null || uri == null || !valid(id) || reply == null) {
                    reply?.let { respond(it, false) }
                } else {
                    busy = true
                    val timeout = Runnable { Process.killProcess(Process.myPid()) }
                    handler.postDelayed(timeout, TIMEOUT_MS)
                    Thread {
                        val success = try {
                            FindingPhotoJournal.withWriterBarrier(applicationContext, id) {
                                val input = FindingPhotoJournal.copyInput(applicationContext, id, uri)
                                    ?: throw IllegalArgumentException("Invalid photo source")
                                copy(id, input.first, input.second)
                            }
                            true
                        } catch (_: Exception) { false }
                        handler.post {
                            handler.removeCallbacks(timeout)
                            respond(reply, success)
                            busy = false
                        }
                    }.start()
                }
                true
            }
            CANCEL -> { Process.killProcess(Process.myPid()); true }
            else -> false
        }
    }
    }
    private val messenger = Messenger(handler)
    private var busy = false

    override fun onBind(intent: Intent?): IBinder = messenger.binder
    override fun onUnbind(intent: Intent?): Boolean {
        // A dead or detached client cannot leave a blocked provider read behind.
        Process.killProcess(Process.myPid())
        return false
    }

    private fun respond(reply: Messenger, success: Boolean) {
        try {
            reply.send(Message.obtain(null, DONE).apply { data = Bundle().apply { putBoolean("success", success) } })
        } catch (_: Exception) { }
    }

    private fun copy(id: String, sourceType: String, uri: Uri) {
        val dir = File(noBackupFilesDir, "finding-photo").apply { mkdirs() }
        val input = File(dir, "$id.input")
        val output = File(dir, "$id.pending")
        try {
            val stream = if (sourceType == "camera") FindingPhotoJournal.camera(applicationContext, id).inputStream() else contentResolver.openInputStream(uri)!!
            stream.use { source ->
                input.outputStream().use { target ->
                    val buffer = ByteArray(64 * 1024)
                    var total = 0L
                    while (true) {
                        val count = source.read(buffer)
                        if (count < 0) break
                        total += count
                        require(total <= 50L * 1024 * 1024)
                        target.write(buffer, 0, count)
                    }
                }
            }
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(input.path, bounds)
            require(bounds.outWidth > 0 && bounds.outHeight > 0 && bounds.outWidth.toLong() * bounds.outHeight <= 100_000_000)
            var sample = 1
            while (maxOf(bounds.outWidth, bounds.outHeight) / sample > 1024) sample *= 2
            val decoded = BitmapFactory.decodeFile(input.path, BitmapFactory.Options().apply { inSampleSize = sample })
                ?: throw IllegalArgumentException("Invalid image")
            try {
                val orientation = ExifInterface(input.path).getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)
                val matrix = Matrix().apply {
                    when (orientation) {
                        ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> setScale(-1f, 1f)
                        ExifInterface.ORIENTATION_ROTATE_180 -> setRotate(180f)
                        ExifInterface.ORIENTATION_FLIP_VERTICAL -> setScale(1f, -1f)
                        ExifInterface.ORIENTATION_TRANSPOSE -> { setRotate(90f); postScale(-1f, 1f) }
                        ExifInterface.ORIENTATION_ROTATE_90 -> setRotate(90f)
                        ExifInterface.ORIENTATION_TRANSVERSE -> { setRotate(-90f); postScale(-1f, 1f) }
                        ExifInterface.ORIENTATION_ROTATE_270 -> setRotate(-90f)
                    }
                    val scale = minOf(1f, 512f / maxOf(decoded.width, decoded.height))
                    postScale(scale, scale)
                }
                val result = Bitmap.createBitmap(decoded, 0, 0, decoded.width, decoded.height, matrix, true)
                try {
                    FileOutputStream(output).use { out ->
                        require(result.compress(Bitmap.CompressFormat.PNG, 100, out))
                        out.fd.sync()
                    }
                    require(output.length() in 1..(1536 * 1024L))
                    // The final name is the completion marker; partial bytes stay pending.
                    check(output.renameTo(FindingPhotoJournal.image(applicationContext, id)))
                    val directory = android.system.Os.open(dir.path, android.system.OsConstants.O_RDONLY, 0)
                    try { android.system.Os.fsync(directory) } finally { android.system.Os.close(directory) }
                } finally {
                    if (result !== decoded) result.recycle()
                }
            } finally {
                decoded.recycle()
            }
        } catch (error: Exception) {
            output.delete()
            throw error
        } finally {
            input.delete()
        }
    }

    companion object {
        const val START = 1
        const val CANCEL = 2
        const val DONE = 3
        const val TIMEOUT_MS = 30_000L
        private fun valid(id: String): Boolean = try { UUID.fromString(id).toString() == id } catch (_: IllegalArgumentException) { false }
    }
}
