package com.vantera.app

import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.GlanceTheme
import androidx.glance.LocalSize
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.action.actionStartActivity
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.provideContent
import androidx.glance.background
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.layout.width
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONObject

/// P19 · H1 on Android.
///
/// Glance rather than RemoteViews: the design is four arcs and a hero number,
/// and hand-rolling that in RemoteViews means a Canvas, a Bitmap and a manual
/// invalidation path. Glance is the platform's own answer and it is already a
/// transitive dependency of nothing, so it is the one new library here.
///
/// The widget reads the same JSON the iOS extension reads, written by the same
/// `SurfaceBridge.push`, through `home_widget`'s SharedPreferences store. There
/// is no arithmetic in this file for the same reason there is none in the Swift:
/// a widget that computed anything would be a second model.

// ---------------------------------------------------------------------------
// The payload

private const val SNAPSHOT_KEY = "vantera.snapshot"

data class Gauge(val key: String, val tag: String, val fraction: Float, val label: String)

data class Snapshot(
    val state: String,
    val hero: String,
    val hours: Int?,
    val bindingKey: String,
    val bindingLine: String,
    val gauges: List<Gauge>,
    val updatedAt: Long,
    val staleAfter: Long,
) {
    fun isStale(now: Long) = now - updatedAt > staleAfter

    companion object {
        /** What a fresh install, a cleared store and an unparseable payload all
         * show. Never a zero — see the Dart side's note on why a confident
         * `0d 00h` on a home screen is worse than a blank. */
        val EMPTY = Snapshot(
            state = "empty",
            hero = "—",
            hours = null,
            bindingKey = "",
            bindingLine = "Set up your van",
            gauges = emptyList(),
            updatedAt = System.currentTimeMillis(),
            staleAfter = 6 * 60 * 60 * 1000L,
        )

        fun load(context: Context): Snapshot {
            val raw = HomeWidgetPlugin.getData(context).getString(SNAPSHOT_KEY, null)
                ?: return EMPTY
            return try {
                val j = JSONObject(raw)
                val arr = j.getJSONArray("gauges")
                Snapshot(
                    state = j.getString("state"),
                    hero = j.getString("hero"),
                    hours = if (j.isNull("hours")) null else j.getInt("hours"),
                    bindingKey = j.getString("bindingKey"),
                    bindingLine = j.getString("bindingLine"),
                    gauges = (0 until arr.length()).map { i ->
                        val g = arr.getJSONObject(i)
                        Gauge(
                            key = g.getString("key"),
                            tag = g.getString("tag"),
                            fraction = g.getDouble("fraction").toFloat(),
                            label = g.getString("label"),
                        )
                    },
                    updatedAt = j.getLong("updatedAt"),
                    staleAfter = j.getLong("staleAfter"),
                )
            } catch (e: Exception) {
                // A payload from a build whose shape has since changed. The next
                // push overwrites it; rendering the empty state meanwhile beats
                // a widget that crashes the launcher.
                EMPTY
            }
        }
    }
}

// ---------------------------------------------------------------------------
// The palette, and the one place it is written in Kotlin

private val BG = Color(0xFF0B0D0E)
private val TRACK = Color(0xFF181C1E)
private val MUTED = Color(0xFF9BA3A5)
private val DIM = Color(0xFF5F686B)
private val ACCENT = Color(0xFFE4FF54)

/** Same mapping as `resourceColor` in `vantera_ui`. An unrecognised key falls
 * back to muted rather than to the accent — it must not be able to impersonate
 * the binding resource. */
private fun resourceColor(key: String) = when (key) {
    "water" -> Color(0xFF4CC9E8)
    "grey" -> Color(0xFF8A7FA8)
    "power" -> ACCENT
    "propane" -> Color(0xFFFF9E4A)
    else -> MUTED
}

/** "4 h ago" / "2 days ago" — the same coarseness as `Formats.age`.
 * Localized via Android resources so English is unchanged ("just now" etc.)
 * but future `values-de` etc. can translate. // ponytail: bridge via R.string
 */
private fun ageLabel(context: Context, ms: Long): String {
    val minutes = ms / 60_000
    if (minutes < 60) return context.getString(R.string.age_just_now)
    if (minutes < 24 * 60) return context.getString(R.string.age_hours_ago, (minutes / 60).toInt())
    val days = minutes / (24 * 60)
    return context.resources.getQuantityString(R.plurals.age_days_ago, days.toInt(), days.toInt())
}

// ---------------------------------------------------------------------------
// The widget

class VanteraWidget : GlanceAppWidget() {
    /** Responsive rather than two registered sizes: Glance hands the composable
     * the actual box the launcher gave it, and launchers on Android give sizes
     * iOS never would. The breakpoint is "is there room for the four rings". */
    override val sizeMode = SizeMode.Exact

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val snapshot = Snapshot.load(context)
        provideContent { GlanceTheme { Body(context, snapshot) } }
    }

    @Composable
    private fun Body(context: Context, snapshot: Snapshot) {
        val wide = LocalSize.current.width >= 220.dp
        val now = System.currentTimeMillis()

        Column(
            modifier = GlanceModifier
                .fillMaxSize()
                .background(BG)
                .cornerRadius(24.dp)
                .padding(16.dp)
                .clickable(actionStartActivity(deepLink(context, "/home"))),
        ) {
            Row(modifier = GlanceModifier.fillMaxWidth()) {
                Text(context.getString(R.string.widget_autonomy), style = TextStyle(color = fixed(DIM), fontSize = 9.sp))
                Spacer(GlanceModifier.defaultWeight())
                // The medium size always carries the timestamp; the small one
                // carries it only once the number is old enough to need it,
                // because there is no room and a stamp that is always there on a
                // 2x2 crowds out the thing it qualifies.
                if (wide || snapshot.isStale(now)) {
                    Text(
                        ageLabel(context, now - snapshot.updatedAt),
                        style = TextStyle(color = fixed(DIM), fontSize = 9.sp),
                    )
                }
            }
            Spacer(GlanceModifier.height(6.dp))
            Text(
                snapshot.hero,
                style = TextStyle(
                    color = fixed(if (snapshot.state == "empty") MUTED else ACCENT),
                    fontSize = if (wide) 30.sp else 34.sp,
                    fontWeight = FontWeight.Medium,
                ),
            )
            Row(verticalAlignment = Alignment.CenterVertically) {
                if (snapshot.state != "empty") {
                    Box(
                        modifier = GlanceModifier
                            .size(7.dp)
                            .cornerRadius(2.dp)
                            .background(resourceColor(snapshot.bindingKey)),
                    ) {}
                    Spacer(GlanceModifier.width(6.dp))
                }
                Text(
                    when (snapshot.state) {
                        "estimated" -> "${snapshot.bindingLine} · ${context.getString(R.string.widget_est)}"
                        // ADR 0024 sends no `bindingLine` when locked, because
                        // it names how long is left. Without this the widget
                        // would show an em dash over an empty row and say
                        // nothing about why — and the iOS widget says
                        // "subscription ended" in the same slot, so the two
                        // would also disagree.
                        "locked" -> context.getString(R.string.widget_subscription_ended)
                        else -> snapshot.bindingLine
                    },
                    style = TextStyle(color = fixed(MUTED), fontSize = 11.sp),
                )
            }
            if (wide && snapshot.gauges.isNotEmpty()) {
                Spacer(GlanceModifier.defaultWeight())
                Row(modifier = GlanceModifier.fillMaxWidth()) {
                    snapshot.gauges.forEachIndexed { i, gauge ->
                        MiniGauge(gauge)
                        if (i != snapshot.gauges.lastIndex) {
                            Spacer(GlanceModifier.defaultWeight())
                        }
                    }
                }
            }
        }
    }

    /// ponytail: a bar, not the design's 270° arc. Glance has no Canvas and no
    /// vector primitives — an arc means rendering a Bitmap per resource per
    /// update, on the launcher's thread, on every widget refresh. The bar
    /// carries the same two facts (which resource, how full) at a fraction of
    /// the cost. Upgrade to a pre-rendered Bitmap set if the design review
    /// insists on parity with iOS.
    @Composable
    private fun MiniGauge(gauge: Gauge) {
        val color = resourceColor(gauge.key)
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Box(
                modifier = GlanceModifier
                    .width(34.dp)
                    .height(4.dp)
                    .cornerRadius(2.dp)
                    .background(TRACK),
            ) {
                Box(
                    modifier = GlanceModifier
                        .width((34 * gauge.fraction.coerceIn(0f, 1f)).dp)
                        .height(4.dp)
                        .cornerRadius(2.dp)
                        .background(color),
                ) {}
            }
            Spacer(GlanceModifier.height(3.dp))
            Text(gauge.tag, style = TextStyle(color = fixed(color), fontSize = 8.sp))
        }
    }
}

/** This design has one palette, so the widget uses the same colour in both
 * themes rather than a second, invented dark theme. */
private fun fixed(color: Color) = androidx.glance.unit.ColorProvider(color)

/** Triple slash on purpose — `vantera://log` parses with `log` as the host and
 * an empty path, which matches no route. See `IntentRouter._go`.
 *
 * The scheme comes from `BuildConfig` rather than being written here, because
 * it is per flavor: a hardcoded `vantera://` in a dev build opens the prod app
 * if one happens to be installed, and opens nothing if one is not. */
private fun deepLink(context: Context, path: String) =
    Intent(Intent.ACTION_VIEW, Uri.parse("${BuildConfig.DEEP_LINK_SCHEME}://$path")).apply {
        // Explicitly ours. Without this the intent goes through the chooser,
        // and a widget tap that opens a disambiguation dialog is a widget tap
        // that has failed.
        setPackage(context.packageName)
        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    }

/** The receiver `SurfaceBridge.kAndroidReceiver` names. A rename here is a
 * widget that silently stops refreshing. */
class VanteraWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = VanteraWidget()
}
