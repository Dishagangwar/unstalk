package com.unstalk.unstalk

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.ApplicationInfo
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

/**
 * Watches Instagram's search box and shows the Unstalk reminder when the user
 * types a username from their avoid-list.
 *
 * Detection runs entirely on the device. The service reads only the focused
 * search field, and only text typed there is compared; nothing from
 * Instagram's screens is stored or sent anywhere.
 */
class UnstalkAccessibilityService : AccessibilityService() {

    companion object {
        private const val TAG = "UnstalkDetection"
        private const val INSTAGRAM_PACKAGE = "com.instagram.android"

        // IDs of Instagram's real search box, taken from device Logcat.
        // Seen and deliberately EXCLUDED: search_bar_real_field (DM screen),
        // layout_comment_thread_edittext_multiline (comments).
        private val SEARCH_FIELD_IDS = setOf(
            "com.instagram.android:id/action_bar_search_edit_text"
        )
    }

    private val handler = Handler(Looper.getMainLooper())
    private var pendingUsernameCheck: Runnable? = null

    // One trigger per search attempt: true = ready to fire on the next match.
    private var armed = true

    // Loaded from TargetStore; refreshed whenever Flutter changes the list.
    private var matcher = TargetMatcher(emptyList())
    private var protectionOn = true

    private val prefsListener =
        SharedPreferences.OnSharedPreferenceChangeListener { _, _ -> reloadConfig() }

    // Logging is debug-only: release builds never write what the user types
    // or anything from Instagram's screens to Logcat.
    private val isDebuggable: Boolean by lazy {
        (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
    }

    private fun debugLog(message: String) {
        if (isDebuggable) Log.d(TAG, message)
    }

    private val siren = SirenPlayer(this)

    private val overlay = InterventionOverlay(
        context = this,
        log = { debugLog(it) },
        onTakeMeBack = { leaveSearch() },
        record = { EventLog.record(this, it) },
        onShown = { if (TargetStore.isSirenEnabled(this)) siren.start() },
        onSilence = { siren.stop() }
    )

    override fun onServiceConnected() {
        super.onServiceConnected()
        reloadConfig()
        TargetStore.prefs(this).registerOnSharedPreferenceChangeListener(prefsListener)
    }

    private fun reloadConfig() {
        val targets = TargetStore.getTargets(this)
        matcher = TargetMatcher(targets)
        protectionOn = TargetStore.isProtectionOn(this)
        // Count only: never log the usernames themselves.
        debugLog("CONFIG_RELOADED targets=${targets.size} protection=$protectionOn")
    }

    // "Take me back": press Back to close the keyboard, then again if the
    // search box is still focused, so the user actually leaves the search.
    private fun leaveSearch() {
        performGlobalAction(GLOBAL_ACTION_BACK)
        handler.postDelayed({
            if (findFocusedSearchField(rootInActiveWindow) != null) {
                performGlobalAction(GLOBAL_ACTION_BACK)
            }
        }, 400)
    }

    private fun cancelPendingCheck() {
        pendingUsernameCheck?.let { handler.removeCallbacks(it) }
        pendingUsernameCheck = null
    }

    override fun onUnbind(intent: Intent?): Boolean {
        TargetStore.prefs(this).unregisterOnSharedPreferenceChangeListener(prefsListener)
        overlay.dismiss("service_unbound")
        siren.stop()
        cancelPendingCheck()
        armed = true
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        overlay.dismiss("service_destroyed")
        siren.stop()
        cancelPendingCheck()
        super.onDestroy()
    }

    // Focused editable node whose view ID is a known search field, else null.
    // Iterative walk, so no deep recursion; getChild may return null for stale nodes.
    private fun findFocusedSearchField(root: AccessibilityNodeInfo?): AccessibilityNodeInfo? {
        if (root == null) return null
        val stack = ArrayDeque<AccessibilityNodeInfo>()
        stack.add(root)
        while (stack.isNotEmpty()) {
            val node = stack.removeLast()
            if (node.isFocused && node.isEditable &&
                node.viewIdResourceName in SEARCH_FIELD_IDS
            ) return node
            for (i in 0 until node.childCount) {
                node.getChild(i)?.let { stack.add(it) }
            }
        }
        return null
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return

        // Only observe Instagram events
        if (event.packageName?.toString() != INSTAGRAM_PACKAGE) return

        // Content-changed (2048) events can arrive ~10/sec; don't log them
        if (event.eventType != AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED) {
            debugLog("EVENT type=${event.eventType} class=${event.className}")
        }

        // Returning to Instagram (or a new screen opening) is a new search attempt.
        // We never see other apps (packageNames filter), so this is our only
        // signal that the user left and came back.
        if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            armed = true
            debugLog("REARMED_ON_WINDOW_STATE_CHANGE class=${event.className}")
        }

        checkUsernameWithDebounce(
            restartTimer = event.eventType != AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
        )
    }

    override fun onInterrupt() {
        debugLog("Accessibility service interrupted")
    }

    // restartTimer=false (noisy content-changed events): if a check is already
    // scheduled, leave it alone so a constant event stream can't starve it.
    private fun checkUsernameWithDebounce(restartTimer: Boolean) {
        if (!restartTimer && pendingUsernameCheck != null) return

        pendingUsernameCheck?.let { handler.removeCallbacks(it) }

        val task = Runnable {
            pendingUsernameCheck = null

            // Protection switched off in the app: do nothing at all.
            if (!protectionOn) {
                overlay.dismiss("protection_off")
                armed = true
                return@Runnable
            }

            val root = rootInActiveWindow

            // Gate 1: the window must still be Instagram (user may have left in 500 ms)
            if (root?.packageName?.toString() != INSTAGRAM_PACKAGE) {
                overlay.dismiss("instagram_not_in_front")
                armed = true
                return@Runnable
            }

            // Gate 2: only the real search field counts (not DMs, comments, captions...)
            val searchField = findFocusedSearchField(root)
            if (searchField == null) {
                debugLog("NO_FOCUSED_SEARCH_FIELD")
                overlay.dismiss("search_field_lost_focus")
                armed = true
                return@Runnable
            }

            // Hint text ("Search") is not user input
            val searchText =
                if (searchField.isShowingHintText) "" else searchField.text?.toString().orEmpty()

            if (matcher.matches(searchText)) {
                if (armed) {
                    armed = false
                    debugLog("TARGET_USERNAME_MATCHED_IN_SEARCH")
                    overlay.show()
                } else {
                    debugLog("MATCH_SUPPRESSED_ALREADY_TRIGGERED")
                }
            } else {
                armed = true
            }
        }

        pendingUsernameCheck = task
        handler.postDelayed(task, 500)
    }
}
