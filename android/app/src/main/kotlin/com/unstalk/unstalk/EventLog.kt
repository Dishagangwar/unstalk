package com.unstalk.unstalk

import android.content.Context

object EventType {
    const val SHOWN = "SHOWN"                       // card appeared (a target was searched)
    const val PAUSE_STARTED = "PAUSE_STARTED"
    const val PAUSE_COMPLETED = "PAUSE_COMPLETED"
    const val TAKE_ME_BACK = "TAKE_ME_BACK"
    const val CONTINUE_ANYWAY = "CONTINUE_ANYWAY"
    const val WALKED_AWAY = "WALKED_AWAY"           // user left the search while the card showed
}

data class LoggedEvent(val timestampMs: Long, val type: String)

/**
 * Pure encode/decode (no Android classes) so it can be unit-tested on the JVM.
 * One event per line: "<epochMillis>|<TYPE>". Deliberately holds NO username or
 * any Instagram content: only when something happened and what the user chose.
 */
object EventCodec {
    const val MAX_EVENTS = 3000

    fun parse(raw: String): List<LoggedEvent> =
        raw.lineSequence().mapNotNull { line ->
            val bar = line.indexOf('|')
            if (bar <= 0) return@mapNotNull null
            val ts = line.substring(0, bar).toLongOrNull() ?: return@mapNotNull null
            val type = line.substring(bar + 1).trim()
            if (type.isEmpty()) null else LoggedEvent(ts, type)
        }.toList()

    /** Appends one event and keeps only the newest [MAX_EVENTS]. */
    fun append(raw: String, timestampMs: Long, type: String): String =
        (parse(raw) + LoggedEvent(timestampMs, type))
            .takeLast(MAX_EVENTS)
            .joinToString("\n") { "${it.timestampMs}|${it.type}" }
}

/** On-device history of interventions. Never leaves the phone in this phase. */
object EventLog {
    private const val PREFS = "unstalk_events"
    private const val KEY = "events"

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    @Synchronized
    fun record(context: Context, type: String, nowMs: Long = System.currentTimeMillis()) {
        val p = prefs(context)
        p.edit().putString(KEY, EventCodec.append(p.getString(KEY, "").orEmpty(), nowMs, type)).apply()
    }

    @Synchronized
    fun all(context: Context): List<LoggedEvent> =
        EventCodec.parse(prefs(context).getString(KEY, "").orEmpty())

    @Synchronized
    fun clear(context: Context) {
        prefs(context).edit().remove(KEY).apply()
    }
}
