package com.ednny.versekit

import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.core.util.AtomicFile
import androidx.core.content.FileProvider
import org.json.JSONObject
import java.io.File
import java.io.RandomAccessFile
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CopyOnWriteArraySet
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.locks.ReentrantLock

/** Private, per-request records. Every transition is serialized with retirement. */
internal object FindingPhotoJournal {
    private val recordLocks = ConcurrentHashMap<String, ReentrantLock>()
    private val writerLocks = ConcurrentHashMap<String, ReentrantLock>()
    private val liveStates = ConcurrentHashMap<String, String>()
    private val launchLocks = ConcurrentHashMap<String, Any>()
    private val suppressed = ConcurrentHashMap.newKeySet<String>()
    private val cancellations = ConcurrentHashMap.newKeySet<String>()
    private val deliveries = ConcurrentHashMap.newKeySet<String>()
    private val pendingCancellations = ConcurrentHashMap.newKeySet<String>()
    private val cancellationWrites = ConcurrentHashMap.newKeySet<String>()
    private val pendingResults = ConcurrentHashMap.newKeySet<String>()
    private val launchedPickers = ConcurrentHashMap.newKeySet<String>()
    private val pendingPhotoPublications = ConcurrentHashMap.newKeySet<String>()
    private val observers = ConcurrentHashMap<String, CopyOnWriteArraySet<(String) -> Unit>>()
    private val sweeping = AtomicBoolean(false)
    private val processEpoch = UUID.randomUUID().toString()
    private const val LAUNCH_WINDOW_MS = 5 * 60 * 1000L
    private const val RETENTION_MS = 26 * 60 * 60 * 1000L
    @Volatile private var lastSweep = 0L
    @Volatile internal var beforeCancellationWrite: (() -> Unit)? = null
    @Volatile internal var afterCancellationRename: (() -> Unit)? = null
    @Volatile internal var beforeCancellationResync: (() -> Unit)? = null
    @Volatile internal var beforePhotoStore: (() -> Unit)? = null
    @Volatile internal var afterPhotoRename: (() -> Unit)? = null
    @Volatile internal var beforePhotoResync: (() -> Unit)? = null
    @Volatile internal var beforePhotoRead: (() -> Unit)? = null

    private fun valid(id: String): Boolean = try {
        UUID.fromString(id).toString() == id
    } catch (_: IllegalArgumentException) {
        false
    }

    private fun dir(context: Context): File = File(context.noBackupFilesDir, "finding-photo").apply { mkdirs() }
    private fun record(context: Context, id: String) = AtomicFile(File(dir(context), "$id.json"))
    private fun cancellation(context: Context, id: String) = AtomicFile(File(dir(context), "$id.cancel"))
    private fun grants(context: Context) = AtomicFile(File(dir(context), "owned-grants.json"))
    fun image(context: Context, id: String) = File(dir(context), "$id.png")
    fun camera(context: Context, id: String) = File(context.cacheDir, "finding-camera/$id.jpg")

    // AtomicFile requires external exclusion, including readers in the copy process.
    private fun <T> withRecord(context: Context, id: String, action: () -> T): T {
        val local = recordLocks.computeIfAbsent(id) { ReentrantLock() }
        local.lock()
        try {
            if (local.holdCount > 1) return action()
            RandomAccessFile(File(dir(context), "$id.record.lock"), "rw").use { file ->
                file.channel.lock().use { return action() }
            }
        } finally { local.unlock() }
    }

    // Kept separate from the journal: provider reads may stall until watchdog death.
    fun <T> withWriterBarrier(context: Context, id: String, action: () -> T): T {
        val local = writerLocks.computeIfAbsent(id) { ReentrantLock() }
        local.lock()
        try {
            RandomAccessFile(File(dir(context), "$id.writer.lock"), "rw").use { file ->
                file.channel.lock().use { return action() }
            }
        } finally { local.unlock() }
    }

    private fun <T> tryWriterBarrier(context: Context, id: String, action: () -> T): T? {
        val local = writerLocks.computeIfAbsent(id) { ReentrantLock() }
        if (!local.tryLock()) return null
        try {
            RandomAccessFile(File(dir(context), "$id.writer.lock"), "rw").use { file ->
                val held = file.channel.tryLock() ?: return null
                held.use { return action() }
            }
        } finally { local.unlock() }
    }

    private fun tryCleanup(context: Context, id: String): Boolean =
        tryWriterBarrier(context, id) { cleanupFiles(context, id); true } ?: false

    private fun syncDirectory(context: Context) {
        val fd = android.system.Os.open(dir(context).path, android.system.OsConstants.O_RDONLY, 0)
        try { android.system.Os.fsync(fd) } finally { android.system.Os.close(fd) }
    }

    private fun deleteFile(file: File) {
        check(!file.exists() || file.delete())
    }

    private fun cleanCamera(context: Context, id: String) {
        val file = camera(context, id)
        val uri = FileProvider.getUriForFile(context, "${context.packageName}.finding-photo", file)
        context.revokeUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
        deleteFile(file)
    }

    private fun load(context: Context, id: String): JSONObject? {
        val file = record(context, id)
        if (!file.baseFile.exists() && !File("${file.baseFile}.bak").exists()) return null
        val value = try {
            JSONObject(file.readFully().toString(Charsets.UTF_8))
        } catch (_: org.json.JSONException) {
            // A legacy platform AtomicFile could leave a truncated first write.
            // Preserve the identity as an error tombstone, never as a new request.
            JSONObject().put("state", "error").put("issuedAt", System.currentTimeMillis()).also {
                store(context, id, it)
            }
        }
        if (id in pendingPhotoPublications && value.optString("state") == "photo") {
            beforePhotoResync?.invoke()
            syncDirectory(context)
            pendingPhotoPublications.remove(id)
        }
        synchronized(launchLocks.computeIfAbsent(id) { Any() }) {
            // A visible rename is not yet a durable cancellation while its
            // directory sync is unresolved in this process.
            if (id !in pendingCancellations && cancellation(context, id).baseFile.isFile && value.optString("state") != "retired") {
                value.put("state", "cancelled").remove("uri")
            }
            liveStates[id] = value.optString("state")
        }
        return value
    }

    private fun store(context: Context, id: String, value: JSONObject) {
        val state = value.optString("state")
        if (state == "photo") pendingPhotoPublications.add(id)
        write(record(context, id), value.toString(), if (state == "photo") afterPhotoRename else null)
        pendingPhotoPublications.remove(id)
        synchronized(launchLocks.computeIfAbsent(id) { Any() }) { liveStates[id] = state }
        observers[id]?.forEach { it(state) }
    }

    fun observe(id: String, observer: (String) -> Unit) {
        observers.computeIfAbsent(id) { CopyOnWriteArraySet() }.add(observer)
        liveStates[id]?.let(observer)
    }

    fun unobserve(id: String, observer: (String) -> Unit) {
        observers.computeIfPresent(id) { _, set ->
            set.remove(observer)
            if (set.isEmpty()) null else set
        }
    }

    // Only this short in-memory critical section runs on the main thread.
    // Retirement/cancellation closes the gate before waiting on journal I/O.
    fun suppressLaunch(id: String) {
        synchronized(launchLocks.computeIfAbsent(id) { Any() }) { suppressed.add(id) }
    }

    // The marker is the cancellation decision. It must be durable before the
    // Activity can finish; a restart can then hide an already-published photo.
    // Delivery uses this same gate for snapshots already read in this process.
    fun beginCancellation(id: String): Boolean = synchronized(launchLocks.computeIfAbsent(id) { Any() }) {
        require(valid(id))
        if (id in deliveries || id in cancellations || id in cancellationWrites) return@synchronized false
        pendingCancellations.add(id)
        cancellationWrites.add(id)
        true
    }

    fun completeCancellation(context: Context, id: String) {
        var committed = false
        try {
            beforeCancellationWrite?.invoke()
            val marker = cancellation(context, id)
            try {
                if (!marker.baseFile.isFile) write(marker, "cancelled", afterCancellationRename)
                else syncDirectory(context)
            } catch (failure: Exception) {
                if (!marker.baseFile.isFile) throw failure
                try {
                    beforeCancellationResync?.invoke()
                    syncDirectory(context)
                } catch (_: Exception) { throw failure }
            }
            committed = true
        } finally {
            val gate = launchLocks.computeIfAbsent(id) { Any() }
            synchronized(gate) {
                if (committed) { cancellations.add(id); suppressed.add(id) }
                cancellationWrites.remove(id)
                // A visible marker after a failed directory sync has an unknown
                // durable outcome. Keep delivery blocked until retry resolves it.
                if (committed || !cancellation(context, id).baseFile.isFile) pendingCancellations.remove(id)
                (gate as java.lang.Object).notifyAll()
            }
        }
    }

    fun requestCancellation(context: Context, id: String): Boolean {
        if (!beginCancellation(id)) return false
        completeCancellation(context, id)
        return true
    }

    fun cancellationPending(id: String) = id in pendingCancellations

    fun delivery(id: String, value: Map<String, Any?>): Map<String, Any?> =
        synchronized(launchLocks.computeIfAbsent(id) { Any() }) {
            val gate = launchLocks.getValue(id)
            while (id in pendingCancellations) (gate as java.lang.Object).wait()
            if (id in cancellations) return@synchronized mapOf("state" to "cancelled")
            if (value["state"] == "photo") {
                deliveries.add(id)
                observers[id]?.forEach { it("delivered") }
            }
            value
        }

    fun launchIfStarted(id: String, launch: () -> Unit): Boolean =
        synchronized(launchLocks.computeIfAbsent(id) { Any() }) {
            if (id in suppressed || id in pendingCancellations || id in launchedPickers || liveStates[id] != "started") return@synchronized false
            launch()
            launchedPickers.add(id)
            true
        }

    // A recreated Activity can take over a dispatch that never reached the UI.
    // Only the process that wrote started may do so; after process death the
    // saved ActivityResult state is the sole evidence of an existing launch.
    fun undispatchedSource(context: Context, id: String): String? = if (!valid(id)) null else withRecord(context, id) {
        val value = load(context, id) ?: return@withRecord null
        synchronized(launchLocks.computeIfAbsent(id) { Any() }) {
            if (value.optString("state") == "started" && value.optString("processEpoch") == processEpoch &&
                id !in launchedPickers && id !in suppressed && id !in pendingCancellations) value.optString("source") else null
        }
    }

    fun pickerWasLaunched(id: String) = id in launchedPickers

    fun resultPending(id: String) = id in pendingResults
    fun beginResult(id: String) { pendingResults.add(id) }
    fun endResult(id: String) { pendingResults.remove(id) }
    fun launchSuppressed(id: String) = id in suppressed || id in pendingCancellations

    fun isProcessing(id: String): Boolean = id !in suppressed && liveStates[id] == "processing"

    private fun write(file: AtomicFile, value: String, afterRename: (() -> Unit)? = null) {
        val stream = file.startWrite()
        var finished = false
        try {
            stream.write(value.toByteArray(Charsets.UTF_8))
            stream.fd.sync()
            file.finishWrite(stream)
            finished = true
            afterRename?.invoke()
            check(!File("${file.baseFile}.new").exists())
            val fd = android.system.Os.open(file.baseFile.parentFile!!.path, android.system.OsConstants.O_RDONLY, 0)
            try { android.system.Os.fsync(fd) } finally { android.system.Os.close(fd) }
        } catch (error: Exception) {
            if (!finished) file.failWrite(stream)
            throw error
        }
    }

    private fun ownedGrants(context: Context): JSONObject {
        val file = grants(context)
        if (!file.baseFile.exists() && !File("${file.baseFile}.bak").exists()) return JSONObject()
        return JSONObject(file.readFully().toString(Charsets.UTF_8))
    }

    private fun writeGrants(context: Context, values: JSONObject) = write(grants(context), values.toString())

    // API 26 AtomicFile may leave only the legacy .bak after interruption.
    private fun recordIds(context: Context): Set<String> = dir(context).listFiles().orEmpty()
        .mapNotNull { file ->
            val name = file.name.removeSuffix(".bak")
            if (!name.endsWith(".json")) null else name.removeSuffix(".json").takeIf(::valid)
        }.toSet()

    private fun releaseUnusedGrants(context: Context) = withRecord(context, "owned-grants") {
        val owned = ownedGrants(context)
        if (owned.length() == 0) return@withRecord
        val inUse = mutableSetOf<String>()
        for (id in recordIds(context)) {
            val value = withRecord(context, id) { load(context, id) } ?: continue
            if (value.optString("state") == "processing") {
                value.optString("uri").takeIf { it.isNotEmpty() }?.let(inUse::add)
            }
        }
        val entries = owned.keys().asSequence().toList()
        for (raw in entries) {
            if (raw in inUse || owned.optString(raw) != "owned") continue
            try {
                context.contentResolver.releasePersistableUriPermission(Uri.parse(raw), Intent.FLAG_GRANT_READ_URI_PERMISSION)
            } catch (_: SecurityException) {
                // The grant may already have been revoked.
            }
            owned.remove(raw)
            writeGrants(context, owned)
        }
    }

    private fun sweep(context: Context) {
        val now = System.currentTimeMillis()
        if (now >= lastSweep && now - lastSweep < 15 * 60 * 1000L) return
        if (!sweeping.compareAndSet(false, true)) return
        var retry = false
        try {
            val cutoff = now - RETENTION_MS
            for (id in recordIds(context)) {
                try {
                    val expired = withRecord(context, id) {
                        val value = load(context, id) ?: return@withRecord null
                        val old = value.optLong("issuedAt", Long.MAX_VALUE) < cutoff
                        if (old && value.optString("state") != "retired") {
                            value.put("state", "retired").remove("uri")
                            store(context, id, value)
                        }
                        if (value.optString("state") == "retired") old else null
                    }
                    if (expired != null) {
                        if (!tryCleanup(context, id)) { retry = true; continue }
                        if (expired) withRecord(context, id) {
                            val value = load(context, id)
                            if (value?.optString("state") == "retired" && value.optLong("issuedAt", Long.MAX_VALUE) < cutoff) {
                                val journal = record(context, id)
                                journal.delete()
                                cancellation(context, id).delete()
                                check(!journal.baseFile.exists() && !File("${journal.baseFile}.bak").exists() && !File("${journal.baseFile}.new").exists())
                                syncDirectory(context)
                                liveStates.remove(id)
                                suppressed.remove(id)
                                cancellations.remove(id)
                                deliveries.remove(id)
                                pendingResults.remove(id)
                                launchedPickers.remove(id)
                            }
                        }
                    }
                } catch (_: Exception) { retry = true }
            }
            try { releaseUnusedGrants(context) } catch (_: Exception) { retry = true }
            if (!retry) lastSweep = now
        } finally { sweeping.set(false) }
    }

    fun reserve(context: Context, id: String, source: String, issuedAt: Long): Boolean {
        require(valid(id))
        sweep(context)
        return withRecord(context, id) {
        val now = System.currentTimeMillis()
        require(valid(id) && source in setOf("camera", "gallery"))
        require(issuedAt <= now + 60_000 && now - issuedAt <= LAUNCH_WINDOW_MS)
        if (load(context, id) != null) return@withRecord false
        store(context, id, JSONObject().put("state", "queued").put("source", source).put("issuedAt", issuedAt))
        true
        }
    }

    fun begin(context: Context, id: String): String? = if (!valid(id)) null else withRecord(context, id) {
        if (!valid(id)) return@withRecord null
        val value = load(context, id) ?: return@withRecord null
        if (id in suppressed || value.optString("state") != "queued") return@withRecord null
        value.put("state", "started").put("processEpoch", processEpoch)
        store(context, id, value)
        value.getString("source")
    }

    // An Activity restored with its ActivityResult state can continue the old request.
    fun adoptStarted(context: Context, id: String) = if (!valid(id)) Unit else withRecord(context, id) {
        val value = if (valid(id)) load(context, id) else null
        if (value?.optString("state") == "started") {
            value.put("processEpoch", processEpoch)
            store(context, id, value)
        }
    }

    fun processing(context: Context, id: String, uri: String?): Boolean = if (!valid(id)) false else withRecord(context, id) {
        val value = if (valid(id)) load(context, id) else null
        if (id in suppressed || value?.optString("state") != "started") return@withRecord false
        if (!validInput(context, id, value.optString("source"), uri)) return@withRecord false
        value.put("state", "processing").put("uri", uri).put("processEpoch", processEpoch)
        store(context, id, value)
        // Use the temporary grant. A persistable grant has app-wide ownership,
        // which cannot be established atomically with this private journal.
        true
    }

    private fun validInput(context: Context, id: String, source: String, raw: String?): Boolean {
        if (raw == null) return false
        val uri = Uri.parse(raw)
        return when (source) {
            "gallery" -> uri.scheme == "content" && !uri.authority.isNullOrEmpty()
            "camera" -> raw == Uri.fromFile(camera(context, id)).toString()
            else -> false
        }
    }

    fun copyInput(context: Context, id: String, raw: String): Pair<String, Uri>? {
        if (!valid(id)) return null
        return withRecord(context, id) {
            val value = load(context, id) ?: return@withRecord null
            val source = value.optString("source")
            if (value.optString("state") != "processing" || value.optString("uri") != raw || !validInput(context, id, source, raw)) return@withRecord null
            source to if (source == "camera") Uri.fromFile(camera(context, id)) else Uri.parse(raw)
        }
    }

    fun detail(context: Context, id: String): Pair<String, String?> = if (!valid(id)) "missing" to null else withRecord(context, id) {
        if (!valid(id)) return@withRecord "missing" to null
        val value = load(context, id) ?: return@withRecord "missing" to null
        value.optString("state") to value.optString("uri").takeIf { it.isNotEmpty() }
    }

    // An old process cannot retain its callback; a read can retry its URI.
    fun claimRecovery(context: Context, id: String): String? {
        if (!valid(id)) return null
        val (uri, invalid) = withRecord(context, id) {
            val value = load(context, id)
            if (value?.optString("state") != "processing" || value.optString("processEpoch") == processEpoch) return@withRecord null to false
            val input = value.optString("uri").takeIf { validInput(context, id, value.optString("source"), it) }
            if (input == null) {
                value.put("state", "error").remove("uri")
                store(context, id, value)
            }
            input to (input == null)
        }
        if (invalid) {
            cleanup(context, id)
            try { releaseUnusedGrants(context) } catch (_: Exception) { }
        }
        return uri
    }

    // Call with the writer barrier held, in this order, so a complete marker
    // cannot be observed before its directory is durable.
    private fun publishUnderBarrier(context: Context, id: String): Boolean = withRecord(context, id) {
        val value = load(context, id)
        val photo = image(context, id)
        if (id in suppressed || value?.optString("state") != "processing" || !photo.isFile || photo.length() !in 1..(1536 * 1024L)) {
            return@withRecord false
        }
        value.put("state", "photo").remove("uri")
        beforePhotoStore?.invoke()
        store(context, id, value)
        // Publication is already durable. Cleanup is best effort and retried on read/retirement.
        try { cleanCamera(context, id) } catch (_: Exception) { }
        true
    }

    fun completedCopyExists(context: Context, id: String): Boolean =
        valid(id) && image(context, id).let { it.isFile && it.length() in 1..(1536 * 1024L) }

    fun publishCompletedCopy(context: Context, id: String): Boolean {
        if (!valid(id)) return false
        return tryWriterBarrier(context, id) { publishUnderBarrier(context, id) } ?: false
    }

    // A worker may die after its durable rename but before its reply arrives.
    fun finishCopy(context: Context, id: String) {
        if (!valid(id)) return
        val published = withWriterBarrier(context, id) { publishUnderBarrier(context, id) }
        if (!published && id !in suppressed && detail(context, id).first == "processing") terminal(context, id, "error")
    }

    fun markTerminal(context: Context, id: String, state: String): Boolean {
        require(state in setOf("photo", "cancelled", "error"))
        if (!valid(id)) return false
        if (state == "cancelled") {
            if (id !in cancellations && !requestCancellation(context, id)) return false
        } else suppressLaunch(id)
        return withRecord(context, id) {
            val value = load(context, id)
            val allowed = if (state == "cancelled") setOf("queued", "started", "processing", "error", "photo", "cancelled") else setOf("started", "processing")
            if (value == null || value.optString("state") !in allowed) return@withRecord false
            if (state == "photo") require(image(context, id).isFile && image(context, id).length() in 1..(1536 * 1024L))
            value.put("state", state).remove("uri")
            store(context, id, value)
            true
        }
    }

    fun cleanupTerminal(context: Context, id: String, state: String) {
        if (state == "photo") cleanCamera(context, id) else cleanup(context, id)
        try { releaseUnusedGrants(context) } catch (_: Exception) { }
    }

    fun terminal(context: Context, id: String, state: String) {
        if (markTerminal(context, id, state)) cleanupTerminal(context, id, state)
    }

    fun read(context: Context, id: String): Map<String, Any?> {
        return readForRecovery(context, id).first
    }

    fun readForRecovery(context: Context, id: String): Pair<Map<String, Any?>, String?> {
        require(valid(id))
        sweep(context)
        try {
            publishCompletedCopy(context, id)
        } catch (failure: Exception) {
            // A completed copy is the retryable source of truth if publishing
            // its metadata fails. Do not turn a transient I/O error into loss.
            if (completedCopyExists(context, id) && id !in suppressed) return mapOf("state" to "processing") to null
            throw failure
        }
        return withRecord(context, id) {
        val value = try { load(context, id) } catch (failure: Exception) {
            if (completedCopyExists(context, id) && id !in suppressed) return@withRecord mapOf("state" to "processing") to null
            throw failure
        } ?: return@withRecord mapOf("state" to "missing") to null
        var state = value.getString("state")
        // An ActivityResult callback may still be restored after this read.
        // Keep the request pending until that happens or the user discards it.
        // A crash after reservation but before startActivity must not lock the slot.
        if (state == "queued" && System.currentTimeMillis() - value.optLong("issuedAt") > 30_000L) {
            value.put("state", "error")
            store(context, id, value)
            state = "error"
        }
        if (state == "photo") {
            try { cleanCamera(context, id) } catch (_: Exception) { }
            val file = image(context, id)
            if (!file.isFile || file.length() !in 1..(1536 * 1024L)) return@withRecord mapOf("state" to "error") to null
            val bytes = try {
                beforePhotoRead?.invoke()
                file.readBytes()
            } catch (_: java.io.IOException) {
                return@withRecord mapOf("state" to "processing") to null
            }
            return@withRecord mapOf("state" to state, "photo" to bytes) to null
        }
        var uri: String? = null
        if (state == "processing" && value.optString("processEpoch") != processEpoch) {
            uri = value.optString("uri").takeIf { validInput(context, id, value.optString("source"), it) }
            if (uri == null) {
                value.put("state", "error").remove("uri")
                store(context, id, value)
                state = "error"
            }
        }
        mapOf("state" to state) to uri
        }
    }

    fun retire(context: Context, id: String) {
        require(valid(id))
        suppressLaunch(id)
        sweep(context)
        withRecord(context, id) {
            val value = try { load(context, id) } catch (_: Exception) { null }
                ?: JSONObject().put("issuedAt", System.currentTimeMillis())
            value.put("state", "retired").remove("uri")
            store(context, id, value)
        }
        val gate = launchLocks.computeIfAbsent(id) { Any() }
        synchronized(gate) {
            cancellations.add(id)
            pendingCancellations.remove(id)
            (gate as java.lang.Object).notifyAll()
        }
        cleanup(context, id)
        try { releaseUnusedGrants(context) } catch (_: Exception) { }
    }

    private fun cleanup(context: Context, id: String) {
        withWriterBarrier(context, id) { cleanupFiles(context, id) }
    }

    private fun cleanupFiles(context: Context, id: String) {
        deleteFile(image(context, id))
        deleteFile(File(dir(context), "$id.input"))
        deleteFile(File(dir(context), "$id.pending"))
        cleanCamera(context, id)
    }
}
