package dev.air5x.air5_companion

import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.drawable.Icon
import android.os.Build
import android.os.IBinder

/** Optional connectedDevice foreground service keeping live status & quick ANC buttons ready. */
class StatusService : Service() {
    companion object {
        private const val NOTIF_ID = 10
        private const val ACTION_SET_NOISE = "dev.air5x.SET_NOISE"
        private const val EXTRA_MODE = "mode"
        private var instance: StatusService? = null

        fun start(ctx: Context) {
            try {
                ctx.startForegroundService(Intent(ctx, StatusService::class.java))
            } catch (_: RuntimeException) {}
        }

        fun stop(ctx: Context) {
            instance?.stopSelf()
            ctx.stopService(Intent(ctx, StatusService::class.java))
        }
    }

    private val listener: () -> Unit = { refresh() }
    private var lastSignature: String = ""

    override fun onCreate() {
        super.onCreate()
        instance = this
        SystemHelper.ensureChannels(this)
        Air5SharedState.addListener(listener)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        try {
            val n = buildNotification()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(NOTIF_ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE)
            } else {
                startForeground(NOTIF_ID, n)
            }
        } catch (_: RuntimeException) {
            stopSelf(startId)
            return START_NOT_STICKY
        }
        if (intent?.action == ACTION_SET_NOISE) {
            val mode = intent.getStringExtra(EXTRA_MODE)
            if (mode != null) Air5SharedState.onCommand?.invoke(mapOf("type" to "set_anc", "mode" to mode))
        }
        return START_NOT_STICKY
    }

    private fun refresh() {
        val sig = "${Air5SharedState.connected}|${Air5SharedState.left}|${Air5SharedState.right}|" +
            "${Air5SharedState.caseLevel}|${Air5SharedState.chargingLeft}|${Air5SharedState.chargingRight}|" +
            "${Air5SharedState.chargingCase}|${Air5SharedState.modeLabel}"
        if (sig == lastSignature) return
        lastSignature = sig
        val nm = getSystemService(NotificationManager::class.java) ?: return
        nm.notify(NOTIF_ID, buildNotification())
    }

    private fun buildNotification(): Notification {
        val parts = mutableListOf<String>()
        if (Air5SharedState.connected) {
            Air5SharedState.left?.let { parts += "L $it%${if (Air5SharedState.chargingLeft) "+" else ""}" }
            Air5SharedState.right?.let { parts += "R $it%${if (Air5SharedState.chargingRight) "+" else ""}" }
            Air5SharedState.caseLevel?.let { parts += "Case $it%${if (Air5SharedState.chargingCase) "+" else ""}" }
        }
        val text = if (!Air5SharedState.connected) "Disconnected" else if (parts.isEmpty()) "Connected" else parts.joinToString("  ")

        val b = Notification.Builder(this, SystemHelper.CHANNEL_STATUS)
            .setSmallIcon(R.drawable.ic_mark)
            .setColor(0xFF4C8DF6.toInt())
            .setContentTitle(Air5SharedState.deviceName)
            .setContentText(text)
            .setContentIntent(SystemHelper.openAppIntent(this))
            .setCategory(Notification.CATEGORY_STATUS)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setOngoing(true)

        if (Air5SharedState.connected) {
            b.setSubText(Air5SharedState.modeLabel)
            b.addAction(noiseAction(1, "ANC", "ANC"))
            b.addAction(noiseAction(2, "TRANSPARENCY", "Transparent"))
            b.addAction(noiseAction(3, "OFF", "Off"))
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            b.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        }
        return b.build()
    }

    private fun noiseAction(code: Int, mode: String, label: String): Notification.Action {
        val intent = Intent(this, StatusService::class.java).apply {
            action = ACTION_SET_NOISE
            putExtra(EXTRA_MODE, mode)
        }
        val pi = PendingIntent.getForegroundService(
            this, code, intent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        return Notification.Action.Builder(
            Icon.createWithResource(this, R.drawable.ic_mark), label, pi
        ).build()
    }

    override fun onDestroy() {
        instance = null
        Air5SharedState.removeListener(listener)
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
