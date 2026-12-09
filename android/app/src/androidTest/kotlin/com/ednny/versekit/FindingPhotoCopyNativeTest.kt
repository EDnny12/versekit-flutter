package com.ednny.versekit

import android.graphics.Bitmap
import android.net.Uri
import android.test.InstrumentationTestCase
import java.io.File
import java.util.UUID
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

@Suppress("DEPRECATION")
class FindingPhotoCopyNativeTest : InstrumentationTestCase() {

    fun testCopyCallbackKeepsActivityOpenForUncertainCancellationRetry() {
        val context = instrumentation.targetContext
        val uri = Uri.parse("content://com.ednny.versekit.test.blocking/photo")
        val id = UUID.randomUUID().toString()
        val before = context.contentResolver.call(uri, "count", null, null)!!.getInt("opens")
        processing(id, uri)
        val callback = CountDownLatch(1)
        var activity: android.app.Activity? = null
        try {
            activity = instrumentation.startActivitySync(android.content.Intent(context, FindingPhotoActivity::class.java)
                .putExtra("requestId", id).addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK))
            val deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(10)
            while (context.contentResolver.call(uri, "count", null, null)!!.getInt("opens") <= before && System.nanoTime() < deadline) Thread.sleep(25)
            assertTrue("copy must be blocked in the synthetic provider", context.contentResolver.call(uri, "count", null, null)!!.getInt("opens") > before)
            instrumentation.runOnMainSync { FindingPhotoCopyClient.startFinalized(context, id, uri) { callback.countDown() } }
            FindingPhotoJournal.afterCancellationRename = { throw java.io.IOException("synthetic sync failure") }
            FindingPhotoJournal.beforeCancellationResync = { throw java.io.IOException("synthetic retry failure") }
            val cancel = FindingPhotoActivity::class.java.getDeclaredMethod("finishWith", String::class.java).apply { isAccessible = true }
            instrumentation.runOnMainSync { cancel.invoke(activity, "cancelled") }
            val failedDeadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(10)
            val cancelledField = FindingPhotoActivity::class.java.getDeclaredField("cancelled").apply { isAccessible = true }
            var cancelling = true
            while (System.nanoTime() < failedDeadline) {
                instrumentation.runOnMainSync { cancelling = cancelledField.getBoolean(activity) }
                if (FindingPhotoJournal.cancellationPending(id) && !cancelling) break
                Thread.sleep(25)
            }
            assertTrue(FindingPhotoJournal.cancellationPending(id))
            assertFalse("failed cancellation must expose the retry UI", cancelling)
            instrumentation.runOnMainSync { FindingPhotoCopyClient.cancel(id) }
            assertTrue("copy callback must run", callback.await(15, TimeUnit.SECONDS))
            instrumentation.waitForIdleSync()
            instrumentation.runOnMainSync { assertFalse("retry UI must remain open", activity!!.isFinishing) }
            FindingPhotoJournal.afterCancellationRename = null
            FindingPhotoJournal.beforeCancellationResync = null
            instrumentation.runOnMainSync { cancel.invoke(activity, "cancelled") }
            val retryDeadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(10)
            while (FindingPhotoJournal.cancellationPending(id) && System.nanoTime() < retryDeadline) Thread.sleep(25)
            assertFalse(FindingPhotoJournal.cancellationPending(id))
            assertEquals("cancelled", FindingPhotoJournal.read(context, id)["state"])
        } finally {
            FindingPhotoJournal.afterCancellationRename = null
            FindingPhotoJournal.beforeCancellationResync = null
            if (FindingPhotoJournal.cancellationPending(id) && FindingPhotoJournal.beginCancellation(id)) FindingPhotoJournal.completeCancellation(context, id)
            instrumentation.runOnMainSync { FindingPhotoCopyClient.cancel(id); activity?.finish() }
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testUncertainCancellationReadRecreateAndRetry() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        val application = context.applicationContext as android.app.Application
        val recreated = CountDownLatch(1)
        var original: android.app.Activity? = null
        var replacement: android.app.Activity? = null
        val callbacks = object : android.app.Application.ActivityLifecycleCallbacks {
            override fun onActivityCreated(activity: android.app.Activity, state: android.os.Bundle?) {
                if (activity is FindingPhotoActivity && original != null && activity !== original) {
                    replacement = activity
                    recreated.countDown()
                }
            }
            override fun onActivityStarted(activity: android.app.Activity) {}
            override fun onActivityResumed(activity: android.app.Activity) {}
            override fun onActivityPaused(activity: android.app.Activity) {}
            override fun onActivityStopped(activity: android.app.Activity) {}
            override fun onActivitySaveInstanceState(activity: android.app.Activity, state: android.os.Bundle) {}
            override fun onActivityDestroyed(activity: android.app.Activity) {}
        }
        application.registerActivityLifecycleCallbacks(callbacks)
        try {
            assertTrue(FindingPhotoJournal.reserve(context, id, "gallery", System.currentTimeMillis()))
            assertTrue(FindingPhotoJournal.beginCancellation(id))
            FindingPhotoJournal.afterCancellationRename = { throw java.io.IOException("synthetic sync failure") }
            FindingPhotoJournal.beforeCancellationResync = { throw java.io.IOException("synthetic retry failure") }
            try { FindingPhotoJournal.completeCancellation(context, id); fail("expected failure") } catch (_: java.io.IOException) { }
            assertEquals("queued", FindingPhotoJournal.read(context, id)["state"])
            original = instrumentation.startActivitySync(android.content.Intent(context, FindingPhotoActivity::class.java)
                .putExtra("requestId", id).addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK))
            instrumentation.runOnMainSync { original!!.recreate() }
            assertTrue(recreated.await(10, TimeUnit.SECONDS))
            instrumentation.waitForIdleSync()
            instrumentation.runOnMainSync { assertFalse("retry activity closed", replacement!!.isFinishing) }
            FindingPhotoJournal.afterCancellationRename = null
            FindingPhotoJournal.beforeCancellationResync = null
            instrumentation.runOnMainSync {
                FindingPhotoActivity::class.java.getDeclaredMethod("finishWith", String::class.java)
                    .apply { isAccessible = true }.invoke(replacement, "cancelled")
            }
            val deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(10)
            while (FindingPhotoJournal.cancellationPending(id) && System.nanoTime() < deadline) Thread.sleep(25)
            assertFalse(FindingPhotoJournal.cancellationPending(id))
            assertEquals("cancelled", FindingPhotoJournal.read(context, id)["state"])
        } finally {
            FindingPhotoJournal.afterCancellationRename = null
            FindingPhotoJournal.beforeCancellationResync = null
            application.unregisterActivityLifecycleCallbacks(callbacks)
            instrumentation.runOnMainSync { replacement?.finish(); original?.finish() }
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testCompletedCopyPublicationFailureKeepsReadRetryable() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        processing(id, Uri.parse("content://synthetic/photo"))
        val bytes = byteArrayOf(1, 2, 3)
        try {
            FindingPhotoJournal.image(context, id).writeBytes(bytes)
            FindingPhotoJournal.beforePhotoStore = { throw java.io.IOException("synthetic metadata failure") }
            assertEquals("processing", FindingPhotoJournal.read(context, id)["state"])
            assertTrue(FindingPhotoJournal.image(context, id).readBytes().contentEquals(bytes))
            FindingPhotoJournal.beforePhotoStore = null
            val result = FindingPhotoJournal.read(context, id)
            assertEquals("photo", result["state"])
            assertTrue((result["photo"] as ByteArray).contentEquals(bytes))
        } finally {
            FindingPhotoJournal.beforePhotoStore = null
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testPhotoRenameAndReadFailuresRemainRetryable() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        processing(id, Uri.parse("content://synthetic/photo"))
        val bytes = byteArrayOf(1, 2, 3)
        try {
            FindingPhotoJournal.image(context, id).writeBytes(bytes)
            FindingPhotoJournal.afterPhotoRename = { throw java.io.IOException("synthetic sync failure") }
            FindingPhotoJournal.beforePhotoResync = { throw java.io.IOException("synthetic retry failure") }
            assertEquals("processing", FindingPhotoJournal.read(context, id)["state"])
            assertEquals("processing", FindingPhotoJournal.read(context, id)["state"])
            FindingPhotoJournal.afterPhotoRename = null
            FindingPhotoJournal.beforePhotoResync = null
            FindingPhotoJournal.beforePhotoRead = { throw java.io.IOException("synthetic read failure") }
            assertEquals("processing", FindingPhotoJournal.read(context, id)["state"])
            FindingPhotoJournal.beforePhotoRead = null
            val result = FindingPhotoJournal.read(context, id)
            assertEquals("photo", result["state"])
            assertTrue((result["photo"] as ByteArray).contentEquals(bytes))
        } finally {
            FindingPhotoJournal.afterPhotoRename = null
            FindingPhotoJournal.beforePhotoResync = null
            FindingPhotoJournal.beforePhotoRead = null
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testCopyClientPublicationFailureRetainsCompletedPhoto() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        val camera = FindingPhotoJournal.camera(context, id)
        val uri = Uri.fromFile(camera)
        val done = CountDownLatch(1)
        try {
            assertTrue(camera.parentFile!!.isDirectory || camera.parentFile!!.mkdirs())
            val bitmap = Bitmap.createBitmap(2, 2, Bitmap.Config.ARGB_8888)
            camera.outputStream().use { assertTrue(bitmap.compress(Bitmap.CompressFormat.JPEG, 90, it)) }
            bitmap.recycle()
            assertTrue(FindingPhotoJournal.reserve(context, id, "camera", System.currentTimeMillis()))
            assertEquals("camera", FindingPhotoJournal.begin(context, id))
            assertTrue(FindingPhotoJournal.processing(context, id, uri.toString()))
            FindingPhotoJournal.beforePhotoStore = { throw java.io.IOException("synthetic metadata failure") }
            instrumentation.runOnMainSync { FindingPhotoCopyClient.startFinalized(context, id, uri) { done.countDown() } }
            assertTrue(done.await(30, TimeUnit.SECONDS))
            assertTrue(FindingPhotoJournal.completedCopyExists(context, id))
            assertEquals("processing", FindingPhotoJournal.read(context, id)["state"])
            FindingPhotoJournal.beforePhotoStore = null
            assertEquals("photo", FindingPhotoJournal.read(context, id)["state"])
        } finally {
            FindingPhotoJournal.beforePhotoStore = null
            instrumentation.runOnMainSync { FindingPhotoCopyClient.cancel(id) }
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testSharedCopyHasSingleTerminalTransition() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        val camera = FindingPhotoJournal.camera(context, id)
        val uri = Uri.fromFile(camera)
        val done = CountDownLatch(2)
        val terminalCount = java.util.concurrent.atomic.AtomicInteger()
        val observer: (String) -> Unit = { if (it == "photo") terminalCount.incrementAndGet() }
        val results = java.util.Collections.synchronizedList(mutableListOf<Boolean>())
        try {
            assertTrue(camera.parentFile!!.isDirectory || camera.parentFile!!.mkdirs())
            val bitmap = Bitmap.createBitmap(2, 2, Bitmap.Config.ARGB_8888)
            camera.outputStream().use { assertTrue(bitmap.compress(Bitmap.CompressFormat.JPEG, 90, it)) }
            bitmap.recycle()
            assertTrue(FindingPhotoJournal.reserve(context, id, "camera", System.currentTimeMillis()))
            assertEquals("camera", FindingPhotoJournal.begin(context, id))
            assertTrue(FindingPhotoJournal.processing(context, id, uri.toString()))
            FindingPhotoJournal.observe(id, observer)
            instrumentation.runOnMainSync {
                repeat(2) { FindingPhotoCopyClient.startFinalized(context, id, uri) { ok -> results.add(ok); done.countDown() } }
            }
            assertTrue(done.await(30, TimeUnit.SECONDS))
            assertEquals(listOf(true, true), results.toList())
            assertEquals(1, terminalCount.get())
            assertEquals("photo", FindingPhotoJournal.read(context, id)["state"])
        } finally {
            FindingPhotoJournal.unobserve(id, observer)
            instrumentation.runOnMainSync { FindingPhotoCopyClient.cancel(id) }
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testPublishedPhotoSurvivesCameraCleanupFailure() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        val camera = FindingPhotoJournal.camera(context, id)
        processing(id, Uri.parse("content://synthetic/photo"))
        try {
            assertTrue(camera.mkdirs())
            val obstruction = File(camera, "obstruction")
            obstruction.writeText("synthetic")
            FindingPhotoJournal.image(context, id).writeBytes(byteArrayOf(1, 2, 3))
            FindingPhotoJournal.finishCopy(context, id)
            assertEquals("photo", FindingPhotoJournal.read(context, id)["state"])
            assertTrue(obstruction.delete())
            assertEquals("photo", FindingPhotoJournal.read(context, id)["state"])
            assertFalse(camera.exists())
        } finally {
            camera.listFiles()?.forEach { it.delete() }
            camera.delete()
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testPendingCancellationKeepsMainResponsiveAndOrdersDelivery() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        val entered = CountDownLatch(1)
        val release = CountDownLatch(1)
        val cancelled = CountDownLatch(1)
        val delivered = CountDownLatch(1)
        var result: Map<String, Any?>? = null
        FindingPhotoJournal.beforeCancellationWrite = { entered.countDown(); check(release.await(10, TimeUnit.SECONDS)) }
        try {
            assertTrue(FindingPhotoJournal.reserve(context, id, "gallery", System.currentTimeMillis()))
            instrumentation.runOnMainSync { assertTrue(FindingPhotoJournal.beginCancellation(id)) }
            Thread { try { FindingPhotoJournal.completeCancellation(context, id) } finally { cancelled.countDown() } }.start()
            assertTrue(entered.await(5, TimeUnit.SECONDS))
            Thread {
                result = FindingPhotoJournal.delivery(id, mapOf("state" to "photo"))
                delivered.countDown()
            }.start()
            assertFalse(delivered.await(300, TimeUnit.MILLISECONDS))
            val main = CountDownLatch(1)
            android.os.Handler(android.os.Looper.getMainLooper()).post { main.countDown() }
            assertTrue("main thread must not wait for durable I/O", main.await(2, TimeUnit.SECONDS))
            release.countDown()
            assertTrue(cancelled.await(5, TimeUnit.SECONDS))
            assertTrue(delivered.await(5, TimeUnit.SECONDS))
            assertEquals("cancelled", result?.get("state"))
        } finally {
            release.countDown()
            cancelled.await(5, TimeUnit.SECONDS)
            FindingPhotoJournal.beforeCancellationWrite = null
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testFailedCancellationUnblocksDeliveryWithoutClearingRetirementGate() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        assertTrue(FindingPhotoJournal.reserve(context, id, "gallery", System.currentTimeMillis()))
        try {
            assertTrue(FindingPhotoJournal.beginCancellation(id))
            FindingPhotoJournal.suppressLaunch(id)
            FindingPhotoJournal.beforeCancellationWrite = { throw java.io.IOException("synthetic failure") }
            try {
                FindingPhotoJournal.completeCancellation(context, id)
                fail("cancellation must report write failure")
            } catch (_: java.io.IOException) { }
            assertFalse(FindingPhotoJournal.cancellationPending(id))
            assertTrue(FindingPhotoJournal.launchSuppressed(id))
            assertEquals("photo", FindingPhotoJournal.delivery(id, mapOf("state" to "photo"))["state"])
        } finally {
            FindingPhotoJournal.beforeCancellationWrite = null
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testCancellationAfterRenameRemainsPendingUntilDirectorySyncRetry() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        val delivered = CountDownLatch(1)
        var result: Map<String, Any?>? = null
        assertTrue(FindingPhotoJournal.reserve(context, id, "gallery", System.currentTimeMillis()))
        try {
            assertTrue(FindingPhotoJournal.beginCancellation(id))
            FindingPhotoJournal.afterCancellationRename = { throw java.io.IOException("synthetic directory sync failure") }
            FindingPhotoJournal.beforeCancellationResync = { throw java.io.IOException("synthetic retry failure") }
            try {
                FindingPhotoJournal.completeCancellation(context, id)
                fail("uncertain cancellation must report failure")
            } catch (_: java.io.IOException) { }
            assertTrue(FindingPhotoJournal.cancellationPending(id))
            Thread {
                result = FindingPhotoJournal.delivery(id, mapOf("state" to "photo"))
                delivered.countDown()
            }.start()
            assertFalse(delivered.await(300, TimeUnit.MILLISECONDS))
            FindingPhotoJournal.afterCancellationRename = null
            FindingPhotoJournal.beforeCancellationResync = null
            assertTrue(FindingPhotoJournal.beginCancellation(id))
            FindingPhotoJournal.completeCancellation(context, id)
            assertTrue(delivered.await(5, TimeUnit.SECONDS))
            assertEquals("cancelled", result?.get("state"))
            assertEquals("cancelled", FindingPhotoJournal.read(context, id)["state"])
        } finally {
            FindingPhotoJournal.afterCancellationRename = null
            FindingPhotoJournal.beforeCancellationResync = null
            if (FindingPhotoJournal.cancellationPending(id) && FindingPhotoJournal.beginCancellation(id)) {
                FindingPhotoJournal.completeCancellation(context, id)
            }
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testRetirementResolvesUncertainCancellation() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        val delivered = CountDownLatch(1)
        var result: Map<String, Any?>? = null
        assertTrue(FindingPhotoJournal.reserve(context, id, "gallery", System.currentTimeMillis()))
        try {
            assertTrue(FindingPhotoJournal.beginCancellation(id))
            FindingPhotoJournal.afterCancellationRename = { throw java.io.IOException("synthetic failure") }
            FindingPhotoJournal.beforeCancellationResync = { throw java.io.IOException("synthetic retry failure") }
            try { FindingPhotoJournal.completeCancellation(context, id) } catch (_: java.io.IOException) { }
            assertTrue(FindingPhotoJournal.cancellationPending(id))
            Thread {
                result = FindingPhotoJournal.delivery(id, mapOf("state" to "photo"))
                delivered.countDown()
            }.start()
            assertFalse(delivered.await(300, TimeUnit.MILLISECONDS))
            FindingPhotoJournal.retire(context, id)
            assertTrue(delivered.await(5, TimeUnit.SECONDS))
            assertEquals("cancelled", result?.get("state"))
        } finally {
            FindingPhotoJournal.afterCancellationRename = null
            FindingPhotoJournal.beforeCancellationResync = null
            FindingPhotoJournal.retire(context, id)
        }
    }

    private fun processing(id: String, uri: Uri) {
        val context = instrumentation.targetContext
        assertTrue(FindingPhotoJournal.reserve(context, id, "gallery", System.currentTimeMillis()))
        assertEquals("gallery", FindingPhotoJournal.begin(context, id))
        assertTrue(FindingPhotoJournal.processing(context, id, uri.toString()))
    }

    fun testQueuedCancellationPreventsBegin() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        try {
            assertTrue(FindingPhotoJournal.reserve(context, id, "gallery", System.currentTimeMillis()))
            FindingPhotoJournal.terminal(context, id, "cancelled")
            assertNull(FindingPhotoJournal.begin(context, id))
            assertEquals("cancelled", FindingPhotoJournal.read(context, id)["state"])
        } finally { FindingPhotoJournal.retire(context, id) }
    }

    fun testLegacyTruncatedFirstWriteBecomesErrorTombstone() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        val file = File(context.noBackupFilesDir, "finding-photo/$id.json")
        file.parentFile!!.mkdirs()
        file.writeText("{\"state\":\"que")
        try {
            assertEquals("error", FindingPhotoJournal.read(context, id)["state"])
            assertFalse(FindingPhotoJournal.reserve(context, id, "gallery", System.currentTimeMillis()))
            val next = UUID.randomUUID().toString()
            try { assertTrue(FindingPhotoJournal.reserve(context, next, "gallery", System.currentTimeMillis())) }
            finally { FindingPhotoJournal.retire(context, next) }
        } finally { FindingPhotoJournal.retire(context, id) }
    }

    fun testCancellationBeforeOldCallbackCannotPublish() {
        val context = instrumentation.targetContext
        val uri = Uri.parse("content://com.ednny.versekit.test.blocking/photo")
        val id = UUID.randomUUID().toString()
        processing(id, uri)
        val called = CountDownLatch(1)
        instrumentation.runOnMainSync {
            FindingPhotoCopyClient.start(context, id, uri) {
                Thread {
                    FindingPhotoJournal.finishCopy(context, id)
                    called.countDown()
                }.start()
            }
        }
        try {
            assertTrue(FindingPhotoJournal.markTerminal(context, id, "cancelled"))
            instrumentation.runOnMainSync { FindingPhotoCopyClient.cancel(id) }
            assertTrue(called.await(15, TimeUnit.SECONDS))
            FindingPhotoJournal.cleanupTerminal(context, id, "cancelled")
            assertEquals("cancelled", FindingPhotoJournal.read(context, id)["state"])
            val root = File(context.noBackupFilesDir, "finding-photo")
            for (suffix in listOf("png", "input", "pending")) assertFalse(File(root, "$id.$suffix").exists())
        } finally { FindingPhotoJournal.retire(context, id) }
    }

    fun testRecreatedActivityCancelsOldCopyCallback() {
        val context = instrumentation.targetContext
        val uri = Uri.parse("content://com.ednny.versekit.test.blocking/photo")
        val id = UUID.randomUUID().toString()
        val before = context.contentResolver.call(uri, "count", null, null)!!.getInt("opens")
        processing(id, uri)
        val intent = android.content.Intent(context, FindingPhotoActivity::class.java)
            .putExtra("requestId", id).addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
        val original = instrumentation.startActivitySync(intent)
        val monitor = instrumentation.addMonitor(FindingPhotoActivity::class.java.name, null, false)
        var recreated: android.app.Activity? = null
        try {
            val deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(15)
            while (context.contentResolver.call(uri, "count", null, null)!!.getInt("opens") <= before && System.nanoTime() < deadline) Thread.sleep(50)
            assertTrue(context.contentResolver.call(uri, "count", null, null)!!.getInt("opens") > before)
            instrumentation.runOnMainSync { original.recreate() }
            recreated = instrumentation.waitForMonitorWithTimeout(monitor, 15000)
            assertNotNull(recreated)
            instrumentation.waitForIdleSync()
            fun button(view: android.view.View): android.widget.Button? {
                if (view is android.widget.Button) return view
                if (view is android.view.ViewGroup) for (i in 0 until view.childCount) button(view.getChildAt(i))?.let { return it }
                return null
            }
            val cancel = button(recreated!!.window.decorView)!!
            instrumentation.runOnMainSync { cancel.performClick() }
            val end = System.nanoTime() + TimeUnit.SECONDS.toNanos(20)
            while (FindingPhotoJournal.detail(context, id).first != "cancelled" && System.nanoTime() < end) Thread.sleep(50)
            assertEquals("cancelled", FindingPhotoJournal.detail(context, id).first)
            while (!recreated!!.isFinishing && System.nanoTime() < end) Thread.sleep(50)
            assertTrue(recreated!!.isFinishing)
            assertEquals("cancelled", FindingPhotoJournal.read(context, id)["state"])
            val root = File(context.noBackupFilesDir, "finding-photo")
            val cleanupDeadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(15)
            while (listOf("png", "input", "pending").any { File(root, "$id.$it").exists() } &&
                System.nanoTime() < cleanupDeadline) Thread.sleep(50)
            for (suffix in listOf("png", "input", "pending")) assertFalse(File(root, "$id.$suffix").exists())
        } finally {
            instrumentation.removeMonitor(monitor)
            instrumentation.runOnMainSync { recreated?.finish(); original.finish() }
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testEarlyReadPreservesRestorableOwnerAndAllowsCancellationAndRetry() {
        val context = instrumentation.targetContext
        for (adopt in listOf(false, true)) {
            val id = UUID.randomUUID().toString()
            try {
                assertTrue(FindingPhotoJournal.reserve(context, id, "gallery", System.currentTimeMillis()))
                assertEquals("gallery", FindingPhotoJournal.begin(context, id))
                val record = File(context.noBackupFilesDir, "finding-photo/$id.json")
                val json = org.json.JSONObject(record.readText()).put("processEpoch", "dead-process")
                record.writeText(json.toString())
                assertEquals("started", FindingPhotoJournal.read(context, id)["state"])
                if (adopt) {
                    FindingPhotoJournal.adoptStarted(context, id)
                    assertTrue(FindingPhotoJournal.processing(context, id, "content://synthetic/photo"))
                } else {
                    assertTrue(FindingPhotoJournal.markTerminal(context, id, "cancelled"))
                    assertEquals("cancelled", FindingPhotoJournal.read(context, id)["state"])
                    val retry = UUID.randomUUID().toString()
                    try {
                        assertTrue(FindingPhotoJournal.reserve(context, retry, "gallery", System.currentTimeMillis()))
                        assertEquals("gallery", FindingPhotoJournal.begin(context, retry))
                    } finally { FindingPhotoJournal.retire(context, retry) }
                }
            } finally {
                FindingPhotoJournal.retire(context, id)
            }
        }
    }

    fun testCancellationBetweenReadAndDeliveryHidesPublishedBytes() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        processing(id, Uri.parse("content://synthetic/photo"))
        try {
            FindingPhotoJournal.image(context, id).writeBytes(byteArrayOf(1, 2, 3))
            FindingPhotoJournal.finishCopy(context, id)
            val snapshot = FindingPhotoJournal.read(context, id)
            assertEquals("photo", snapshot["state"])
            assertTrue(FindingPhotoJournal.requestCancellation(instrumentation.targetContext, id))
            assertEquals("cancelled", FindingPhotoJournal.delivery(id, snapshot)["state"])
            assertTrue(FindingPhotoJournal.markTerminal(context, id, "cancelled"))
            assertEquals("cancelled", FindingPhotoJournal.read(context, id)["state"])
        } finally { FindingPhotoJournal.retire(context, id) }
    }

    fun testCancellationMarkerSurvivesBeforeJournalTransition() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        processing(id, Uri.parse("content://synthetic/photo"))
        try {
            FindingPhotoJournal.image(context, id).writeBytes(byteArrayOf(1, 2, 3))
            FindingPhotoJournal.finishCopy(context, id)
            assertTrue(FindingPhotoJournal.requestCancellation(context, id))
            val journal = File(context.noBackupFilesDir, "finding-photo/$id.json")
            assertEquals("photo", org.json.JSONObject(journal.readText()).getString("state"))
            assertEquals("cancelled", FindingPhotoJournal.read(context, id)["state"])
        } finally { FindingPhotoJournal.retire(context, id) }
    }

    fun testFailedCancellationMarkerDoesNotClaimSuccess() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        processing(id, Uri.parse("content://synthetic/photo"))
        val marker = File(context.noBackupFilesDir, "finding-photo/$id.cancel.new")
        try {
            assertTrue(marker.mkdir())
            try {
                FindingPhotoJournal.requestCancellation(context, id)
                fail("writing a marker over a directory must fail")
            } catch (_: Exception) { }
            assertEquals("processing", FindingPhotoJournal.detail(context, id).first)
        } finally {
            marker.delete()
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testDeliveryBeforeCancellationWins() {
        val id = UUID.randomUUID().toString()
        val snapshot = mapOf<String, Any?>("state" to "photo", "photo" to byteArrayOf(1))
        assertEquals("photo", FindingPhotoJournal.delivery(id, snapshot)["state"])
        assertFalse(FindingPhotoJournal.requestCancellation(instrumentation.targetContext, id))
        FindingPhotoJournal.retire(instrumentation.targetContext, id)
    }
    fun testCancelBlockedCopyAllowsLaterSelection() {
        val context = instrumentation.targetContext
        val uri = Uri.parse("content://com.ednny.versekit.test.blocking/photo")
        val count = context.contentResolver.call(uri, "count", null, null)!!.getInt("opens")
        val id = UUID.randomUUID().toString()
        processing(id, uri)
        val oldCallback = CountDownLatch(1)
        var oldResult: Boolean? = null
        instrumentation.runOnMainSync { FindingPhotoCopyClient.start(context, id, uri) { oldResult = it; oldCallback.countDown() } }
        val deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(10)
        var opened = false
        while (System.nanoTime() < deadline && !opened) {
            opened = context.contentResolver.call(uri, "count", null, null)!!.getInt("opens") > count
            if (!opened) Thread.sleep(50)
        }
        assertTrue("the blocked copy must reach the provider", opened)
        instrumentation.runOnMainSync { FindingPhotoCopyClient.cancel(id) }
        assertTrue("cancelled copy must release waiting callers", oldCallback.await(1, TimeUnit.SECONDS))
        assertEquals(false, oldResult)

        val image = File(context.cacheDir, "synthetic-cancel-test.png")
        val bitmap = Bitmap.createBitmap(2, 2, Bitmap.Config.ARGB_8888)
        try {
            image.outputStream().use { assertTrue(bitmap.compress(Bitmap.CompressFormat.PNG, 100, it)) }
            val retryDeadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(15)
            var success = false
            while (!success && System.nanoTime() < retryDeadline) {
                val nextId = UUID.randomUUID().toString()
                processing(nextId, Uri.parse("content://com.ednny.versekit.test.blocking/image"))
                val done = CountDownLatch(1)
                var accepted = false
                instrumentation.runOnMainSync {
                    FindingPhotoCopyClient.start(context, nextId, Uri.parse("content://com.ednny.versekit.test.blocking/image")) { accepted = it; done.countDown() }
                }
                assertTrue(done.await(10, TimeUnit.SECONDS))
                success = accepted
                FindingPhotoJournal.retire(context, nextId)
                if (!success) Thread.sleep(100)
            }
            assertTrue("a new copy must eventually succeed after cancellation", success)
        } finally {
            bitmap.recycle()
            image.delete()
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testBlockedProviderTimesOutAndNextCopyCompletes() {
        val context = instrumentation.targetContext
        val blockedUri = Uri.parse("content://com.ednny.versekit.test.blocking/photo")
        val id = UUID.randomUUID().toString()
        processing(id, blockedUri)
        val before = context.contentResolver.call(blockedUri, "count", null, null)!!.getInt("opens")
        val finished = CountDownLatch(1)
        var blockedResult: Boolean? = null
        instrumentation.runOnMainSync {
            FindingPhotoCopyClient.start(context, id, blockedUri) { blockedResult = it; finished.countDown() }
        }
        val deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(10)
        var opened = false
        while (System.nanoTime() < deadline && !opened && finished.count > 0) {
            opened = context.contentResolver.call(blockedUri, "count", null, null)!!.getInt("opens") > before
            if (!opened) Thread.sleep(50)
        }
        assertTrue("the synthetic provider must have opened the pipe", opened)
        assertFalse("the open pipe must hold the copy until the watchdog", finished.await(1, TimeUnit.SECONDS))
        assertTrue("blocked copy must finish after watchdog", finished.await(45, TimeUnit.SECONDS))
        assertEquals(false, blockedResult)

        val image = File(context.cacheDir, "synthetic-copy-test.png")
        val bitmap = Bitmap.createBitmap(2, 2, Bitmap.Config.ARGB_8888)
        try {
            image.outputStream().use { assertTrue(bitmap.compress(Bitmap.CompressFormat.PNG, 100, it)) }
            val nextId = UUID.randomUUID().toString()
            processing(nextId, Uri.parse("content://com.ednny.versekit.test.blocking/image"))
            val next = CountDownLatch(1)
            var nextResult: Boolean? = null
            instrumentation.runOnMainSync {
                FindingPhotoCopyClient.start(context, nextId, Uri.parse("content://com.ednny.versekit.test.blocking/image")) { nextResult = it; next.countDown() }
            }
            assertTrue("a later copy must complete", next.await(45, TimeUnit.SECONDS))
            assertEquals(true, nextResult)
            FindingPhotoJournal.retire(context, nextId)
        } finally {
            bitmap.recycle()
            image.delete()
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testRetirementWaitsForWriterAndCleansAfterCancellation() {
        val context = instrumentation.targetContext
        val uri = Uri.parse("content://com.ednny.versekit.test.blocking/photo")
        val id = UUID.randomUUID().toString()
        processing(id, uri)
        val before = context.contentResolver.call(uri, "count", null, null)!!.getInt("opens")
        instrumentation.runOnMainSync { FindingPhotoCopyClient.start(context, id, uri) {} }
        val deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(10)
        while (context.contentResolver.call(uri, "count", null, null)!!.getInt("opens") == before && System.nanoTime() < deadline) Thread.sleep(50)
        assertTrue(context.contentResolver.call(uri, "count", null, null)!!.getInt("opens") > before)
        val done = CountDownLatch(1)
        Thread { FindingPhotoJournal.retire(context, id); done.countDown() }.start()
        assertFalse("retirement must wait for the live writer", done.await(1, TimeUnit.SECONDS))
        instrumentation.runOnMainSync { FindingPhotoCopyClient.cancel(id) }
        assertTrue(done.await(10, TimeUnit.SECONDS))
        for (suffix in listOf("input", "pending", "png")) assertFalse(File(context.noBackupFilesDir, "finding-photo/$id.$suffix").exists())
        assertEquals("retired", FindingPhotoJournal.read(context, id)["state"])
        FindingPhotoJournal.retire(context, id)
    }

    fun testOrphanDoesNotPublishPartialAndCanRetry() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        val uri = Uri.parse("content://synthetic/unavailable")
        processing(id, uri)
        val root = File(context.noBackupFilesDir, "finding-photo")
        val record = File(root, "$id.json")
        record.writeText(org.json.JSONObject(record.readText()).put("processEpoch", "dead-process").toString())
        File(root, "$id.pending").writeBytes(byteArrayOf(1, 2, 3))
        assertEquals("processing", FindingPhotoJournal.read(context, id)["state"])
        assertEquals(uri.toString(), FindingPhotoJournal.claimRecovery(context, id))
        assertEquals(uri.toString(), FindingPhotoJournal.claimRecovery(context, id))
        FindingPhotoJournal.terminal(context, id, "error")
        assertEquals("error", FindingPhotoJournal.read(context, id)["state"])
        assertFalse(File(root, "$id.pending").exists())
        FindingPhotoJournal.retire(context, id)
    }

    fun testCompletedMarkerSurvivesDeadOwner() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        processing(id, Uri.parse("content://synthetic/photo"))
        val root = File(context.noBackupFilesDir, "finding-photo")
        val record = File(root, "$id.json")
        record.writeText(org.json.JSONObject(record.readText()).put("processEpoch", "dead-process").toString())
        File(root, "$id.png").writeBytes(byteArrayOf(1, 2, 3))
        FindingPhotoJournal.finishCopy(context, id)
        assertEquals("photo", FindingPhotoJournal.read(context, id)["state"])
        assertNull(FindingPhotoJournal.claimRecovery(context, id))
        FindingPhotoJournal.retire(context, id)
    }

    fun testOrphanRetryCopiesSyntheticImageAndUnavailableUriFails() {
        val context = instrumentation.targetContext
        val source = File(context.cacheDir, "synthetic-orphan.png")
        val bitmap = Bitmap.createBitmap(2, 2, Bitmap.Config.ARGB_8888)
        try {
            source.outputStream().use { assertTrue(bitmap.compress(Bitmap.CompressFormat.PNG, 100, it)) }
            for (available in listOf(true, false)) {
                val id = UUID.randomUUID().toString()
                val uri = if (available) Uri.parse("content://com.ednny.versekit.test.blocking/image") else Uri.parse("content://synthetic.unavailable/photo")
                processing(id, uri)
                val record = File(context.noBackupFilesDir, "finding-photo/$id.json")
                record.writeText(org.json.JSONObject(record.readText()).put("processEpoch", "dead-process").toString())
                val pending = File(context.noBackupFilesDir, "finding-photo/$id.pending")
                pending.writeBytes(byteArrayOf(1, 2, 3))
                val recovered = FindingPhotoJournal.claimRecovery(context, id)
                assertEquals(uri.toString(), recovered)
                val finished = CountDownLatch(1)
                var success = false
                instrumentation.runOnMainSync {
                    FindingPhotoCopyClient.start(context, id, Uri.parse(recovered)) { success = it; finished.countDown() }
                }
                assertTrue(finished.await(40, TimeUnit.SECONDS))
                assertEquals(available, success)
                FindingPhotoJournal.terminal(context, id, if (success) "photo" else "error")
                assertEquals(if (available) "photo" else "error", FindingPhotoJournal.read(context, id)["state"])
                assertFalse(pending.exists())
                FindingPhotoJournal.retire(context, id)
            }
        } finally {
            bitmap.recycle()
            source.delete()
        }
    }

    fun testProcessingScreenShowsProgressAndCancels() {
        val context = instrumentation.targetContext
        val uri = Uri.parse("content://com.ednny.versekit.test.blocking/photo")
        val id = UUID.randomUUID().toString()
        processing(id, uri)
        val intent = android.content.Intent(context, FindingPhotoActivity::class.java)
            .putExtra("requestId", id).addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
        val activity = instrumentation.startActivitySync(intent)
        try {
            instrumentation.waitForIdleSync()
            fun find(view: android.view.View, type: Class<*>): android.view.View? {
                if (type.isInstance(view)) return view
                if (view is android.view.ViewGroup) {
                    for (i in 0 until view.childCount) find(view.getChildAt(i), type)?.let { return it }
                }
                return null
            }
            val root = activity.window.decorView
            val progress = find(root, android.widget.ProgressBar::class.java) as android.widget.ProgressBar
            val cancel = find(root, android.widget.Button::class.java) as android.widget.Button
            assertEquals(context.getString(R.string.finding_photo_progress), progress.contentDescription)
            assertEquals(context.getString(R.string.finding_photo_cancel), cancel.text.toString())
            instrumentation.runOnMainSync { cancel.performClick() }
            val deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(15)
            while (FindingPhotoJournal.detail(context, id).first != "cancelled" && System.nanoTime() < deadline) Thread.sleep(50)
            assertEquals("cancelled", FindingPhotoJournal.detail(context, id).first)
        } finally {
            instrumentation.runOnMainSync { activity.finish() }
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testFailedExpiredCleanupRetainsTombstoneForRetry() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        val next = UUID.randomUUID().toString()
        processing(id, Uri.parse("content://synthetic/photo"))
        val root = File(context.noBackupFilesDir, "finding-photo")
        val record = File(root, "$id.json")
        val pending = File(root, "$id.pending")
        val child = File(pending, "synthetic")
        pending.mkdirs()
        child.writeText("fixture")
        record.writeText(org.json.JSONObject(record.readText()).put("issuedAt", 1L).toString())
        val sweep = FindingPhotoJournal::class.java.getDeclaredField("lastSweep").apply { isAccessible = true }
        sweep.setLong(null, 0L)
        try {
            assertTrue(FindingPhotoJournal.reserve(context, next, "gallery", System.currentTimeMillis()))
            assertEquals("queued", FindingPhotoJournal.read(context, next)["state"])
            FindingPhotoJournal.retire(context, next)
            assertEquals("retired", FindingPhotoJournal.read(context, next)["state"])
            assertTrue(record.exists())
            assertEquals("retired", org.json.JSONObject(record.readText()).getString("state"))
            assertTrue(child.delete())
            assertFalse(FindingPhotoJournal.reserve(context, next, "gallery", System.currentTimeMillis()))
            assertFalse(record.exists())
            assertFalse(pending.exists())
        } finally {
            child.delete()
            pending.delete()
            if (record.exists()) FindingPhotoJournal.retire(context, id)
            FindingPhotoJournal.retire(context, next)
        }
    }

    fun testGalleryRejectsFileAndCameraRejectsOtherPaths() {
        val context = instrumentation.targetContext
        for (source in listOf("gallery", "camera")) {
            val id = UUID.randomUUID().toString()
            try {
                assertTrue(FindingPhotoJournal.reserve(context, id, source, System.currentTimeMillis()))
                assertEquals(source, FindingPhotoJournal.begin(context, id))
                assertFalse(FindingPhotoJournal.processing(context, id, "file:///data/local/tmp/other.jpg"))
                if (source == "camera") {
                    assertTrue(FindingPhotoJournal.processing(context, id, Uri.fromFile(FindingPhotoJournal.camera(context, id)).toString()))
                    assertNull(FindingPhotoJournal.copyInput(context, id, "file:///data/local/tmp/other.jpg"))
                } else {
                    assertTrue(FindingPhotoJournal.processing(context, id, "content://synthetic/photo"))
                    assertNull(FindingPhotoJournal.copyInput(context, id, "file:///data/local/tmp/other.jpg"))
                }
            } finally { FindingPhotoJournal.retire(context, id) }
        }
    }

    fun testOtherRequestAndMainThreadProgressDuringBlockedWriter() {
        val context = instrumentation.targetContext
        val uri = Uri.parse("content://com.ednny.versekit.test.blocking/photo")
        val id = UUID.randomUUID().toString()
        val other = UUID.randomUUID().toString()
        processing(id, uri)
        val before = context.contentResolver.call(uri, "count", null, null)!!.getInt("opens")
        instrumentation.runOnMainSync { FindingPhotoCopyClient.start(context, id, uri) {} }
        val deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(10)
        while (context.contentResolver.call(uri, "count", null, null)!!.getInt("opens") == before && System.nanoTime() < deadline) Thread.sleep(25)
        assertTrue(context.contentResolver.call(uri, "count", null, null)!!.getInt("opens") > before)
        val retired = CountDownLatch(1)
        Thread { try { FindingPhotoJournal.retire(context, id) } finally { retired.countDown() } }.start()
        try {
            val end = System.nanoTime() + TimeUnit.SECONDS.toNanos(3)
            while (FindingPhotoJournal.detail(context, id).first != "retired" && System.nanoTime() < end) Thread.sleep(10)
            assertEquals("retired", FindingPhotoJournal.detail(context, id).first)
            val started = System.nanoTime()
            instrumentation.runOnMainSync {
                FindingPhotoJournal.isProcessing(id)
                FindingPhotoJournal.launchIfStarted(id) { fail("retired request launched") }
            }
            assertTrue("main thread blocked on journal", System.nanoTime() - started < TimeUnit.SECONDS.toNanos(2))
            assertTrue(FindingPhotoJournal.reserve(context, other, "gallery", System.currentTimeMillis()))
            assertEquals("queued", FindingPhotoJournal.read(context, other)["state"])
            FindingPhotoJournal.retire(context, other)
            assertFalse(retired.await(200, TimeUnit.MILLISECONDS))
        } finally {
            instrumentation.runOnMainSync { FindingPhotoCopyClient.cancel(id) }
            assertTrue(retired.await(10, TimeUnit.SECONDS))
            FindingPhotoJournal.retire(context, other)
        }
    }

    fun testCameraCopiesOnlyItsOwnUuidFile() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        val file = FindingPhotoJournal.camera(context, id)
        val bitmap = Bitmap.createBitmap(2, 2, Bitmap.Config.ARGB_8888)
        try {
            assertTrue(file.parentFile!!.isDirectory || file.parentFile!!.mkdirs())
            file.outputStream().use { assertTrue(bitmap.compress(Bitmap.CompressFormat.PNG, 100, it)) }
            val uri = Uri.fromFile(file)
            assertTrue(FindingPhotoJournal.reserve(context, id, "camera", System.currentTimeMillis()))
            assertEquals("camera", FindingPhotoJournal.begin(context, id))
            assertTrue(FindingPhotoJournal.processing(context, id, uri.toString()))
            val done = CountDownLatch(1)
            var success = false
            instrumentation.runOnMainSync { FindingPhotoCopyClient.start(context, id, uri) { success = it; done.countDown() } }
            assertTrue(done.await(15, TimeUnit.SECONDS))
            assertTrue(success)
            FindingPhotoJournal.finishCopy(context, id)
            assertEquals("photo", FindingPhotoJournal.read(context, id)["state"])
        } finally {
            bitmap.recycle()
            instrumentation.runOnMainSync { FindingPhotoCopyClient.cancel(id) }
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testCompletedMarkerIsNotPublishedWhileWriterOwnsBarrier() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        processing(id, Uri.parse("content://synthetic/photo"))
        val entered = CountDownLatch(1)
        val release = CountDownLatch(1)
        val writer = Thread {
            FindingPhotoJournal.withWriterBarrier(context, id) {
                FindingPhotoJournal.image(context, id).writeBytes(byteArrayOf(1, 2, 3))
                entered.countDown()
                release.await(10, TimeUnit.SECONDS)
            }
        }
        writer.start()
        try {
            assertTrue(entered.await(5, TimeUnit.SECONDS))
            assertEquals("processing", FindingPhotoJournal.read(context, id)["state"])
        } finally { release.countDown(); writer.join(5000) }
        try { assertEquals("photo", FindingPhotoJournal.read(context, id)["state"]) }
        finally { FindingPhotoJournal.retire(context, id) }
    }

    fun testFinishCopyWaitsForBusyBarrierWithoutReportingError() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        processing(id, Uri.parse("content://synthetic/photo"))
        val entered = CountDownLatch(1)
        val release = CountDownLatch(1)
        val done = CountDownLatch(1)
        val writer = Thread {
            FindingPhotoJournal.withWriterBarrier(context, id) {
                FindingPhotoJournal.image(context, id).writeBytes(byteArrayOf(1, 2, 3))
                entered.countDown()
                release.await(10, TimeUnit.SECONDS)
            }
        }
        writer.start()
        try {
            assertTrue(entered.await(5, TimeUnit.SECONDS))
            Thread { try { FindingPhotoJournal.finishCopy(context, id) } finally { done.countDown() } }.start()
            assertFalse(done.await(200, TimeUnit.MILLISECONDS))
            assertEquals("processing", FindingPhotoJournal.detail(context, id).first)
            release.countDown()
            assertTrue(done.await(5, TimeUnit.SECONDS))
            assertEquals("photo", FindingPhotoJournal.read(context, id)["state"])
        } finally {
            release.countDown()
            writer.join(5000)
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testCrossProcessReaderWaitsForAtomicCommit() {
        val context = instrumentation.targetContext
        val uri = Uri.parse("content://com.ednny.versekit.test.blocking/image")
        val id = UUID.randomUUID().toString()
        processing(id, uri)
        val root = File(context.noBackupFilesDir, "finding-photo")
        val done = CountDownLatch(1)
        var success = false
        try {
            java.io.RandomAccessFile(File(root, "$id.record.lock"), "rw").use { file ->
                file.channel.lock().use {
                    val atomic = android.util.AtomicFile(File(root, "$id.json"))
                    val original = atomic.readFully()
                    val stream = atomic.startWrite()
                    stream.write(original)
                    stream.fd.sync()
                    instrumentation.runOnMainSync { FindingPhotoCopyClient.start(context, id, uri) { success = it; done.countDown() } }
                    assertFalse("reader must wait for journal writer", done.await(500, TimeUnit.MILLISECONDS))
                    assertTrue(File(root, "$id.json.new").exists() || File(root, "$id.json.bak").exists())
                    atomic.finishWrite(stream)
                }
            }
            assertTrue(done.await(15, TimeUnit.SECONDS))
            assertTrue(success)
            FindingPhotoJournal.finishCopy(context, id)
            assertEquals("photo", FindingPhotoJournal.read(context, id)["state"])
        } finally {
            instrumentation.runOnMainSync { FindingPhotoCopyClient.cancel(id) }
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testExpiredLegacyBackupWithoutBaseIsSwept() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        val next = UUID.randomUUID().toString()
        processing(id, Uri.parse("content://synthetic/photo"))
        val root = File(context.noBackupFilesDir, "finding-photo")
        val base = File(root, "$id.json")
        val backup = File(root, "$id.json.bak")
        base.writeText(org.json.JSONObject(base.readText()).put("issuedAt", 1L).toString())
        assertTrue(base.renameTo(backup))
        FindingPhotoJournal::class.java.getDeclaredField("lastSweep").apply { isAccessible = true }.setLong(null, 0L)
        try {
            assertTrue(FindingPhotoJournal.reserve(context, next, "gallery", System.currentTimeMillis()))
            assertFalse(base.exists())
            assertFalse(backup.exists())
            assertEquals("missing", FindingPhotoJournal.read(context, id)["state"])
        } finally { FindingPhotoJournal.retire(context, next) }
    }

    fun testDeliveredResultSurvivesActivityDestroyedBeforePersistence() {
        val context = instrumentation.targetContext
        val application = context.applicationContext as android.app.Application
        for (source in listOf("gallery", "camera")) {
            val id = UUID.randomUUID().toString()
            val camera = FindingPhotoJournal.camera(context, id)
            val uri = if (source == "gallery") Uri.parse("content://com.ednny.versekit.test.blocking/image") else Uri.fromFile(camera)
            if (source == "camera") {
                camera.parentFile!!.mkdirs()
                val bitmap = Bitmap.createBitmap(2, 2, Bitmap.Config.ARGB_8888)
                try { camera.outputStream().use { assertTrue(bitmap.compress(Bitmap.CompressFormat.PNG, 100, it)) } }
                finally { bitmap.recycle() }
            }
            assertTrue(FindingPhotoJournal.reserve(context, id, source, System.currentTimeMillis()))
            assertEquals(source, FindingPhotoJournal.begin(context, id))
            val destroyed = CountDownLatch(1)
            var target: android.app.Activity? = null
            val callbacks = object : android.app.Application.ActivityLifecycleCallbacks {
                override fun onActivityCreated(activity: android.app.Activity, state: android.os.Bundle?) {}
                override fun onActivityStarted(activity: android.app.Activity) {}
                override fun onActivityResumed(activity: android.app.Activity) {}
                override fun onActivityPaused(activity: android.app.Activity) {}
                override fun onActivityStopped(activity: android.app.Activity) {}
                override fun onActivitySaveInstanceState(activity: android.app.Activity, state: android.os.Bundle) {}
                override fun onActivityDestroyed(activity: android.app.Activity) { if (activity === target) destroyed.countDown() }
            }
            application.registerActivityLifecycleCallbacks(callbacks)
            try {
                @Suppress("UNCHECKED_CAST")
                val locks = FindingPhotoJournal::class.java.getDeclaredField("recordLocks").apply { isAccessible = true }
                    .get(null) as java.util.concurrent.ConcurrentHashMap<String, java.util.concurrent.locks.ReentrantLock>
                val lock = locks.getValue(id)
                lock.lock()
                try {
                        val intent = android.content.Intent(context, FindingPhotoActivity::class.java)
                            .putExtra("requestId", id).addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                        val activity = instrumentation.startActivitySync(intent)
                        target = activity
                        instrumentation.runOnMainSync {
                            val method = FindingPhotoActivity::class.java.getDeclaredMethod("process", Uri::class.java, Boolean::class.javaPrimitiveType)
                            method.isAccessible = true
                            method.invoke(activity, uri, false)
                            activity.finish()
                        }
                        assertTrue("Activity must be destroyed before the result persists", destroyed.await(10, TimeUnit.SECONDS))
                } finally { lock.unlock() }
                val deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(20)
                while (FindingPhotoJournal.read(context, id)["state"] != "photo" && System.nanoTime() < deadline) Thread.sleep(50)
                assertEquals("delivered $source result must complete after destruction", "photo", FindingPhotoJournal.read(context, id)["state"])
            } finally {
                application.unregisterActivityLifecycleCallbacks(callbacks)
                instrumentation.runOnMainSync { target?.finish(); FindingPhotoCopyClient.cancel(id) }
                FindingPhotoJournal.retire(context, id)
            }
        }
    }

    fun testRecreatedProcessingActivityClosesAfterCancellation() {
        val context = instrumentation.targetContext
        val application = context.applicationContext as android.app.Application
        val id = UUID.randomUUID().toString()
        val uri = Uri.parse("content://com.ednny.versekit.test.blocking/photo")
        processing(id, uri)
        val intent = android.content.Intent(context, FindingPhotoActivity::class.java)
            .putExtra("requestId", id).addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
        val original = instrumentation.startActivitySync(intent)
        val recreated = CountDownLatch(1)
        var current: android.app.Activity? = null
        val callbacks = object : android.app.Application.ActivityLifecycleCallbacks {
            override fun onActivityCreated(activity: android.app.Activity, state: android.os.Bundle?) {
                if (activity is FindingPhotoActivity && activity !== original) { current = activity; recreated.countDown() }
            }
            override fun onActivityStarted(activity: android.app.Activity) {}
            override fun onActivityResumed(activity: android.app.Activity) {}
            override fun onActivityPaused(activity: android.app.Activity) {}
            override fun onActivityStopped(activity: android.app.Activity) {}
            override fun onActivitySaveInstanceState(activity: android.app.Activity, state: android.os.Bundle) {}
            override fun onActivityDestroyed(activity: android.app.Activity) {}
        }
        application.registerActivityLifecycleCallbacks(callbacks)
        try {
            instrumentation.runOnMainSync { original.recreate() }
            assertTrue("activity must recreate", recreated.await(10, TimeUnit.SECONDS))
            instrumentation.runOnMainSync { FindingPhotoCopyClient.cancel(id) }
            val deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(10)
            while (current?.isFinishing != true && System.nanoTime() < deadline) Thread.sleep(25)
            assertTrue("recreated activity must finish", current?.isFinishing == true)
        } finally {
            application.unregisterActivityLifecycleCallbacks(callbacks)
            instrumentation.runOnMainSync { current?.finish(); original.finish(); FindingPhotoCopyClient.cancel(id) }
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testProcessingActivityFinishesWhenTerminalBeforePostedStart() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        val uri = Uri.parse("content://com.ednny.versekit.test.blocking/photo")
        processing(id, uri)
        val intent = android.content.Intent(context, FindingPhotoActivity::class.java)
            .putExtra("requestId", id).addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
        val activity = instrumentation.startActivitySync(intent)
        try {
            instrumentation.runOnMainSync {
                val method = FindingPhotoActivity::class.java.getDeclaredMethod("process", Uri::class.java, Boolean::class.javaPrimitiveType)
                method.isAccessible = true
                method.invoke(activity, uri, true)
                // The state transition is independent of cleanup, which can wait
                // for a live writer and must not be joined on the UI thread.
                val terminal = Thread { FindingPhotoJournal.markTerminal(context, id, "error") }
                terminal.start()
                terminal.join(5000)
                assertFalse("terminal transition blocked", terminal.isAlive)
            }
            val deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(5)
            while (!activity.isFinishing && System.nanoTime() < deadline) Thread.sleep(25)
            assertTrue("current activity must finish", activity.isFinishing)
        } finally {
            instrumentation.runOnMainSync { activity.finish(); FindingPhotoCopyClient.cancel(id) }
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testOrphanWithMissingUriBecomesError() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        processing(id, Uri.parse("content://synthetic/photo"))
        val record = File(context.noBackupFilesDir, "finding-photo/$id.json")
        val value = org.json.JSONObject(record.readText()).put("processEpoch", "dead-process")
        value.remove("uri")
        record.writeText(value.toString())
        try {
            assertNull(FindingPhotoJournal.claimRecovery(context, id))
            assertEquals("error", FindingPhotoJournal.read(context, id)["state"])
        } finally {
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testRecreationTransfersUndispatchedCameraAndGalleryAndCancellation() {
        val context = instrumentation.targetContext
        val application = context.applicationContext as android.app.Application
        for ((source, cancelBeforeDispatch) in listOf("camera", "gallery").flatMap { source ->
            listOf(source to false, source to true)
        }) {
            val id = UUID.randomUUID().toString()
            val entered = CountDownLatch(1)
            val release = CountDownLatch(1)
            val recreated = CountDownLatch(1)
            val dispatched = CountDownLatch(1)
            val calls = java.util.concurrent.atomic.AtomicInteger()
            val first = java.util.concurrent.atomic.AtomicBoolean(true)
            var original: android.app.Activity? = null
            var replacement: android.app.Activity? = null
            val callbacks = object : android.app.Application.ActivityLifecycleCallbacks {
                override fun onActivityCreated(activity: android.app.Activity, state: android.os.Bundle?) {
                    if (activity is FindingPhotoActivity && original != null && activity !== original) {
                        replacement = activity; recreated.countDown()
                    }
                }
                override fun onActivityStarted(activity: android.app.Activity) {}
                override fun onActivityResumed(activity: android.app.Activity) {}
                override fun onActivityPaused(activity: android.app.Activity) {}
                override fun onActivityStopped(activity: android.app.Activity) {}
                override fun onActivitySaveInstanceState(activity: android.app.Activity, state: android.os.Bundle) {}
                override fun onActivityDestroyed(activity: android.app.Activity) {}
            }
            application.registerActivityLifecycleCallbacks(callbacks)
            FindingPhotoActivity.beforeDispatch = {
                if (first.compareAndSet(true, false)) {
                    entered.countDown(); release.await(10, TimeUnit.SECONDS)
                } else if (cancelBeforeDispatch) release.await(10, TimeUnit.SECONDS)
            }
            FindingPhotoActivity.dispatchOverride = { actual ->
                assertEquals(source, actual); calls.incrementAndGet(); dispatched.countDown()
            }
            try {
                assertTrue(FindingPhotoJournal.reserve(context, id, source, System.currentTimeMillis()))
                original = instrumentation.startActivitySync(android.content.Intent(context, FindingPhotoActivity::class.java)
                    .putExtra("requestId", id).addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK))
                assertTrue("begin did not complete", entered.await(10, TimeUnit.SECONDS))
                instrumentation.runOnMainSync { original!!.recreate() }
                assertTrue("Activity did not recreate", recreated.await(10, TimeUnit.SECONDS))
                if (!cancelBeforeDispatch) {
                    assertTrue("replacement did not dispatch", dispatched.await(10, TimeUnit.SECONDS))
                    release.countDown()
                    instrumentation.waitForIdleSync()
                    assertEquals(1, calls.get())
                }
                instrumentation.runOnMainSync {
                    FindingPhotoActivity::class.java.getDeclaredMethod("finishWith", String::class.java)
                        .apply { isAccessible = true }.invoke(replacement, "cancelled")
                }
                release.countDown()
                val deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(10)
                while (FindingPhotoJournal.detail(context, id).first != "cancelled" && System.nanoTime() < deadline) Thread.sleep(25)
                assertEquals("cancelled", FindingPhotoJournal.detail(context, id).first)
                instrumentation.waitForIdleSync()
                assertEquals(if (cancelBeforeDispatch) 0 else 1, calls.get())
            } finally {
                release.countDown()
                FindingPhotoActivity.beforeDispatch = null
                FindingPhotoActivity.dispatchOverride = null
                application.unregisterActivityLifecycleCallbacks(callbacks)
                instrumentation.runOnMainSync { replacement?.finish(); original?.finish() }
                FindingPhotoJournal.retire(context, id)
            }
        }
    }

    fun testObserverReceivesTerminalAfterStartedSnapshot() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        val terminal = CountDownLatch(1)
        val observer: (String) -> Unit = { if (it == "photo") terminal.countDown() }
        try {
            assertTrue(FindingPhotoJournal.reserve(context, id, "gallery", System.currentTimeMillis()))
            assertEquals("gallery", FindingPhotoJournal.begin(context, id))
            assertEquals("started", FindingPhotoJournal.detail(context, id).first)
            FindingPhotoJournal.observe(id, observer)
            assertTrue(FindingPhotoJournal.processing(context, id, "content://synthetic/photo"))
            FindingPhotoJournal.image(context, id).writeBytes(byteArrayOf(1, 2, 3))
            FindingPhotoJournal.finishCopy(context, id)
            assertTrue(terminal.await(5, TimeUnit.SECONDS))
        } finally {
            FindingPhotoJournal.unobserve(id, observer)
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testCancelBeforeQueuedLaunchDoesNotOpenPicker() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        assertTrue(FindingPhotoJournal.reserve(context, id, "gallery", System.currentTimeMillis()))
        assertEquals("gallery", FindingPhotoJournal.begin(context, id))
        @Suppress("UNCHECKED_CAST")
        val locks = FindingPhotoJournal::class.java.getDeclaredField("recordLocks").apply { isAccessible = true }
            .get(null) as java.util.concurrent.ConcurrentHashMap<String, java.util.concurrent.locks.ReentrantLock>
        val lock = locks.getValue(id)
        lock.lock()
        var activity: android.app.Activity? = null
        try {
            val intent = android.content.Intent(context, FindingPhotoActivity::class.java)
                .putExtra("requestId", id).addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
            activity = instrumentation.startActivitySync(intent)
            instrumentation.runOnMainSync {
                val cancel = FindingPhotoActivity::class.java.getDeclaredMethod("finishWith", String::class.java).apply { isAccessible = true }
                val launch = FindingPhotoActivity::class.java.getDeclaredMethod("launchPicker", String::class.java, Uri::class.java).apply { isAccessible = true }
                val launched = FindingPhotoActivity::class.java.getDeclaredField("pickerLaunched").apply { isAccessible = true }
                cancel.invoke(activity, "cancelled")
                launch.invoke(activity, "gallery", null)
                assertFalse("cancelled activity launched picker", launched.getBoolean(activity))
            }
        } finally {
            lock.unlock()
            instrumentation.runOnMainSync { activity?.finish() }
            FindingPhotoJournal.retire(context, id)
        }
    }
    fun testCancellationSurvivesRecreationBeforeJournalUnlock() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        assertTrue(FindingPhotoJournal.reserve(context, id, "gallery", System.currentTimeMillis()))
        @Suppress("UNCHECKED_CAST")
        val locks = FindingPhotoJournal::class.java.getDeclaredField("recordLocks").apply { isAccessible = true }
            .get(null) as java.util.concurrent.ConcurrentHashMap<String, java.util.concurrent.locks.ReentrantLock>
        val lock = locks.getValue(id)
        val application = context.applicationContext as android.app.Application
        val recreated = CountDownLatch(1)
        var replacement: android.app.Activity? = null
        var original: android.app.Activity? = null
        val callbacks = object : android.app.Application.ActivityLifecycleCallbacks {
            override fun onActivityCreated(activity: android.app.Activity, state: android.os.Bundle?) {
                if (activity is FindingPhotoActivity && original != null && activity !== original) {
                    replacement = activity; recreated.countDown()
                }
            }
            override fun onActivityStarted(activity: android.app.Activity) {}
            override fun onActivityResumed(activity: android.app.Activity) {}
            override fun onActivityPaused(activity: android.app.Activity) {}
            override fun onActivityStopped(activity: android.app.Activity) {}
            override fun onActivitySaveInstanceState(activity: android.app.Activity, state: android.os.Bundle) {}
            override fun onActivityDestroyed(activity: android.app.Activity) {}
        }
        application.registerActivityLifecycleCallbacks(callbacks)
        lock.lock()
        try {
            original = instrumentation.startActivitySync(android.content.Intent(context, FindingPhotoActivity::class.java)
                .putExtra("requestId", id).addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK))
            instrumentation.runOnMainSync {
                FindingPhotoActivity::class.java.getDeclaredMethod("finishWith", String::class.java)
                    .apply { isAccessible = true }.invoke(original, "cancelled")
                original!!.recreate()
            }
            assertTrue("Activity did not recreate", recreated.await(10, TimeUnit.SECONDS))
            instrumentation.runOnMainSync {
                val launch = FindingPhotoActivity::class.java.getDeclaredMethod("launchPicker", String::class.java, Uri::class.java)
                    .apply { isAccessible = true }
                launch.invoke(replacement, "gallery", null)
                assertFalse(FindingPhotoActivity::class.java.getDeclaredField("pickerLaunched")
                    .apply { isAccessible = true }.getBoolean(replacement))
            }
        } finally { lock.unlock() }
        try {
            val deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(10)
            while (FindingPhotoJournal.detail(context, id).first != "cancelled" && System.nanoTime() < deadline) Thread.sleep(25)
            assertEquals("cancelled", FindingPhotoJournal.detail(context, id).first)
        } finally {
            application.unregisterActivityLifecycleCallbacks(callbacks)
            instrumentation.runOnMainSync { replacement?.finish(); original?.finish(); FindingPhotoCopyClient.cancel(id) }
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testLaunchAndRetirementGateAreOrdered() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        assertTrue(FindingPhotoJournal.reserve(context, id, "gallery", System.currentTimeMillis()))
        assertEquals("gallery", FindingPhotoJournal.begin(context, id))
        val entered = CountDownLatch(1)
        val release = CountDownLatch(1)
        val suppressed = CountDownLatch(1)
        val launcher = Thread {
            FindingPhotoJournal.launchIfStarted(id) { entered.countDown(); release.await(10, TimeUnit.SECONDS) }
        }
        launcher.start()
        try {
            assertTrue(entered.await(5, TimeUnit.SECONDS))
            val retire = Thread { FindingPhotoJournal.suppressLaunch(id); suppressed.countDown() }
            retire.start()
            assertFalse(suppressed.await(200, TimeUnit.MILLISECONDS))
            release.countDown()
            assertTrue(suppressed.await(5, TimeUnit.SECONDS))
            assertFalse(FindingPhotoJournal.launchIfStarted(id) { fail("launch after retirement intent") })
            retire.join(5000)
        } finally { release.countDown(); launcher.join(5000); FindingPhotoJournal.retire(context, id) }
    }

    fun testStartedResultCompletesAcrossRecreationBeforeProcessing() {
        val context = instrumentation.targetContext
        val id = UUID.randomUUID().toString()
        val camera = FindingPhotoJournal.camera(context, id)
        camera.parentFile!!.mkdirs()
        val bitmap = Bitmap.createBitmap(2, 2, Bitmap.Config.ARGB_8888)
        try { camera.outputStream().use { assertTrue(bitmap.compress(Bitmap.CompressFormat.PNG, 100, it)) } }
        finally { bitmap.recycle() }
        assertTrue(FindingPhotoJournal.reserve(context, id, "camera", System.currentTimeMillis()))
        assertEquals("camera", FindingPhotoJournal.begin(context, id))
        @Suppress("UNCHECKED_CAST")
        val locks = FindingPhotoJournal::class.java.getDeclaredField("recordLocks").apply { isAccessible = true }
            .get(null) as java.util.concurrent.ConcurrentHashMap<String, java.util.concurrent.locks.ReentrantLock>
        val lock = locks.getValue(id)
        val application = context.applicationContext as android.app.Application
        val recreated = CountDownLatch(1)
        var original: android.app.Activity? = null
        var replacement: android.app.Activity? = null
        val callbacks = object : android.app.Application.ActivityLifecycleCallbacks {
            override fun onActivityCreated(activity: android.app.Activity, state: android.os.Bundle?) {
                if (activity is FindingPhotoActivity && original != null && activity !== original) {
                    replacement = activity; recreated.countDown()
                }
            }
            override fun onActivityStarted(activity: android.app.Activity) {}
            override fun onActivityResumed(activity: android.app.Activity) {}
            override fun onActivityPaused(activity: android.app.Activity) {}
            override fun onActivityStopped(activity: android.app.Activity) {}
            override fun onActivitySaveInstanceState(activity: android.app.Activity, state: android.os.Bundle) {}
            override fun onActivityDestroyed(activity: android.app.Activity) {}
        }
        application.registerActivityLifecycleCallbacks(callbacks)
        lock.lock()
        try {
            original = instrumentation.startActivitySync(android.content.Intent(context, FindingPhotoActivity::class.java)
                .putExtra("requestId", id).addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK))
            instrumentation.runOnMainSync {
                FindingPhotoActivity::class.java.getDeclaredField("pickerLaunched").apply { isAccessible = true }
                    .setBoolean(original, true)
                FindingPhotoActivity::class.java.getDeclaredMethod("process", Uri::class.java, Boolean::class.javaPrimitiveType)
                    .apply { isAccessible = true }.invoke(original, Uri.fromFile(camera), false)
                original!!.recreate()
            }
            assertTrue("Activity did not recreate", recreated.await(10, TimeUnit.SECONDS))
        } finally { lock.unlock() }
        try {
            val deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(20)
            while (FindingPhotoJournal.read(context, id)["state"] != "photo" && System.nanoTime() < deadline) Thread.sleep(25)
            assertEquals("photo", FindingPhotoJournal.read(context, id)["state"])
            val finishDeadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(5)
            while (replacement?.isFinishing != true && System.nanoTime() < finishDeadline) Thread.sleep(25)
            assertTrue("replacement should finish", replacement?.isFinishing == true)
        } finally {
            application.unregisterActivityLifecycleCallbacks(callbacks)
            instrumentation.runOnMainSync { replacement?.finish(); original?.finish(); FindingPhotoCopyClient.cancel(id) }
            FindingPhotoJournal.retire(context, id)
        }
    }

    fun testCancellationCanSettleAfterConcurrentTerminalPublication() {
        val context = instrumentation.targetContext
        for (terminal in listOf("error", "photo")) {
            val id = UUID.randomUUID().toString()
            try {
                assertTrue(FindingPhotoJournal.reserve(context, id, "gallery", System.currentTimeMillis()))
                assertEquals("gallery", FindingPhotoJournal.begin(context, id))
                if (terminal == "photo") {
                    assertTrue(FindingPhotoJournal.processing(context, id, "content://synthetic/photo"))
                    FindingPhotoJournal.image(context, id).writeBytes(byteArrayOf(1, 2, 3))
                    FindingPhotoJournal.finishCopy(context, id)
                } else FindingPhotoJournal.terminal(context, id, "error")
                assertTrue(FindingPhotoJournal.markTerminal(context, id, "cancelled"))
                FindingPhotoJournal.cleanupTerminal(context, id, "cancelled")
                assertEquals("cancelled", FindingPhotoJournal.read(context, id)["state"])
                assertFalse(FindingPhotoJournal.image(context, id).exists())
            } finally { FindingPhotoJournal.retire(context, id) }
        }
    }

}
