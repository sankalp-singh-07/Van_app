package com.vantera.app

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService
import androidx.annotation.RequiresApi

/// P20 · the quick settings tile.
///
/// Scope, stated: **it opens the log sheet, and that is all.** It is not a
/// toggle and does not pretend to be — the tile sits in `STATE_INACTIVE` and
/// never changes, because there is no on and off here. A tile that lit up would
/// be implying a state the app does not have.
///
/// It does not show the number either. The Quick Settings panel is pulled down
/// over whatever the user was doing, refreshes on the system's schedule, and
/// has room for a word; the widget is where the number belongs. The tile exists
/// for the one thing that is genuinely faster from a swipe-down than from a
/// launcher icon: logging a dump while standing at the service point.
class QuickLogTileService : TileService() {
    override fun onStartListening() {
        qsTile?.apply {
            state = Tile.STATE_INACTIVE
            label = getString(R.string.tile_label)
            updateTile()
        }
    }

    override fun onClick() {
        val intent = Intent(Intent.ACTION_VIEW).apply {
            // Triple slash — see `IntentRouter._go`. No action parameter: the
            // tile does not know which resource, so it opens the picker, which
            // is two taps and correct rather than one tap and a guess.
            data = Uri.parse("${BuildConfig.DEEP_LINK_SCHEME}:///log")
            setPackage(packageName)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startActivityAndCollapse(pendingIntent(intent))
        } else {
            @Suppress("DEPRECATION")
            startActivityAndCollapse(intent)
        }
    }

    /// Android 14 stopped accepting a bare Intent here — it wants a
    /// PendingIntent so the system, not the tile, decides when the launch
    /// happens relative to the keyguard.
    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun pendingIntent(intent: Intent) =
        android.app.PendingIntent.getActivity(
            this,
            0,
            intent,
            android.app.PendingIntent.FLAG_IMMUTABLE,
        )
}
