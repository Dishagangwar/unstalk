package com.unstalk.unstalk

import kotlin.math.abs
import kotlin.math.sqrt
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class SirenSynthTest {

    private val samples = SirenSynth.generate()

    @Test fun lengthMatchesDuration() =
        assertEquals((SirenSynth.SAMPLE_RATE * SirenSynth.DURATION_SECONDS).toInt(), samples.size)

    @Test fun neverClipsAndKeepsHeadroom() {
        val peak = samples.maxOf { abs(it.toInt()) }
        assertTrue("peak $peak too loud", peak <= (0.62 * Short.MAX_VALUE).toInt())
    }

    @Test fun isActuallyAudible() {
        val rms = sqrt(samples.sumOf { it.toDouble() * it } / samples.size)
        assertTrue("rms $rms is near silence", rms > 3000)
    }

    @Test fun fadesInAndOutWithoutClicks() {
        assertEquals(0, samples.first().toInt())
        assertTrue(abs(samples.last().toInt()) < 200)
    }

    @Test fun pitchActuallySweeps() {
        // Count zero crossings in two windows: a rising vs a falling pitch must differ.
        fun crossings(from: Int, len: Int) =
            (from + 1 until from + len).count { (samples[it - 1] < 0) != (samples[it] < 0) }
        val sr = SirenSynth.SAMPLE_RATE
        val low = crossings(0, sr / 10)                       // start: lowest pitch
        val high = crossings((0.75 * sr).toInt(), sr / 10)    // half cycle later: highest pitch
        assertTrue("expected higher pitch later ($low vs $high)", high > low)
    }
}
