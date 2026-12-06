package com.unstalk.unstalk

import org.junit.Assert.assertEquals
import org.junit.Test

class EventCodecTest {

    @Test fun emptyParsesToNothing() = assertEquals(emptyList<LoggedEvent>(), EventCodec.parse(""))

    @Test fun appendThenParseRoundTrips() {
        var raw = ""
        raw = EventCodec.append(raw, 1000L, EventType.SHOWN)
        raw = EventCodec.append(raw, 2000L, EventType.PAUSE_STARTED)
        assertEquals(
            listOf(LoggedEvent(1000L, "SHOWN"), LoggedEvent(2000L, "PAUSE_STARTED")),
            EventCodec.parse(raw)
        )
    }

    @Test fun corruptLinesAreSkippedNotFatal() {
        val raw = "garbage\n123|SHOWN\n|NOTYPE\nabc|SHOWN\n456|"
        assertEquals(listOf(LoggedEvent(123L, "SHOWN")), EventCodec.parse(raw))
    }

    @Test fun keepsOnlyTheNewestEvents() {
        var raw = ""
        for (i in 1..(EventCodec.MAX_EVENTS + 5)) {
            raw = EventCodec.append(raw, i.toLong(), EventType.SHOWN)
        }
        val events = EventCodec.parse(raw)
        assertEquals(EventCodec.MAX_EVENTS, events.size)
        assertEquals(6L, events.first().timestampMs) // oldest 5 dropped
        assertEquals((EventCodec.MAX_EVENTS + 5).toLong(), events.last().timestampMs)
    }
}
