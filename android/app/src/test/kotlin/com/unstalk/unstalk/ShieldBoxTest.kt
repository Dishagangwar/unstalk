package com.unstalk.unstalk

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class ShieldBoxTest {
    private val row = ShieldBox(0, 500, 1080, 650)

    @Test fun rowInTheListIsUnchanged() =
        assertEquals(row, row.clippedBetween(200, 1500))

    @Test fun neverReachesIntoTheKeyboard() =
        assertEquals(ShieldBox(0, 500, 1080, 600), row.clippedBetween(200, 600))

    @Test fun neverCoversTheSearchBox() =
        assertEquals(ShieldBox(0, 550, 1080, 650), row.clippedBetween(550, 1500))

    @Test fun rowFullyHiddenGetsNoShield() {
        assertNull(row.clippedBetween(200, 500))
        assertNull(row.clippedBetween(650, 1500))
        assertNull(ShieldBox(10, 500, 10, 650).clippedBetween(200, 1500))
    }
}
