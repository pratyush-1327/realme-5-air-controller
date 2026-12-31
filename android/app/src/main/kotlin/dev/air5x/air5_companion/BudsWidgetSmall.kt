package dev.air5x.air5_companion

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.widget.RemoteViews

/** 2x2 home-screen widget displaying Deepsea Blue realme Buds Air 5 + live L/R battery bars. */
class BudsWidgetSmall : AppWidgetProvider() {
    companion object {
        @Volatile private var lastSignature: String = ""

        fun draw(ctx: Context, force: Boolean = false) {
            val mgr = AppWidgetManager.getInstance(ctx) ?: return
            val cn = ComponentName(ctx, BudsWidgetSmall::class.java)
            if (mgr.getAppWidgetIds(cn).isEmpty()) return

            val l = Air5SharedState.left
            val r = Air5SharedState.right
            val sig = "${Air5SharedState.connected}|$l|$r|${Air5SharedState.chargingLeft}|${Air5SharedState.chargingRight}"
            if (!force && sig == lastSignature) return
            lastSignature = sig

            val v = RemoteViews(ctx.packageName, R.layout.widget_small)
            v.setImageViewResource(R.id.ws_bud_left, R.drawable.widget_bud_l_blue)
            v.setImageViewResource(R.id.ws_bud_right, R.drawable.widget_bud_r_blue)

            v.setImageViewResource(R.id.ws_bat_icon_l, batIcon(l, Air5SharedState.chargingLeft))
            v.setTextViewText(R.id.ws_bat_val_l, fmt(l))
            v.setImageViewResource(R.id.ws_bat_icon_r, batIcon(r, Air5SharedState.chargingRight))
            v.setTextViewText(R.id.ws_bat_val_r, fmt(r))

            v.setOnClickPendingIntent(R.id.widget_small_root, SystemHelper.openAppIntent(ctx))
            mgr.updateAppWidget(cn, v)
        }

        private fun batIcon(pct: Int?, charging: Boolean): Int {
            if (pct == null) return R.drawable.widget_bat_empty
            if (pct <= 20 && !charging) return R.drawable.widget_bat_low
            return R.drawable.widget_bat_green
        }

        private fun fmt(pct: Int?): String = if (pct == null) "—" else "$pct%"
    }

    override fun onEnabled(context: Context) {
        draw(context, force = true)
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        draw(context, force = true)
    }
}
