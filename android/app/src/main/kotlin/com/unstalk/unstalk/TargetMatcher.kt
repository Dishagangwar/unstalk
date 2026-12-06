package com.unstalk.unstalk

/**
 * Pure Kotlin (no Android classes) so it can be unit-tested on the JVM.
 *
 * Matches when the typed search text contains a target username as a whole
 * username: not as part of a longer one (ritisha.kh2, xritisha.kh).
 * Case-insensitive; an optional leading "@" is allowed.
 */
class TargetMatcher(targets: Collection<String>) {

    private val patterns: List<Regex> = targets
        .map { it.trim().removePrefix("@").lowercase() }
        .filter { it.isNotEmpty() }
        .map { Regex("(?<![a-z0-9._])@?${Regex.escape(it)}(?![a-z0-9._])") }

    fun matches(searchText: String): Boolean {
        val text = searchText.trim().lowercase()
        return patterns.any { it.containsMatchIn(text) }
    }
}
