package dev.air5x.air5_companion

import android.Manifest
import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.StatusBarManager
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.drawable.Icon
import android.media.RingtoneManager
import android.os.Build
import android.provider.Settings
import androidx.core.content.ContextCompat

/**
 * SharedPreferences store, notifications, widget pin, QS tile prompt, and Find Phone chime.
 */
object SystemHelper {
    const val CHANNEL_STATUS = "air5_status"
    const val CHANNEL_ALERTS = "air5_alerts"

    fun ensureChannels(ctx: Context) {
        val nm = ctx.getSystemService(NotificationManager::class.java) ?: return
        if (nm.getNotificationChannel(CHANNEL_STATUS) == null) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL_STATUS, "Buds Status", NotificationManager.IMPORTANCE_LOW).apply {
                    description = "Ongoing battery and noise-control notification."
                    setShowBadge(false)
                }
            )
        }
        if (nm.getNotificationChannel(CHANNEL_ALERTS) == null) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL_ALERTS, "Battery Alerts", NotificationManager.IMPORTANCE_DEFAULT).apply {
                    description = "Low earbud battery notifications at 20% and 10%."
                }
            )
        }
    }

    fun hasBtPermissions(ctx: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            ContextCompat.checkSelfPermission(ctx, Manifest.permission.BLUETOOTH_CONNECT) ==
                PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    fun openAppIntent(ctx: Context): PendingIntent {
        val intent = Intent(ctx, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        return PendingIntent.getActivity(ctx, 0, intent, PendingIntent.FLAG_IMMUTABLE)
    }

    fun loadPrefs(ctx: Context): Map<String, Any?> {
        val p = ctx.getSharedPreferences("air5_prefs", Context.MODE_PRIVATE)
        val out = mutableMapOf<String, Any?>()
        for ((k, v) in p.all) {
            if (v is Boolean || v is Int || v is Long || v is Double || v is Float || v is String) {
                out[k] = if (v is Float) v.toDouble() else v
            }
        }
        return out
    }

    fun savePref(ctx: Context, key: String, value: Any?) {
        val ed = ctx.getSharedPreferences("air5_prefs", Context.MODE_PRIVATE).edit()
        when (value) {
            null -> ed.remove(key)
            is Boolean -> ed.putBoolean(key, value)
            is Int -> ed.putInt(key, value)
            is Long -> ed.putLong(key, value)
            is Double -> ed.putFloat(key, value.toFloat())
            is String -> ed.putString(key, value)
        }
        ed.apply()
    }

    @SuppressLint("MissingPermission")
    fun notifyLowBattery(ctx: Context, message: String) {
        ensureChannels(ctx)
        val nm = ctx.getSystemService(NotificationManager::class.java) ?: return
        val n = Notification.Builder(ctx, CHANNEL_ALERTS)
            .setSmallIcon(R.drawable.ic_mark)
            .setContentTitle("realme Buds Air 5")
            .setContentText(message)
            .setContentIntent(openAppIntent(ctx))
            .setAutoCancel(true)
            .build()
        nm.notify(200, n)
    }

    fun pinWidget(ctx: Context): String {
        val mgr = AppWidgetManager.getInstance(ctx) ?: return "Widget manager unavailable"
        if (!mgr.isRequestPinAppWidgetSupported) {
            return "Add the 'Air 5 X' widget from your launcher's widget picker."
        }
        val cn = ComponentName(ctx, BudsWidgetSmall::class.java)
        mgr.requestPinAppWidget(cn, null, null)
        return "Widget prompt opened"
    }

    fun requestTile(ctx: Context): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val sbm = ctx.getSystemService(StatusBarManager::class.java) ?: return "Unavailable"
            val cn = ComponentName(ctx, NoiseTileService::class.java)
            val icon = Icon.createWithResource(ctx, R.drawable.ic_mark)
            sbm.requestAddTileService(cn, "Air 5 ANC", icon, ctx.mainExecutor) {}
            return "Quick Settings tile prompt opened"
        }
        return "Add 'Air 5 ANC' manually from Quick Settings edit."
    }

    fun ringPhone(ctx: Context) {
        try {
            val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
            val r = RingtoneManager.getRingtone(ctx, uri)
            r?.play()
        } catch (_: Exception) {}
    }

    fun openBluetoothSettings(ctx: Context) {
        val intent = Intent(Settings.ACTION_BLUETOOTH_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        ctx.startActivity(intent)
    }
}
