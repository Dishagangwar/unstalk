package com.unstalk.unstalk

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.ApplicationInfo
import android.graphics.Rect
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.view.accessibility.AccessibilityWindowInfo

/**
 * Watches Instagram search and shows the Unstalk reminder when the user types a
 * username from their avoid-list, or taps it in the search results.
 *
 * Detection runs entirely on the device. The service compares the text of the
 * search field, and the labels of an item tapped on the search screen; nothing
 * from Instagram's screens is stored or sent anywhere.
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

    // Whether the last check saw the search box (focused or not).
    private var searchScreenVisible = false

    // True while the card on screen came from a tapped search result. The tap
    // opens a profile, so losing the search box must not close that card.
    private var cardFromTap = false

    // Search text for which the reminder was already shown: after "Continue
    // anyway", suggestions stay tappable until the text or screen changes.
    private var allowedQuery: String? = null
    private var pendingShieldUpdate: Runnable? = null
    private val shields = SuggestionShields(
        service = this,
        onTap = { onShieldTapped() },
        log = { debugLog(it) }
    )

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
        shields.clear() // rebuilt from the new list on the next Instagram event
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
        removeShields()
        siren.stop()
        cancelPendingCheck()
        armed = true
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        overlay.dismiss("service_destroyed")
        removeShields()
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

    // Visits at most [limit] nodes under [root], stopping when [visit] returns true.
    private fun anyNode(
        root: AccessibilityNodeInfo?,
        limit: Int,
        visit: (AccessibilityNodeInfo) -> Boolean
    ): Boolean {
        if (root == null) return false
        val stack = ArrayDeque<AccessibilityNodeInfo>()
        stack.add(root)
        var seen = 0
        while (stack.isNotEmpty() && seen < limit) {
            val node = stack.removeLast()
            seen++
            if (visit(node)) return true
            for (i in 0 until node.childCount) {
                node.getChild(i)?.let { stack.add(it) }
            }
        }
        return false
    }

    private fun hasSearchField(root: AccessibilityNodeInfo?): Boolean =
        anyNode(root, 2000) { it.viewIdResourceName in SEARCH_FIELD_IDS }

    private fun searchFieldOn(root: AccessibilityNodeInfo): AccessibilityNodeInfo? =
        SEARCH_FIELD_IDS.firstNotNullOfOrNull { id ->
            root.findAccessibilityNodeInfosByViewId(id).firstOrNull { it.isVisibleToUser }
        }

    private fun queryOf(field: AccessibilityNodeInfo?): String =
        if (field == null || field.isShowingHintText) ""
        else field.text?.toString().orEmpty().trim().lowercase()

    // Not restarted while pending, so a stream of events can't starve it.
    private fun scheduleShieldUpdate(delayMs: Long) {
        if (pendingShieldUpdate != null) return
        val task = Runnable {
            pendingShieldUpdate = null
            updateShields()
        }
        pendingShieldUpdate = task
        handler.postDelayed(task, delayMs)
    }

    private fun removeShields() {
        pendingShieldUpdate?.let { handler.removeCallbacks(it) }
        pendingShieldUpdate = null
        shields.clear()
    }

    private fun updateShields() {
        if (shields.isPressed) {
            scheduleShieldUpdate(100)
            return
        }
        if (!protectionOn || overlay.isShowing) {
            shields.clear()
            return
        }
        val root = rootInActiveWindow
        val field = root
            ?.takeIf { it.packageName?.toString() == INSTAGRAM_PACKAGE }
            ?.let { searchFieldOn(it) }
        if (root == null || field == null) {
            allowedQuery = null
            shields.clear()
            return
        }
        if (queryOf(field) == allowedQuery) {
            shields.clear()
            return
        }
        allowedQuery = null
        shields.show(matchingRows(root, field))

        // Leaving Instagram sends us no event, so keep checking while shields
        // are up: they must never linger over another app.
        if (shields.isActive) scheduleShieldUpdate(300)
    }

    // Screen areas of search results whose label is a username on the list.
    private fun matchingRows(
        root: AccessibilityNodeInfo,
        field: AccessibilityNodeInfo
    ): List<ShieldBox> {
        val fieldBounds = Rect().also { field.getBoundsInScreen(it) }
        val keyboardTop = windows
            .filter { it.type == AccessibilityWindowInfo.TYPE_INPUT_METHOD }
            .map { window -> Rect().also { window.getBoundsInScreen(it) }.top }
            .minOrNull() ?: resources.displayMetrics.heightPixels

        return matcher.names
            .flatMap { root.findAccessibilityNodeInfosByText(it) }
            .filter { node ->
                !node.isEditable && node.isVisibleToUser &&
                    (matcher.isUsername(node.text?.toString().orEmpty()) ||
                        matcher.isUsername(node.contentDescription?.toString().orEmpty()))
            }
            .mapNotNull { rowBox(it).clippedBetween(fieldBounds.bottom, keyboardTop) }
            .distinct()
    }

    // The tappable row around a username label; if none is row-sized, the
    // label's own line across the screen.
    private fun rowBox(label: AccessibilityNodeInfo): ShieldBox {
        val metrics = resources.displayMetrics
        val bounds = Rect()
        var node: AccessibilityNodeInfo? = label
        var steps = 0
        while (node != null && steps++ < 6) {
            if (node.isClickable) {
                node.getBoundsInScreen(bounds)
                if (bounds.height() <= metrics.heightPixels / 6) {
                    return ShieldBox(bounds.left, bounds.top, bounds.right, bounds.bottom)
                }
                break
            }
            node = node.parent
        }
        label.getBoundsInScreen(bounds)
        val pad = (16 * metrics.density).toInt()
        return ShieldBox(0, bounds.top - pad, metrics.widthPixels, bounds.bottom + pad)
    }

    // The tap was caught before Instagram saw it, so no profile opens.
    private fun onShieldTapped() {
        val root = rootInActiveWindow
        allowedQuery = queryOf(root?.let { searchFieldOn(it) })
        armed = false
        cardFromTap = true
        removeShields()
        debugLog("TARGET_SUGGESTION_TAP_BLOCKED")
        overlay.show()
    }

    // A tap on the search screen: did it open a username from the list?
    private fun handleClick(event: AccessibilityEvent) {
        if (!protectionOn || overlay.isShowing) return

        val onSearch = searchScreenVisible || hasSearchField(rootInActiveWindow)
        val source = event.source
        val matched = onSearch && (
            event.text.any { matcher.isUsername(it.toString()) } ||
                anyNode(source, 40) { node ->
                    matcher.isUsername(node.text?.toString().orEmpty()) ||
                        matcher.isUsername(node.contentDescription?.toString().orEmpty())
                }
            )
        // IDs and flags only: never the tapped text.
        debugLog(
            "CLICK id=${source?.viewIdResourceName} onSearch=$onSearch " +
                "labels=${event.text.size} matched=$matched"
        )
        val query = queryOf(rootInActiveWindow?.let { searchFieldOn(it) })
        if (matched && query != allowedQuery) {
            allowedQuery = query
            armed = false
            cardFromTap = true
            debugLog("TARGET_USERNAME_TAPPED_IN_SEARCH_RESULTS")
            overlay.show()
        }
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
            allowedQuery = null
            debugLog("REARMED_ON_WINDOW_STATE_CHANGE class=${event.className}")
        }

        // Handled at once: the screen changes as soon as the tap lands.
        if (event.eventType == AccessibilityEvent.TYPE_VIEW_CLICKED) handleClick(event)

        scheduleShieldUpdate(50)

        checkUsernameWithDebounce(
            restartTimer = event.eventType != AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED &&
                event.eventType != AccessibilityEvent.TYPE_VIEW_CLICKED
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
                searchScreenVisible = false
                armed = true
                return@Runnable
            }

            searchScreenVisible = hasSearchField(root)

            // The tap card stays until the user chooses a button.
            if (cardFromTap && overlay.isShowing) return@Runnable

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
                    cardFromTap = false
                    allowedQuery = queryOf(searchField)
                    removeShields()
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
