package dev.abdy.remotedesktop

import android.content.Intent
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * The only screen; everything visible is drawn by Flutter. A FragmentActivity because the
 * system's biometric prompt needs one.
 */
class MainActivity : FlutterFragmentActivity() {
    private var system: SystemBridge? = null
    private var files: FileBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        system = SystemBridge(this, messenger)
        files = FileBridge(this, messenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        system?.dispose()
        files?.dispose()
        system = null
        files = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        // Keeps the read permission of shared files alive for as long as this activity lives.
        setIntent(intent)
    }

    @Deprecated("The replacement needs a registry the Flutter activity doesn't expose")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (files?.onActivityResult(requestCode, resultCode, data) == true) return
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        system?.onRequestPermissionsResult(requestCode, grantResults)
    }
}
