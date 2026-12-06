package com.unstalk.unstalk

import android.content.Context
import android.content.SharedPreferences

/**
 * On-device store for the user's avoid-list and the protection switch.
 *
 * Flutter writes it through the MethodChannel; the accessibility service reads
 * it directly, so a detection never needs the network. (Firebase will later
 * sync this same list; it won't be needed per detection.)
 *
 * Usernames can't contain a newline, so a newline-joined string keeps the
 * user's ordering, which a StringSet would not.
 */
object TargetStore {
    private const val PREFS = "unstalk_local"
    private const val KEY_TARGETS = "targets"
    private const val KEY_PROTECTION = "protection_on"
    private const val KEY_SINCE = "protection_since_ms"
    private const val KEY_SIREN = "siren_on"

    fun prefs(context: Context): SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun getTargets(context: Context): List<String> =
        prefs(context).getString(KEY_TARGETS, "").orEmpty()
            .split('\n')
            .filter { it.isNotBlank() }

    fun setTargets(context: Context, targets: List<String>) {
        val clean = targets.map { it.trim() }.filter { it.isNotEmpty() && '\n' !in it }
        val edit = prefs(context).edit().putString(KEY_TARGETS, clean.joinToString("\n"))
        // Protection only "counts" while there is something to protect.
        if (clean.isEmpty()) {
            edit.putLong(KEY_SINCE, 0L)
        } else if (isProtectionOn(context) && getProtectionSince(context) == 0L) {
            edit.putLong(KEY_SINCE, System.currentTimeMillis())
        }
        edit.apply()
    }

    /** Epoch millis when the current protected period began, or 0 if not protecting. */
    fun getProtectionSince(context: Context): Long =
        prefs(context).getLong(KEY_SINCE, 0L)

    fun isSirenEnabled(context: Context): Boolean =
        prefs(context).getBoolean(KEY_SIREN, true)

    fun setSirenEnabled(context: Context, on: Boolean) {
        prefs(context).edit().putBoolean(KEY_SIREN, on).apply()
    }

    fun isProtectionOn(context: Context): Boolean =
        prefs(context).getBoolean(KEY_PROTECTION, true)

    fun setProtection(context: Context, on: Boolean) {
        val edit = prefs(context).edit().putBoolean(KEY_PROTECTION, on)
        if (!on) {
            edit.putLong(KEY_SINCE, 0L)
        } else if (getProtectionSince(context) == 0L && getTargets(context).isNotEmpty()) {
            edit.putLong(KEY_SINCE, System.currentTimeMillis())
        }
        edit.apply()
    }
}
