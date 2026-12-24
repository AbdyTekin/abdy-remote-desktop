package dev.abdy.remotedesktop

import android.net.Uri
import android.os.Handler
import android.os.Looper

/**
 * What other parts of the system asked the app to do: files to send and widget taps.
 *
 * Requests wait here until Flutter has started and the user has unlocked the app. They live
 * in memory only, and only this app's own activities can add one, so an intent sent straight
 * to [MainActivity] has no effect.
 */
object IntentInbox {
    private val requests = ArrayDeque<Map<String, Any>>()
    private val main = Handler(Looper.getMainLooper())

    /** Called on the main thread when something was added. */
    var onAdded: (() -> Unit)? = null

    fun addFiles(uris: List<Uri>) {
        if (uris.isNotEmpty()) add(mapOf("type" to "files", "uris" to uris.map(Uri::toString)))
    }

    fun addMacro(hostId: String, macroId: String) =
        add(mapOf("type" to "macro", "hostId" to hostId, "macroId" to macroId))

    fun addOpenHost(hostId: String) = add(mapOf("type" to "host", "hostId" to hostId))

    fun takeAll(): List<Map<String, Any>> = synchronized(requests) {
        requests.toList().also { requests.clear() }
    }

    private fun add(request: Map<String, Any>) {
        synchronized(requests) { requests.addLast(request) }
        main.post { onAdded?.invoke() }
    }
}
