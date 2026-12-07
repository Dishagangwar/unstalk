package com.unstalk.unstalk

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class TargetMatcherTest {

    private val matcher = TargetMatcher(listOf("ritisha.kh"))

    @Test fun exactMatch() = assertTrue(matcher.matches("ritisha.kh"))
    @Test fun caseInsensitive() = assertTrue(matcher.matches("Ritisha.KH"))
    @Test fun atPrefix() = assertTrue(matcher.matches("@ritisha.kh"))
    @Test fun surroundingSpaces() = assertTrue(matcher.matches("  ritisha.kh  "))

    @Test fun partialTypingDoesNotMatch() {
        assertFalse(matcher.matches("riti"))
        assertFalse(matcher.matches("ritisha."))
        assertFalse(matcher.matches("ritisha.k"))
    }

    @Test fun deletionBackToPartialDoesNotMatch() {
        assertTrue(matcher.matches("ritisha.kh"))
        assertFalse(matcher.matches("ritisha.k"))
    }

    @Test fun longerUsernamesDoNotMatch() {
        assertFalse(matcher.matches("ritisha.kh2"))
        assertFalse(matcher.matches("ritisha.kh_"))
        assertFalse(matcher.matches("xritisha.kh"))
        assertFalse(matcher.matches("ritisha.kh."))
    }

    @Test fun emptyAndBlank() {
        assertFalse(matcher.matches(""))
        assertFalse(matcher.matches("   "))
    }

    @Test fun noTargetsNeverMatches() =
        assertFalse(TargetMatcher(emptyList()).matches("ritisha.kh"))

    @Test fun multipleTargets() {
        val m = TargetMatcher(listOf("ritisha.kh", "@Someone_Else"))
        assertTrue(m.matches("someone_else"))
        assertTrue(m.matches("ritisha.kh"))
        assertFalse(m.matches("someone"))
    }

    @Test fun tappedLabelMustBeExactlyTheUsername() {
        val m = TargetMatcher(listOf("ritisha.kh"))
        assertTrue(m.isUsername("ritisha.kh"))
        assertTrue(m.isUsername(" @Ritisha.KH "))
        assertFalse(m.isUsername("ritisha"))
        assertFalse(m.isUsername("ritisha.kh2"))
        assertFalse(m.isUsername("Followed by ritisha.kh"))
        assertFalse(m.isUsername(""))
    }
}
