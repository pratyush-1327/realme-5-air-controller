package dev.air5x.air5_companion

import android.annotation.SuppressLint
import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService

/** Quick Settings tile cycling ANC -> Transparency -> Off on realme Buds Air 5. */
class NoiseTileService : TileService() {
    private val listener: () -> Unit = { update() }

    override fun onStartListening() {
        Air5SharedState.addListener(listener)
        update()
    }

    override fun onStopListening() {
        Air5SharedState.removeListener(listener)
    }

    private fun update() {
        val tile = qsTile ?: return
        val connected = Air5SharedState.connected
        val active = connected && Air5SharedState.mode != "off"
        tile.state = if (active) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
        tile.label = "Air 5 ANC"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            tile.subtitle = if (connected) Air5SharedState.modeLabel else "Disconnected"
        }
        tile.updateTile()
    }

    override fun onClick() {
        val cb = Air5SharedState.onCommand
        if (Air5SharedState.connected && cb != null) {
            cb(mapOf("type" to "cycle_anc"))
        } else {
            openApp()
        }
    }

    @SuppressLint("StartActivityAndCollapseDeprecated")
    @Suppress("DEPRECATION")
    private fun openApp() {
        val intent = Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startActivityAndCollapse(
                PendingIntent.getActivity(this, 1, intent, PendingIntent.FLAG_IMMUTABLE)
            )
        } else {
            startActivityAndCollapse(intent)
        }
    }
}
