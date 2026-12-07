package com.unstalk.unstalk

import android.accessibilityservice.AccessibilityService
import android.graphics.PixelFormat
import android.os.Build
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewConfiguration
import android.view.WindowManager
import kotlin.math.abs

/**
 * Invisible touch-catchers laid over search suggestions that match the list,
 * so a tap reaches Unstalk instead of Instagram and the profile never opens.
 * Call from the main thread only.
 */
class SuggestionShields(
    private val service: AccessibilityService,
    private val onTap: () -> Unit,
    private val log: (String) -> Unit
) {
    // Lazy: this object is created before the service has a Context.
    private val windowManager by lazy {
        service.getSystemService(AccessibilityService.WINDOW_SERVICE) as WindowManager
    }
    private val touchSlop by lazy { ViewConfiguration.get(service).scaledTouchSlop }

    private val views = mutableListOf<View>()
    private var boxes = emptyList<ShieldBox>()

    val isActive: Boolean get() = views.isNotEmpty()

    // A finger is on a shield: leave the shields alone until it lifts.
    var isPressed = false
        private set

    fun show(newBoxes: List<ShieldBox>) {
        if (newBoxes == boxes) return
        clear()
        for (box in newBoxes) {
            val view = createView()
            try {
                windowManager.addView(view, paramsFor(box))
                views.add(view)
            } catch (e: Exception) {
                log("SHIELD_ADD_FAILED: ${e.javaClass.simpleName}")
            }
        }
        if (views.size == newBoxes.size) boxes = newBoxes
        log("SHIELDS count=${views.size}")
    }

    fun clear() {
        isPressed = false
        boxes = emptyList()
        if (views.isEmpty()) return
        for (view in views) {
            try {
                windowManager.removeView(view)
            } catch (e: IllegalArgumentException) {
                // already gone; nothing to do
            }
        }
        views.clear()
        log("SHIELDS_CLEARED")
    }

    // Only a real tap counts; a swipe that starts here is ignored.
    private fun createView(): View = View(service).apply {
        var downX = 0f
        var downY = 0f
        var moved = false
        setOnTouchListener { _, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    isPressed = true
                    moved = false
                    downX = event.rawX
                    downY = event.rawY
                }
                MotionEvent.ACTION_MOVE -> {
                    if (abs(event.rawX - downX) > touchSlop ||
                        abs(event.rawY - downY) > touchSlop
                    ) moved = true
                }
                MotionEvent.ACTION_UP -> {
                    isPressed = false
                    // Posted: the tap handler removes this view.
                    if (!moved) post { onTap() }
                }
                MotionEvent.ACTION_CANCEL -> isPressed = false
            }
            true
        }
    }

    private fun paramsFor(box: ShieldBox) = WindowManager.LayoutParams(
        box.right - box.left,
        box.bottom - box.top,
        WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
        WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
        PixelFormat.TRANSLUCENT
    ).apply {
        // Place in raw screen coordinates, the same ones Instagram's nodes report.
        gravity = Gravity.TOP or Gravity.LEFT
        x = box.left
        y = box.top
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            fitInsetsTypes = 0
            layoutInDisplayCutoutMode =
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
        }
    }
}
