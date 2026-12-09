package com.ednny.versekit

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.Message
import android.os.Messenger

/** One binding at a time; all methods and callbacks run on the main thread. */
internal object FindingPhotoCopyClient {
    private val handler = Handler(Looper.getMainLooper())
    private var current: Operation? = null
    private val finishing = mutableMapOf<String, MutableList<(Boolean) -> Unit>>()
    private val finishExecutor = java.util.concurrent.Executors.newCachedThreadPool()

    fun startFinalized(context: Context, id: String, uri: Uri, done: (Boolean) -> Unit) {
        check(Looper.myLooper() == Looper.getMainLooper())
        val existing = finishing[id]
        if (existing != null) { existing.add(done); return }
        finishing[id] = mutableListOf(done)
        start(context, id, uri) { success ->
            finishExecutor.execute {
                val finished = try {
                    FindingPhotoJournal.finishCopy(context.applicationContext, id)
                    true
                } catch (_: Exception) {
                    // Keep a completed copy and its processing record for the
                    // next read to retry publication.
                    false
                }
                handler.post { finishing.remove(id)?.forEach { it(success && finished) } }
            }
        }
    }

    fun start(context: Context, id: String, uri: Uri, done: (Boolean) -> Unit) {
        check(Looper.myLooper() == Looper.getMainLooper())
        val old = current
        if (old != null) {
            if (old.id == id) old.callbacks.add(done) else done(false)
            return
        }
        val operation = Operation(context.applicationContext, id, uri, done)
        current = operation
        operation.start()
    }

    fun cancel(id: String) {
        check(Looper.myLooper() == Looper.getMainLooper())
        val operation = current ?: return
        if (operation.id == id) operation.cancel()
    }

    private class Operation(
        private val context: Context,
        val id: String,
        private val uri: Uri,
        done: (Boolean) -> Unit,
    ) : ServiceConnection {
        val callbacks = mutableListOf(done)
        private var bound = false
        private var remote: Messenger? = null
        private val timeout = Runnable { complete(false) }
        private val reply = Messenger(Handler(Looper.getMainLooper()) { message ->
            if (message.what == FindingPhotoCopyService.DONE) {
                complete(message.data.getBoolean("success"))
                true
            } else false
        })

        fun start() {
            try {
                bound = context.bindService(Intent(context, FindingPhotoCopyService::class.java), this, Context.BIND_AUTO_CREATE)
                if (bound) handler.postDelayed(timeout, FindingPhotoCopyService.TIMEOUT_MS + 5_000L) else complete(false)
            } catch (_: Exception) { complete(false) }
        }

        override fun onServiceConnected(name: ComponentName, service: IBinder) {
            if (current !== this) return
            try {
                remote = Messenger(service)
                remote!!.send(Message.obtain(null, FindingPhotoCopyService.START).apply {
                    replyTo = reply
                    data = Bundle().apply { putString("id", id); putString("uri", uri.toString()) }
                })
            } catch (_: Exception) { complete(false) }
        }

        override fun onServiceDisconnected(name: ComponentName) = complete(false)
        override fun onBindingDied(name: ComponentName) = complete(false)
        override fun onNullBinding(name: ComponentName) = complete(false)

        fun cancel() {
            if (current !== this) return
            try { remote?.send(Message.obtain(null, FindingPhotoCopyService.CANCEL)) } catch (_: Exception) { }
            complete(false)
        }

        private fun complete(success: Boolean) {
            if (current !== this) return
            detach()
            callbacks.forEach { it(success) }
        }

        private fun detach() {
            current = null
            handler.removeCallbacks(timeout)
            if (bound) {
                bound = false
                try { context.unbindService(this) } catch (_: IllegalArgumentException) { }
            }
        }
    }
}
