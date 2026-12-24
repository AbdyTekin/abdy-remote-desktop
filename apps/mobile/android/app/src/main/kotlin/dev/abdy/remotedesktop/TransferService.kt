package dev.abdy.remotedesktop

import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder

/**
 * Keeps the process running while files are copied and shows the progress (FR-51).
 *
 * The transfer itself runs in Dart. This service only tells Android that the user is waiting
 * for something, which is what lets a 100 MB file survive leaving the app.
 */
class TransferService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        running = this
    }

    override fun onDestroy() {
        running = null
        super.onDestroy()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_CANCEL -> onCancel?.invoke()
            ACTION_SHOW -> show(build(this, intent))
            else -> stopSelf()
        }
        // After a crash there is nothing left to continue.
        return START_NOT_STICKY
    }

    private fun show(notification: Notification) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIFICATION, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
        } else {
            startForeground(NOTIFICATION, notification)
        }
    }

    /** Android 15 limits this type to six hours a day. */
    override fun onTimeout(startId: Int, fgsType: Int) {
        onCancel?.invoke()
        stopSelf()
    }

    companion object {
        private const val CHANNEL = "transfers"
        private const val NOTIFICATION = 1
        private const val ACTION_SHOW = "show"
        private const val ACTION_CANCEL = "cancel"
        private const val TITLE = "title"
        private const val TEXT = "text"
        private const val PROGRESS = "progress"

        /** Set by [SystemBridge] while the app is alive. */
        var onCancel: (() -> Unit)? = null

        /** Only set between onCreate and onDestroy. */
        @SuppressLint("StaticFieldLeak")
        private var running: TransferService? = null

        fun start(context: Context, title: String, text: String, progress: Int) {
            createChannel(context)
            context.startForegroundService(showIntent(context, title, text, progress))
        }

        /** Redraws the notification without starting anything, so it also works in the background. */
        fun update(context: Context, title: String, text: String, progress: Int) {
            manager(context).notify(NOTIFICATION, build(context, showIntent(context, title, text, progress)))
        }

        fun stop(context: Context, doneTitle: String?, doneText: String?) {
            val done = doneTitle?.let {
                base(context).setContentTitle(it).setContentText(doneText).setAutoCancel(true).build()
            }
            val service = running
            if (service != null && done != null) {
                // The same notification turns into the result, instead of one vanishing and
                // another appearing a moment later. It has to go through the service: while
                // detaching, Android posts the service's last notification once more, which
                // would bring the progress back.
                service.show(done)
                service.stopForeground(STOP_FOREGROUND_DETACH)
                service.stopSelf()
                return
            }
            context.stopService(Intent(context, TransferService::class.java))
            if (done != null) manager(context).notify(NOTIFICATION, done)
        }

        private fun showIntent(context: Context, title: String, text: String, progress: Int) =
            Intent(context, TransferService::class.java)
                .setAction(ACTION_SHOW)
                .putExtra(TITLE, title)
                .putExtra(TEXT, text)
                .putExtra(PROGRESS, progress)

        private fun build(context: Context, intent: Intent): Notification {
            val progress = intent.getIntExtra(PROGRESS, -1)
            val cancel = PendingIntent.getService(
                context,
                0,
                Intent(context, TransferService::class.java).setAction(ACTION_CANCEL),
                PendingIntent.FLAG_IMMUTABLE,
            )
            return base(context)
                .setContentTitle(intent.getStringExtra(TITLE))
                .setContentText(intent.getStringExtra(TEXT))
                .setProgress(100, progress.coerceIn(0, 100), progress < 0)
                .setOngoing(true)
                .addAction(
                    Notification.Action.Builder(null, context.getString(R.string.transfer_cancel), cancel).build(),
                )
                .apply {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
                    }
                }
                .build()
        }

        private fun base(context: Context): Notification.Builder {
            val open = PendingIntent.getActivity(
                context,
                0,
                Intent(context, MainActivity::class.java),
                PendingIntent.FLAG_IMMUTABLE,
            )
            return Notification.Builder(context, CHANNEL)
                .setSmallIcon(R.drawable.ic_transfer)
                .setColor(context.getColor(R.color.accent))
                .setContentIntent(open)
                .setOnlyAlertOnce(true)
                // File names stay off the lock screen.
                .setVisibility(Notification.VISIBILITY_PRIVATE)
        }

        private fun createChannel(context: Context) {
            val channel = NotificationChannel(
                CHANNEL,
                context.getString(R.string.transfer_channel),
                NotificationManager.IMPORTANCE_LOW,
            )
            channel.description = context.getString(R.string.transfer_channel_text)
            manager(context).createNotificationChannel(channel)
        }

        private fun manager(context: Context) = context.getSystemService(NotificationManager::class.java)
    }
}
