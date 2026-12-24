package dev.abdy.remotedesktop

import android.app.Activity
import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Bundle
import android.os.Process

/** Receives files from the share sheet and passes them to the running app (FR-51). */
class ShareActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Only content: URIs. A file: URI could point into this app's own private folder and
        // make it send its database.
        val uris = sharedUris().filter { it.scheme == "content" && !isOwn(it) }.take(MAX_FILES)
        IntentInbox.addFiles(uris)
        val open = Intent(this, MainActivity::class.java).addFlags(
            Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_GRANT_READ_URI_PERMISSION,
        )
        // The permission to read belongs to this activity and ends with it, so it is handed on
        // together with the list. Android refuses the whole intent if one permission is
        // missing; files without it are reported by the app as unreadable instead.
        val readable = uris.filter {
            checkUriPermission(it, Process.myPid(), Process.myUid(), Intent.FLAG_GRANT_READ_URI_PERMISSION) ==
                PackageManager.PERMISSION_GRANTED
        }
        if (readable.isNotEmpty()) {
            open.clipData = ClipData.newRawUri(null, readable.first()).apply {
                readable.drop(1).forEach { addItem(ClipData.Item(it)) }
            }
        }
        startActivity(open)
        finish()
    }

    @Suppress("DEPRECATION")
    private fun sharedUris(): List<Uri> = when (intent?.action) {
        Intent.ACTION_SEND -> listOfNotNull(intent.getParcelableExtra(Intent.EXTRA_STREAM) as? Uri)
        Intent.ACTION_SEND_MULTIPLE ->
            intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM).orEmpty().filterNotNull()
        else -> emptyList()
    }

    private fun isOwn(uri: Uri) = uri.authority?.startsWith(packageName) == true

    private companion object {
        const val MAX_FILES = 100
    }
}
