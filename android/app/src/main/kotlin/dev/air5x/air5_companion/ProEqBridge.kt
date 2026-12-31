package dev.air5x.air5_companion

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.audiofx.AudioEffect
import android.media.audiofx.DynamicsProcessing
import android.os.Build
import org.json.JSONArray
import kotlin.math.max
import kotlin.math.min
import kotlin.math.round

/**
 * 10-band phone-side DSP equalizer using Android DynamicsProcessing (API 28+).
 * Zero external dependencies, 100% offline.
 */
class ProEqBridge(context: Context) {
    companion object {
        const val BAND_COUNT = 10
        val BAND_LABELS = listOf("31", "62", "125", "250", "500", "1k", "2k", "4k", "8k", "16k")
        private val BAND_CUTOFFS = floatArrayOf(
            44f, 88f, 177f, 355f, 710f, 1420f, 2840f, 5680f, 11360f, 20000f
        )

        data class Preset(
            val id: String,
            val name: String,
            val tag: String,
            val desc: String,
            val preampDb: Float,
            val gains: FloatArray
        )

        val PRESETS = listOf(
            Preset(
                "air5_fix", "Air 5 Fix", "Recommended",
                "Tightens 250 Hz upper-bass warmth and lifts vocal clarity & air on the 12.4 mm driver.",
                -3.0f, floatArrayOf(2.0f, 1.0f, -1.0f, -2.5f, 0.0f, 1.0f, 2.0f, 2.5f, 1.5f, 2.0f)
            ),
            Preset(
                "poweramp_techno", "Club & Techno", "Punchy",
                "Deep kick impact, tight sub-bass rumble, and crisp hi-hats.",
                -5.5f, floatArrayOf(5.5f, 4.0f, 1.5f, -1.5f, -1.0f, 0.0f, 1.5f, 3.5f, 4.0f, 3.5f)
            ),
            Preset(
                "clean_bass", "Clean Sub-Bass", "Bass",
                "Physical sub-bass extension with 250 Hz cut so vocals stay clean.",
                -6.0f, floatArrayOf(6.0f, 4.5f, 1.0f, -2.0f, -0.5f, 0.5f, 1.5f, 2.0f, 1.5f, 1.5f)
            ),
            Preset(
                "vocal_clarity", "Vocal Clarity", "Vocals",
                "Brings singers, acoustic strings, and podcasts right to the front.",
                -3.5f, floatArrayOf(-1.0f, -0.5f, -1.0f, -1.5f, 1.0f, 2.5f, 3.5f, 2.5f, 0.5f, -1.0f)
            ),
            Preset(
                "rock_live", "Rock / Live", "Detail",
                "Adds kick punch, guitar bite, and lively cymbals without harshness.",
                -3.5f, floatArrayOf(3.5f, 2.5f, 0.5f, -1.5f, -0.5f, 0.5f, 2.5f, 3.5f, 2.5f, 1.5f)
            ),
            Preset(
                "harman", "Harman Target", "Balanced",
                "Smooth sub-bass shelf, natural midrange, and gentle treble sparkle.",
                -3.5f, floatArrayOf(3.5f, 2.5f, 0.5f, -1.0f, 0.0f, 0.5f, 2.0f, 2.5f, 1.0f, 1.5f)
            ),
            Preset(
                "late_night", "Late-Night Smooth", "Warm",
                "Softens sharp treble for relaxed, fatigue-free long sessions.",
                -2.5f, floatArrayOf(2.5f, 1.5f, 0.5f, 0.0f, 0.5f, 0.5f, 0.0f, -1.5f, -2.5f, -3.5f)
            ),
            Preset(
                "flat", "Flat", "Neutral",
                "Zero boost across all 10 bands — untouched reference signal.",
                0.0f, FloatArray(10)
            )
        )
    }

    private val appCtx = context.applicationContext
    private val prefs = appCtx.getSharedPreferences("air5_prefs", Context.MODE_PRIVATE)

    private var enabled = false
    private var globalMode = true
    private var limiterEnabled = true
    private var onlyWhenConnected = true
    private var autoFlatten = true
    private var budsConnected = false
    private var activePresetId = "air5_fix"
    private var preampDb = -3.0f
    private val gains = FloatArray(BAND_COUNT)
    private var lastError: String? = null

    private val knownSessions = mutableSetOf<Int>()
    private val effects = mutableMapOf<Int, DynamicsProcessing>()

    private val sessionReceiver = object : BroadcastReceiver() {
        override fun onReceive(ctx: Context?, intent: Intent?) {
            val sid = intent?.getIntExtra(AudioEffect.EXTRA_AUDIO_SESSION, -1) ?: -1
            if (sid <= 0) return
            when (intent?.action) {
                AudioEffect.ACTION_OPEN_AUDIO_EFFECT_CONTROL_SESSION -> {
                    knownSessions += sid
                    if (shouldProcess() && !globalMode) attach(sid)
                }
                AudioEffect.ACTION_CLOSE_AUDIO_EFFECT_CONTROL_SESSION -> {
                    knownSessions -= sid
                    detach(sid)
                }
            }
        }
    }

    init {
        load()
        val filter = IntentFilter().apply {
            addAction(AudioEffect.ACTION_OPEN_AUDIO_EFFECT_CONTROL_SESSION)
            addAction(AudioEffect.ACTION_CLOSE_AUDIO_EFFECT_CONTROL_SESSION)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            appCtx.registerReceiver(sessionReceiver, filter, Context.RECEIVER_EXPORTED)
        } else {
            @Suppress("DEPRECATION")
            appCtx.registerReceiver(sessionReceiver, filter)
        }
        reconcile()
    }

    private fun load() {
        enabled = prefs.getBoolean("proeq_enabled", false)
        globalMode = prefs.getBoolean("proeq_global", true)
        limiterEnabled = prefs.getBoolean("proeq_limiter", true)
        onlyWhenConnected = prefs.getBoolean("proeq_only_connected", true)
        autoFlatten = prefs.getBoolean("proeq_auto_flatten", true)
        activePresetId = prefs.getString("proeq_preset", "air5_fix") ?: "air5_fix"
        preampDb = prefs.getFloat("proeq_preamp", -3.0f).coerceIn(-12f, 6f)

        val saved = prefs.getString("proeq_gains", null)
        var loaded = false
        if (!saved.isNullOrEmpty()) {
            try {
                val arr = JSONArray(saved)
                if (arr.length() == BAND_COUNT) {
                    for (i in 0 until BAND_COUNT) {
                        gains[i] = arr.getDouble(i).toFloat().coerceIn(-12f, 12f)
                    }
                    loaded = true
                }
            } catch (_: Exception) {}
        }
        if (!loaded) {
            PRESETS[0].gains.copyInto(gains)
            preampDb = PRESETS[0].preampDb
        }
    }

    private fun save() {
        val arr = JSONArray()
        for (g in gains) arr.put(roundHalf(g).toDouble())
        prefs.edit()
            .putBoolean("proeq_enabled", enabled)
            .putBoolean("proeq_global", globalMode)
            .putBoolean("proeq_limiter", limiterEnabled)
            .putBoolean("proeq_only_connected", onlyWhenConnected)
            .putBoolean("proeq_auto_flatten", autoFlatten)
            .putString("proeq_preset", activePresetId)
            .putFloat("proeq_preamp", preampDb)
            .putString("proeq_gains", arr.toString())
            .apply()
    }

    private fun shouldProcess(): Boolean = enabled && (!onlyWhenConnected || budsConnected)

    fun setBudsConnected(connected: Boolean) {
        budsConnected = connected
        reconcile()
    }

    fun setEnabled(on: Boolean): Map<String, Any?> {
        enabled = on
        save()
        reconcile()
        return stateMap()
    }

    fun setBand(index: Int, db: Float): Map<String, Any?> {
        if (index in 0 until BAND_COUNT) {
            gains[index] = roundHalf(db.coerceIn(-12f, 12f))
            activePresetId = "custom"
            save()
            pushParams()
        }
        return stateMap()
    }

    fun setPreamp(db: Float): Map<String, Any?> {
        preampDb = roundHalf(db.coerceIn(-12f, 6f))
        save()
        pushParams()
        return stateMap()
    }

    fun applyPreset(id: String): Map<String, Any?> {
        val p = PRESETS.firstOrNull { it.id == id } ?: return stateMap()
        activePresetId = p.id
        preampDb = p.preampDb
        p.gains.copyInto(gains)
        save()
        pushParams()
        return stateMap()
    }

    fun autoPreamp(): Map<String, Any?> {
        val maxBoost = gains.maxOrNull() ?: 0f
        preampDb = roundHalf((-max(0f, maxBoost)).coerceIn(-12f, 0f))
        save()
        pushParams()
        return stateMap()
    }

    fun setOption(key: String, value: Boolean): Map<String, Any?> {
        when (key) {
            "global" -> {
                globalMode = value
                releaseAll()
            }
            "limiter" -> limiterEnabled = value
            "only_connected" -> onlyWhenConnected = value
            "auto_flatten" -> autoFlatten = value
        }
        save()
        reconcile()
        return stateMap()
    }

    private fun reconcile() {
        lastError = null
        if (!shouldProcess()) {
            releaseAll()
            return
        }
        val targets = if (globalMode) listOf(0) else knownSessions.toList()
        for (sid in effects.keys.toList()) {
            if (sid !in targets) detach(sid)
        }
        for (sid in targets) {
            if (sid !in effects) attach(sid) else pushParams()
        }
    }

    private fun attach(sessionId: Int) {
        try {
            val cfg = DynamicsProcessing.Config.Builder(
                DynamicsProcessing.VARIANT_FAVOR_FREQUENCY_RESOLUTION,
                1,
                true, BAND_COUNT,
                false, 0,
                false, 0,
                true
            ).build()
            val dp = DynamicsProcessing(0, sessionId, cfg)
            applyToEffect(dp)
            dp.enabled = true
            effects[sessionId] = dp
            lastError = null
        } catch (e: RuntimeException) {
            lastError = "DSP unavailable on this device: ${e.message}"
        }
    }

    private fun detach(sessionId: Int) {
        val dp = effects.remove(sessionId) ?: return
        try {
            dp.enabled = false
            dp.release()
        } catch (_: RuntimeException) {}
    }

    private fun releaseAll() {
        for (sid in effects.keys.toList()) detach(sid)
    }

    private fun pushParams() {
        for (dp in effects.values) {
            try {
                applyToEffect(dp)
            } catch (_: RuntimeException) {}
        }
    }

    private fun applyToEffect(dp: DynamicsProcessing) {
        dp.setInputGainAllChannelsTo(preampDb)
        val eq = dp.getPreEqByChannelIndex(0)
        eq.isEnabled = true
        for (i in 0 until BAND_COUNT) {
            val band = DynamicsProcessing.EqBand(true, BAND_CUTOFFS[i], gains[i])
            eq.setBand(i, band)
        }
        dp.setPreEqAllChannelsTo(eq)

        val lim = dp.getLimiterByChannelIndex(0)
        lim.isEnabled = limiterEnabled
        lim.threshold = -1.0f
        lim.ratio = 10.0f
        lim.attackTime = 1.0f
        lim.releaseTime = 60.0f
        lim.postGain = 0.0f
        dp.setLimiterAllChannelsTo(lim)
    }

    fun stateMap(): Map<String, Any?> {
        val peak = (gains.maxOrNull() ?: 0f) + preampDb
        val presetName = if (activePresetId == "custom") {
            "Custom"
        } else {
            PRESETS.firstOrNull { it.id == activePresetId }?.name ?: "Custom"
        }
        return mapOf(
            "enabled" to enabled,
            "active" to (shouldProcess() && effects.isNotEmpty()),
            "waitingForBuds" to (enabled && onlyWhenConnected && !budsConnected),
            "shouldFlatten" to (enabled && autoFlatten && shouldProcess()),
            "globalMode" to globalMode,
            "limiter" to limiterEnabled,
            "onlyConnected" to onlyWhenConnected,
            "autoFlatten" to autoFlatten,
            "presetId" to activePresetId,
            "presetName" to presetName,
            "preampDb" to preampDb.toDouble(),
            "peakDb" to peak.toDouble(),
            "headroomOk" to (peak <= 0.05f),
            "labels" to BAND_LABELS,
            "gains" to gains.map { it.toDouble() },
            "error" to lastError,
            "presets" to PRESETS.map {
                mapOf(
                    "id" to it.id,
                    "name" to it.name,
                    "tag" to it.tag,
                    "desc" to it.desc,
                    "preampDb" to it.preampDb.toDouble(),
                    "gains" to it.gains.map { g -> g.toDouble() }
                )
            }
        )
    }

    fun release() {
        releaseAll()
        try { appCtx.unregisterReceiver(sessionReceiver) } catch (_: Exception) {}
    }

    private fun roundHalf(v: Float): Float = round(v * 2f) / 2f
}
