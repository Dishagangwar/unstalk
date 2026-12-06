package com.unstalk.unstalk

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.os.Handler
import android.os.Looper
import kotlin.math.PI
import kotlin.math.sin

/**
 * Generates a police-style "wail" in code, so there is no audio asset to ship
 * and nothing to license. Pure maths (no Android classes): unit-testable.
 */
object SirenSynth {
    const val SAMPLE_RATE = 22050
    const val DURATION_SECONDS = 6.0 // 4 full wails (one every 1.5 s)

    /** Mono 16-bit PCM: a pitch sweeping ~600-1300 Hz, with soft fade in/out. */
    fun generate(
        sampleRate: Int = SAMPLE_RATE,
        seconds: Double = DURATION_SECONDS,
        amplitude: Double = 0.6, // headroom: never clips, never at full blast
    ): ShortArray {
        val n = (sampleRate * seconds).toInt()
        val out = ShortArray(n)
        val fadeIn = (0.05 * sampleRate).toInt().coerceAtLeast(1)
        val fadeOut = (0.4 * sampleRate).toInt().coerceAtLeast(1)
        var phase = 0.0
        for (i in 0 until n) {
            val t = i.toDouble() / sampleRate
            val freq = 950.0 + 350.0 * sin(2 * PI * t / 1.5 - PI / 2) // starts low, wails up/down
            phase += 2 * PI * freq / sampleRate
            val tone = (sin(phase) + 0.35 * sin(2 * phase) + 0.15 * sin(3 * phase)) / 1.5
            val env = minOf(1.0, i.toDouble() / fadeIn, (n - 1 - i).toDouble() / fadeOut)
            out[i] = (tone * env * amplitude * Short.MAX_VALUE).toInt().toShort()
        }
        return out
    }
}

/**
 * Plays the siren once, briefly, alongside the intervention card.
 *
 * Considerate by design: skipped when the phone is on silent/vibrate, follows
 * the media volume, ducks other audio instead of stopping it, stops itself
 * after a few seconds, and can be stopped instantly by the card.
 * Call from the main thread only.
 */
class SirenPlayer(private val context: Context) {

    private val handler = Handler(Looper.getMainLooper())
    private var track: AudioTrack? = null
    private var focusRequest: AudioFocusRequest? = null
    private val autoStop = Runnable { stop() }

    val isPlaying: Boolean get() = track != null

    /** @return true if sound actually started (false when muted/silent or on error). */
    fun start(): Boolean {
        if (track != null) return true
        val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        if (audio.ringerMode != AudioManager.RINGER_MODE_NORMAL) return false

        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        val samples = SirenSynth.generate()

        return try {
            val t = AudioTrack.Builder()
                .setAudioAttributes(attrs)
                .setAudioFormat(
                    AudioFormat.Builder()
                        .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                        .setSampleRate(SirenSynth.SAMPLE_RATE)
                        .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                        .build()
                )
                .setBufferSizeInBytes(samples.size * 2)
                .setTransferMode(AudioTrack.MODE_STATIC)
                .build()
            t.write(samples, 0, samples.size)

            focusRequest = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
                .setAudioAttributes(attrs)
                .build()
                .also { audio.requestAudioFocus(it) }

            t.play()
            track = t
            handler.postDelayed(autoStop, (SirenSynth.DURATION_SECONDS * 1000).toLong() + 300)
            true
        } catch (e: Exception) {
            stop()
            false
        }
    }

    fun stop() {
        handler.removeCallbacks(autoStop)
        track?.let {
            try {
                it.stop()
            } catch (e: IllegalStateException) {
                // already stopped
            }
            it.release()
        }
        track = null
        focusRequest?.let {
            (context.getSystemService(Context.AUDIO_SERVICE) as AudioManager)
                .abandonAudioFocusRequest(it)
        }
        focusRequest = null
    }
}
