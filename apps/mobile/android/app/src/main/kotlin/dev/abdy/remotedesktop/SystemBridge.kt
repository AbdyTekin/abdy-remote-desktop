package dev.abdy.remotedesktop

import android.Manifest
import android.app.Activity
import android.app.KeyguardManager
import android.appwidget.AppWidgetManager
import android.content.ClipboardManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.LinkProperties
import android.net.Network
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.WindowManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Small system services for which a plugin would be more code than this. */
class SystemBridge(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "ard/system")
    private val main = Handler(Looper.getMainLooper())
    private val connectivity = activity.getSystemService(ConnectivityManager::class.java)
    private var permissionResult: MethodChannel.Result? = null
    private var lastPath: String? = null

    private val networkCallback = object : ConnectivityManager.NetworkCallback() {
        // Fires for the first network as well, which is why the path is compared.
        override fun onLinkPropertiesChanged(network: Network, properties: LinkProperties) {
            val path = "$network ${properties.interfaceName} ${properties.linkAddresses}"
            main.post {
                val changed = lastPath != null && lastPath != path
                lastPath = path
                if (changed) channel.invokeMethod("networkChanged", null)
            }
        }
    }

    init {
        channel.setMethodCallHandler(::onCall)
        connectivity.registerDefaultNetworkCallback(networkCallback)
        IntentInbox.onAdded = { channel.invokeMethod("requestsAdded", null) }
        TransferService.onCancel = { main.post { channel.invokeMethod("transferCancelled", null) } }
    }

    fun dispose() {
        connectivity.unregisterNetworkCallback(networkCallback)
        // The transfers run in Dart and end with it, for example when the app is swiped away.
        TransferService.stop(activity.applicationContext, null, null)
        IntentInbox.onAdded = null
        TransferService.onCancel = null
        channel.setMethodCallHandler(null)
    }

    fun onRequestPermissionsResult(requestCode: Int, grantResults: IntArray) {
        if (requestCode != NOTIFICATION_REQUEST) return
        permissionResult?.success(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
        permissionResult = null
    }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "deviceName" -> result.success(deviceName())
            "keepScreenOn" -> {
                setWindowFlag(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON, call.arguments == true)
                result.success(null)
            }
            "hideFromRecents" -> {
                hideFromRecents(call.arguments == true)
                result.success(null)
            }
            "moveToBack" -> {
                activity.moveTaskToBack(true)
                result.success(null)
            }
            "hasScreenLock" ->
                result.success(activity.getSystemService(KeyguardManager::class.java).isDeviceSecure)
            "openSecuritySettings" -> result.success(open(Intent(Settings.ACTION_SECURITY_SETTINGS)))
            "openAppSettings" -> result.success(
                open(
                    Intent(
                        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.fromParts("package", activity.packageName, null),
                    ),
                ),
            )
            "clipboardStamp" -> result.success(clipboardStamp())
            "requestNotifications" -> requestNotifications(result)
            "takeRequests" -> result.success(IntentInbox.takeAll())
            "updateWidget" -> {
                StatusWidget.update(activity.applicationContext, call.arguments as? String)
                result.success(null)
            }
            "pinWidget" -> {
                val manager = AppWidgetManager.getInstance(activity)
                val widget = ComponentName(activity, StatusWidget::class.java)
                result.success(
                    manager.isRequestPinAppWidgetSupported &&
                        manager.requestPinAppWidget(widget, null, null),
                )
            }
            "transferShow" -> {
                val context = activity.applicationContext
                val title = call.argument<String>("title").orEmpty()
                val text = call.argument<String>("text").orEmpty()
                val progress = call.argument<Int>("progress") ?: -1
                try {
                    if (call.argument<Boolean>("start") == true) {
                        TransferService.start(context, title, text, progress)
                    } else {
                        TransferService.update(context, title, text, progress)
                    }
                    result.success(true)
                } catch (_: IllegalStateException) {
                    // Android refuses to start it from the background. The transfer goes on
                    // for as long as the process is allowed to run.
                    result.success(false)
                }
            }
            "transferStop" -> {
                TransferService.stop(
                    activity.applicationContext,
                    call.argument("title"),
                    call.argument("text"),
                )
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    /** The name the user gave the phone, or its model. */
    private fun deviceName(): String {
        val chosen = Settings.Global.getString(activity.contentResolver, Settings.Global.DEVICE_NAME)
        return chosen?.takeIf { it.isNotBlank() } ?: Build.MODEL
    }

    /** Time of the last copy. Reading it doesn't show Android's "pasted" notice. */
    private fun clipboardStamp(): Long? =
        (activity.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager)
            .primaryClipDescription?.timestamp

    private fun hideFromRecents(hide: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            // Leaves screenshots possible, which are useful in a remote session.
            activity.setRecentsScreenshotEnabled(!hide)
        } else {
            setWindowFlag(WindowManager.LayoutParams.FLAG_SECURE, hide)
        }
    }

    private fun setWindowFlag(flag: Int, enabled: Boolean) {
        if (enabled) activity.window.addFlags(flag) else activity.window.clearFlags(flag)
    }

    private fun requestNotifications(result: MethodChannel.Result) {
        val granted = Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        if (granted || permissionResult != null) {
            result.success(granted)
            return
        }
        permissionResult = result
        activity.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), NOTIFICATION_REQUEST)
    }

    private fun open(intent: Intent): Boolean = try {
        activity.startActivity(intent)
        true
    } catch (_: android.content.ActivityNotFoundException) {
        false
    }

    private companion object {
        const val NOTIFICATION_REQUEST = 0x4152
    }
}
