package dev.abdy.remotedesktop

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ContentResolver
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.webkit.MimeTypeMap
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.security.MessageDigest
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.atomic.AtomicInteger

/**
 * Reads the files the user picked or shared and writes downloads (FR-51, FR-52).
 *
 * Files are streamed straight from their provider, so nothing is copied to a cache first and
 * no storage permission is needed. Calls run on a background queue; the SHA-256 is computed
 * here on the bytes that pass through, which keeps it off the UI thread.
 */
class FileBridge(private val activity: Activity, messenger: BinaryMessenger) {
    private class Source(val stream: InputStream, val digest: MessageDigest, val buffer: ByteArray)

    private class Sink(val uri: Uri, val stream: OutputStream, val digest: MessageDigest)

    private val resolver: ContentResolver = activity.contentResolver
    private val pickChannel = MethodChannel(messenger, "ard/picker")
    private val channel = MethodChannel(
        messenger,
        "ard/files",
        StandardMethodCodec.INSTANCE,
        messenger.makeBackgroundTaskQueue(),
    )
    private val handles = AtomicInteger()
    private val sources = ConcurrentHashMap<Int, Source>()
    private val sinks = ConcurrentHashMap<Int, Sink>()
    private var pickResult: MethodChannel.Result? = null

    init {
        pickChannel.setMethodCallHandler(::onPickerCall)
        channel.setMethodCallHandler { call, result ->
            try {
                onFileCall(call, result)
            } catch (error: IOException) {
                result.error("io", error.javaClass.simpleName, null)
            } catch (_: SecurityException) {
                // The sharing app has taken the permission back.
                result.error("denied", null, null)
            }
        }
    }

    fun dispose() {
        pickChannel.setMethodCallHandler(null)
        channel.setMethodCallHandler(null)
        sources.values.forEach { it.stream.close() }
        sinks.keys.toList().forEach(::abort)
        sources.clear()
    }

    private fun onPickerCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "pick" -> pick(result)
            "open" -> result.success(view(Uri.parse(call.argument<String>("uri")), Intent.ACTION_VIEW))
            "share" -> result.success(view(Uri.parse(call.argument<String>("uri")), Intent.ACTION_SEND))
            else -> result.notImplemented()
        }
    }

    private fun pick(result: MethodChannel.Result) {
        if (pickResult != null) {
            result.success(emptyList<String>())
            return
        }
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("*/*")
            .putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
        pickResult = result
        try {
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, PICK_REQUEST)
        } catch (_: ActivityNotFoundException) {
            pickResult = null
            result.error("no_picker", null, null)
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != PICK_REQUEST) return false
        val clip = data?.clipData
        val uris = when {
            resultCode != Activity.RESULT_OK -> emptyList()
            clip != null -> (0 until clip.itemCount).mapNotNull { clip.getItemAt(it).uri }
            else -> listOfNotNull(data?.data)
        }
        pickResult?.success(uris.map(Uri::toString))
        pickResult = null
        return true
    }

    private fun view(uri: Uri, action: String): Boolean {
        val type = resolver.getType(uri) ?: "application/octet-stream"
        val intent = Intent(action).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        if (action == Intent.ACTION_SEND) {
            intent.setType(type).putExtra(Intent.EXTRA_STREAM, uri)
        } else {
            intent.setDataAndType(uri, type)
        }
        return try {
            activity.startActivity(
                if (action == Intent.ACTION_SEND) Intent.createChooser(intent, null) else intent,
            )
            true
        } catch (_: ActivityNotFoundException) {
            false
        }
    }

    private fun onFileCall(call: MethodCall, result: MethodChannel.Result) {
        val handle = call.argument<Int>("handle") ?: 0
        when (call.method) {
            "describe" -> result.success(describe(Uri.parse(call.argument<String>("uri"))))
            "openRead" -> {
                val stream = resolver.openInputStream(Uri.parse(call.argument<String>("uri")))
                    ?: throw IOException("no stream")
                val id = handles.incrementAndGet()
                sources[id] = Source(stream, sha256(), ByteArray(call.argument<Int>("chunk")!!))
                result.success(id)
            }
            "read" -> result.success(read(source(handle)))
            "finishRead" -> {
                val source = source(handle)
                close(handle)
                result.success(source.digest.digest().toHex())
            }
            "closeRead" -> {
                close(handle)
                result.success(null)
            }
            "createDownload" -> result.success(createDownload(call.argument<String>("name")!!))
            "write" -> {
                val sink = sinks[handle] ?: throw IOException("closed")
                val bytes = call.argument<ByteArray>("bytes")!!
                sink.digest.update(bytes)
                sink.stream.write(bytes)
                result.success(null)
            }
            "finishDownload" -> result.success(finishDownload(handle, call.argument<String>("sha256")!!))
            "abortDownload" -> {
                abort(handle)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun source(handle: Int) = sources[handle] ?: throw IOException("closed")

    private fun close(handle: Int) {
        sources.remove(handle)?.stream?.close()
    }

    /** Next full chunk, a shorter one at the end, then an empty one. */
    private fun read(source: Source): ByteArray {
        var filled = 0
        while (filled < source.buffer.size) {
            val count = source.stream.read(source.buffer, filled, source.buffer.size - filled)
            if (count < 0) break
            filled += count
        }
        source.digest.update(source.buffer, 0, filled)
        return source.buffer.copyOf(filled)
    }

    private fun describe(uri: Uri): Map<String, Any?> {
        var name: String? = null
        var size: Long? = null
        resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE), null, null, null)
            ?.use { cursor ->
                if (cursor.moveToFirst()) {
                    if (!cursor.isNull(0)) name = cursor.getString(0)
                    if (!cursor.isNull(1)) size = cursor.getLong(1)
                }
            }
        // Some providers don't know the size. Measuring costs one read of the file, which is
        // still better than refusing it.
        val length = size?.takeIf { it >= 0 } ?: measure(uri)
        return mapOf("name" to (name ?: uri.lastPathSegment?.substringAfterLast('/') ?: "file"), "size" to length)
    }

    /** Stops once the file is certainly too large to be sent; the exact size doesn't matter. */
    private fun measure(uri: Uri): Long {
        val stream = resolver.openInputStream(uri) ?: throw IOException("no stream")
        return stream.use {
            val buffer = ByteArray(64 * 1024)
            var sum = 0L
            while (sum <= MAX_FILE_SIZE) {
                val count = it.read(buffer)
                if (count < 0) break
                sum += count
            }
            sum
        }
    }

    /**
     * Creates the file as "pending": other apps can't see it until the hash is confirmed.
     * MediaStore picks a free name, so nothing is ever overwritten.
     */
    private fun createDownload(name: String): Int {
        val extension = name.substringAfterLast('.', "").lowercase()
        val type = MimeTypeMap.getSingleton().getMimeTypeFromExtension(extension) ?: "application/octet-stream"
        val values = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, name)
            put(MediaStore.Downloads.MIME_TYPE, type)
            put(MediaStore.Downloads.IS_PENDING, 1)
        }
        val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
            ?: throw IOException("insert failed")
        val stream = try {
            resolver.openOutputStream(uri) ?: throw IOException("no stream")
        } catch (error: IOException) {
            resolver.delete(uri, null, null)
            throw error
        }
        val id = handles.incrementAndGet()
        sinks[id] = Sink(uri, stream, sha256())
        return id
    }

    /** Returns where the file is, or null after deleting it because the hash is wrong. */
    private fun finishDownload(handle: Int, expected: String): Map<String, String>? {
        val sink = sinks[handle] ?: throw IOException("closed")
        sink.stream.flush()
        if (sink.digest.digest().toHex() != expected) {
            abort(handle)
            return null
        }
        sinks.remove(handle)
        sink.stream.close()
        resolver.update(sink.uri, ContentValues().apply { put(MediaStore.Downloads.IS_PENDING, 0) }, null, null)
        val name = resolver.query(sink.uri, arrayOf(MediaStore.Downloads.DISPLAY_NAME), null, null, null)
            ?.use { if (it.moveToFirst()) it.getString(0) else null }
        return mapOf("uri" to sink.uri.toString(), "name" to name.orEmpty())
    }

    private fun abort(handle: Int) {
        val sink = sinks.remove(handle) ?: return
        try {
            sink.stream.close()
        } catch (_: IOException) {
            // The file is deleted anyway.
        }
        resolver.delete(sink.uri, null, null)
    }

    private fun sha256(): MessageDigest = MessageDigest.getInstance("SHA-256")

    private fun ByteArray.toHex() = joinToString("") { "%02x".format(it) }

    private companion object {
        const val PICK_REQUEST = 0x4153

        /** The same as kMaxFileSize in the protocol. */
        const val MAX_FILE_SIZE = 4L * 1024 * 1024 * 1024
    }
}
