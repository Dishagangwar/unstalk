package com.unstalk.unstalk

/** A screen rectangle in pixels. Pure Kotlin so the clipping is unit-testable. */
data class ShieldBox(val left: Int, val top: Int, val right: Int, val bottom: Int) {

    /**
     * Keeps only the part below the search box and above the keyboard, so a
     * shield can never block typing. Null when nothing usable is left.
     */
    fun clippedBetween(topLimit: Int, bottomLimit: Int): ShieldBox? {
        val t = maxOf(top, topLimit)
        val b = minOf(bottom, bottomLimit)
        return if (right > left && b > t) copy(top = t, bottom = b) else null
    }
}
