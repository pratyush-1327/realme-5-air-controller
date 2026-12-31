package dev.air5x.air5_companion

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioDeviceInfo
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.media.MediaPlayer
import android.media.audiofx.LoudnessEnhancer
import android.os.Handler
import android.os.Looper
import kotlin.math.PI
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/**
 * Stereo A2DP locator chime & boosted high-pitch loop for Left / Right / Both isolation.
 * Always refuses to play when Bluetooth audio is disconnected (never blasts phone speakers),
 * temporarily raises media volume, and restores it cleanly on stop or 30s timeout.
 */
class FinderBridge(context: Context, private val onAutoStop: () -> Unit) {
    private val appCtx = context.applicationContext
    private val main = Handler(Looper.getMainLooper())

    @Volatile private var playing = false
    private var thread: Thread? = null
    private var track: AudioTrack? = null
    private var player: MediaPlayer? = null
    private var enhancer: LoudnessEnhancer? = null
    private var savedVolume: Int? = null

    private val autoStopTask = Runnable {
        if (playing) {
            stop()
            onAutoStop()
        }
    }

    fun isPlaying(): Boolean = playing

    private fun findBtOutput(): AudioDeviceInfo? {
        val am = appCtx.getSystemService(AudioManager::class.java) ?: return null
        return am.getDevices(AudioManager.GET_DEVICES_OUTPUTS).firstOrNull {
            it.type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP ||
                it.type == AudioDeviceInfo.TYPE_BLE_HEADSET ||
                it.type == AudioDeviceInfo.TYPE_BLE_SPEAKER
        }
    }

    @Synchronized
    fun start(side: String, mode: String): String? {
        val btDev = findBtOutput()
            ?: return "Bluetooth audio is not connected to the earbuds."
        stop()

        val am = appCtx.getSystemService(AudioManager::class.java)
        if (am != null) {
            try {
                savedVolume = am.getStreamVolume(AudioManager.STREAM_MUSIC)
                am.setStreamVolume(
                    AudioManager.STREAM_MUSIC,
                    am.getStreamMaxVolume(AudioManager.STREAM_MUSIC),
                    0
                )
            } catch (_: SecurityException) {
                savedVolume = null
            }
        }

        val leftGain = if (side == "right") 0f else 1f
        val rightGain = if (side == "left") 0f else 1f

        if (mode == "high_pitch") {
            val err = startHighPitch(btDev, leftGain, rightGain)
            if (err != null) {
                restoreVolume()
                return err
            }
        } else {
            startChime(btDev, leftGain, rightGain)
        }

        playing = true
        main.postDelayed(autoStopTask, 30_000L)
        return null
    }

    private fun startHighPitch(btDev: AudioDeviceInfo, l: Float, r: Float): String? {
        return try {
            val afd = appCtx.resources.openRawResourceFd(R.raw.finder_high_pitch)
                ?: return "Finder audio resource missing."
            val mp = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build()
                )
                setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                afd.close()
                isLooping = true
                prepare()
                preferredDevice = btDev
                setVolume(l, r)
            }
            try {
                enhancer = LoudnessEnhancer(mp.audioSessionId).apply {
                    setTargetGain(300) // +3 dB
                    enabled = true
                }
            } catch (_: RuntimeException) {
                enhancer = null
            }
            mp.start()
            player = mp
            null
        } catch (e: Exception) {
            "Unable to play high-pitch tone: ${e.message}"
        }
    }

    private fun startChime(btDev: AudioDeviceInfo, lGain: Float, rGain: Float) {
        val sr = 44100
        val minBuf = AudioTrack.getMinBufferSize(
            sr, AudioFormat.CHANNEL_OUT_STEREO, AudioFormat.ENCODING_PCM_16BIT
        )
        val at = AudioTrack.Builder()
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build()
            )
            .setAudioFormat(
                AudioFormat.Builder()
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .setSampleRate(sr)
                    .setChannelMask(AudioFormat.CHANNEL_OUT_STEREO)
                    .build()
            )
            .setBufferSizeInBytes(max(minBuf, sr / 5 * 4))
            .setTransferMode(AudioTrack.MODE_STREAM)
            .build()
        at.preferredDevice = btDev
        at.setVolume(1f)
        track = at
        thread = Thread({
            val pcm = ShortArray(2048)
            var frame = 0L
            var phase = 0.0
            try {
                at.play()
                while (playing) {
                    var i = 0
                    while (i < pcm.size) {
                        val tSec = frame.toDouble() / sr
                        val cycle = tSec % 0.9
                        val on = cycle < 0.14 || (cycle in 0.22..0.36) || (cycle in 0.44..0.58)
                        var sample = 0.0
                        if (on) {
                            val freq = 2900.0 + 700.0 * ((cycle % 0.14) / 0.14)
                            phase += 2.0 * PI * freq / sr
                            if (phase > 2.0 * PI) phase -= 2.0 * PI
                            val ramp = min(1.0, tSec / 2.0)
                            sample = sin(phase) * (0.35 + 0.60 * ramp)
                        }
                        pcm[i] = (sample * lGain * 32767.0).toInt().coerceIn(-32767, 32767).toShort()
                        pcm[i + 1] = (sample * rGain * 32767.0).toInt().coerceIn(-32767, 32767).toShort()
                        frame++
                        i += 2
                    }
                    if (!playing) break
                    at.write(pcm, 0, pcm.size)
                }
            } catch (_: IllegalStateException) {}
        }, "air5-finder-tone").also { it.start() }
    }

    private fun restoreVolume() {
        val vol = savedVolume ?: return
        val am = appCtx.getSystemService(AudioManager::class.java)
        try { am?.setStreamVolume(AudioManager.STREAM_MUSIC, vol, 0) } catch (_: SecurityException) {}
        savedVolume = null
    }

    @Synchronized
    fun stop() {
        main.removeCallbacks(autoStopTask)
        val was = playing
        playing = false
        enhancer?.let {
            try { it.enabled = false; it.release() } catch (_: Exception) {}
        }
        enhancer = null
        player?.let {
            try { if (it.isPlaying) it.stop() } catch (_: Exception) {}
            it.release()
        }
        player = null
        track?.let {
            try { it.pause(); it.flush(); it.stop() } catch (_: Exception) {}
            it.release()
        }
        track = null
        thread = null
        if (was || savedVolume != null) restoreVolume()
    }
}
