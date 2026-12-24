package dev.abdy.remotedesktop

import android.app.Activity
import android.content.Intent
import android.os.Bundle

/** Turns a tap on the home-screen widget into a request for the app (FR-43). */
class WidgetActionActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val hostId = intent.getStringExtra(EXTRA_HOST)
        val macroId = intent.getStringExtra(EXTRA_MACRO)
        if (hostId != null) {
            if (macroId != null) IntentInbox.addMacro(hostId, macroId) else IntentInbox.addOpenHost(hostId)
        }
        startActivity(Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        finish()
    }

    companion object {
        const val EXTRA_HOST = "host"
        const val EXTRA_MACRO = "macro"
    }
}
