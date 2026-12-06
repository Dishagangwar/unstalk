package com.unstalk.unstalk

import android.content.Context
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Handler
import android.os.Looper
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView

/**
 * The Unstalk reminder: a dimmed scrim with a centred card.
 *
 * Drawn as a TYPE_ACCESSIBILITY_OVERLAY window, which an enabled accessibility
 * service may add WITHOUT the separate "display over other apps" permission.
 * Built from plain Android views (no Compose/Flutter) because a service has no
 * Activity/lifecycle for those to attach to.
 *
 * Flow: intro -> (Take a pause) 30s countdown -> done (Continue anyway / Take me back).
 * Safety: every state has a way out, and a watchdog removes the overlay after
 * [WATCHDOG_MS] no matter what, so a bug can never strand the user.
 *
 * All methods must be called on the main thread.
 */
class InterventionOverlay(
    private val context: Context,
    private val log: (String) -> Unit,
    private val onTakeMeBack: () -> Unit,
    private val record: (String) -> Unit = {},
    private val onShown: () -> Unit = {},   // e.g. start the siren
    private val onSilence: () -> Unit = {}   // stop any sound: user acted or card closed
) {
    companion object {
        private const val PAUSE_SECONDS = 30
        private const val WATCHDOG_MS = 2 * 60 * 1000L
    }

    private val windowManager by lazy {
        context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    }
    private val handler = Handler(Looper.getMainLooper())

    private var root: FrameLayout? = null
    private var card: LinearLayout? = null
    private var tick: Runnable? = null
    private val watchdog = Runnable { dismiss("watchdog_timeout") }

    val isShowing: Boolean get() = root != null

    fun show() {
        if (isShowing) return

        val scrim = FrameLayout(context).apply {
            setBackgroundColor(Color.parseColor("#B3000000"))
            isClickable = true // swallow taps so Instagram underneath can't be touched
        }
        val cardView = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(24), dp(28), dp(24), dp(24))
            background = GradientDrawable().apply {
                cornerRadius = dp(28).toFloat()
                setColor(Color.parseColor("#1E1236"))
                setStroke(dp(1), Color.parseColor("#6B4FC4"))
            }
        }
        scrim.addView(
            cardView,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
                Gravity.CENTER
            ).apply { setMargins(dp(28), 0, dp(28), 0) }
        )

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            // NOT_FOCUSABLE: don't steal focus from Instagram's search field
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        )

        try {
            windowManager.addView(scrim, params)
        } catch (e: Exception) {
            log("OVERLAY_ADD_FAILED: ${e.javaClass.simpleName}")
            return
        }

        root = scrim
        card = cardView
        showIntro()
        handler.postDelayed(watchdog, WATCHDOG_MS)
        log("INTERVENTION_SHOWN")
        record(EventType.SHOWN)
        onShown()
    }

    fun dismiss(reason: String) {
        if (!isShowing) return
        onSilence()
        // The user left the search on their own while the card was up.
        if (reason == "search_field_lost_focus" || reason == "instagram_not_in_front") {
            record(EventType.WALKED_AWAY)
        }
        handler.removeCallbacks(watchdog)
        stopTick()
        try {
            windowManager.removeView(root)
        } catch (e: IllegalArgumentException) {
            // already gone; nothing to do
        }
        root = null
        card = null
        log("INTERVENTION_DISMISSED reason=$reason")
    }

    // ---- states -------------------------------------------------------------

    private fun showIntro() = render {
        addTitle("ARRE BOSS!")
        addLine("Yeh scene hum pehle bhi dekh chuke hain!", bold = true)
        addLine("Plot twist: Aaj tum apni peace choose karoge.")
        addButton("Take a pause", primary = true) { startPause() }
        addButton("Take me back", primary = false) { takeMeBack() }
    }

    private fun startPause() {
        log("PAUSE_STARTED")
        record(EventType.PAUSE_STARTED)
        onSilence() // the pause is for quiet
        var remaining = PAUSE_SECONDS
        val timerText = TextView(context).apply {
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 44f)
            setTextColor(Color.WHITE)
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(dp(16), dp(14), dp(16), dp(14))
            background = GradientDrawable().apply {
                cornerRadius = dp(20).toFloat()
                setColor(Color.parseColor("#3A2A66"))
            }
            text = format(remaining)
        }

        render {
            addTitle("Breathe.")
            addView(timerText, matchWidth(topMargin = dp(16)))
            addLine("Take a dramatic pause")
        }

        stopTick()
        tick = object : Runnable {
            override fun run() {
                remaining--
                if (remaining <= 0) {
                    log("PAUSE_COMPLETED")
                    record(EventType.PAUSE_COMPLETED)
                    showDone()
                } else {
                    timerText.text = format(remaining)
                    handler.postDelayed(this, 1000)
                }
            }
        }
        handler.postDelayed(tick!!, 1000)
    }

    private fun showDone() = render {
        addTitle("Your next chapter starts now.")
        addLine("You paused. That was the hard part.")
        addButton("Take me back", primary = true) { takeMeBack() }
        addButton("Continue anyway", primary = false) {
            log("CONTINUE_ANYWAY")
            record(EventType.CONTINUE_ANYWAY)
            dismiss("continue_anyway")
        }
    }

    private fun takeMeBack() {
        log("TAKE_ME_BACK")
        record(EventType.TAKE_ME_BACK)
        dismiss("take_me_back")
        onTakeMeBack()
    }

    // ---- tiny view helpers --------------------------------------------------

    private fun render(build: LinearLayout.() -> Unit) {
        val c = card ?: return
        stopTick()
        c.removeAllViews()
        c.build()
    }

    private fun stopTick() {
        tick?.let { handler.removeCallbacks(it) }
        tick = null
    }

    private fun LinearLayout.addTitle(text: String) {
        addView(TextView(context).apply {
            this.text = text
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 30f)
            setTextColor(Color.parseColor("#F5A524"))
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD_ITALIC)
            gravity = Gravity.CENTER
        }, matchWidth())
    }

    private fun LinearLayout.addLine(text: String, bold: Boolean = false) {
        addView(TextView(context).apply {
            this.text = text
            setTextSize(TypedValue.COMPLEX_UNIT_SP, if (bold) 18f else 15f)
            setTextColor(if (bold) Color.WHITE else Color.parseColor("#D8CCF5"))
            if (bold) typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
        }, matchWidth(topMargin = dp(12)))
    }

    private fun LinearLayout.addButton(text: String, primary: Boolean, onClick: () -> Unit) {
        addView(TextView(context).apply {
            this.text = text
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
            setTextColor(Color.WHITE)
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(dp(16), dp(14), dp(16), dp(14))
            background = GradientDrawable().apply {
                cornerRadius = dp(26).toFloat()
                if (primary) setColor(Color.parseColor("#6B46C1"))
                else {
                    setColor(Color.TRANSPARENT)
                    setStroke(dp(1), Color.parseColor("#6B4FC4"))
                }
            }
            isClickable = true
            setOnClickListener { onClick() }
        }, matchWidth(topMargin = dp(14)))
    }

    private fun matchWidth(topMargin: Int = 0) =
        LinearLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT,
            ViewGroup.LayoutParams.WRAP_CONTENT
        ).apply { this.topMargin = topMargin }

    private fun format(seconds: Int) = "00:%02d".format(seconds)

    private fun dp(v: Int) = (v * context.resources.displayMetrics.density).toInt()
}
