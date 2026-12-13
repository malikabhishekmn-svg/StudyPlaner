package com.roxyofficial.studyplan

import android.animation.ValueAnimator
import android.annotation.SuppressLint
import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.view.animation.DecelerateInterpolator
import android.widget.Button
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView

class FullScreenAlarmActivity : Activity() {

    private var pulseAnimator: ValueAnimator? = null
    private var snapAnimator: ValueAnimator? = null

    private fun dp(value: Int): Int = TypedValue.applyDimension(
        TypedValue.COMPLEX_UNIT_DIP,
        value.toFloat(),
        resources.displayMetrics
    ).toInt()

    private fun triggerHapticTick() {
        try {
            val vib = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager)?.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            }
            if (vib?.hasVibrator() == true) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    vib.vibrate(VibrationEffect.createOneShot(24L, VibrationEffect.DEFAULT_AMPLITUDE))
                } else {
                    @Suppress("DEPRECATION")
                    vib.vibrate(24L)
                }
            }
        } catch (_: Throwable) {
        }
    }

    @SuppressLint("ClickableViewAccessibility")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
            val km = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
            km?.requestDismissKeyguard(this, null)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD
            )
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)

        val snap = PomodoroPrefsHelper.read(applicationContext)
        val isFocusDone = snap.completedMode == "focus"
        val accentHex = if (isFocusDone) "#10B981" else "#3B82F6"
        val accentSoftHex = if (isFocusDone) "#6EE7B7" else "#93C5FD"
        val accentColor = Color.parseColor(accentHex)
        val accentSoftColor = Color.parseColor(accentSoftHex)

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#020617"))
            setPadding(dp(20), dp(24), dp(20), dp(24))
            layoutParams = ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
        }

        val cardBg = GradientDrawable(
            GradientDrawable.Orientation.TL_BR,
            intArrayOf(Color.parseColor("#0F172A"), Color.parseColor("#1E293B"))
        ).apply {
            cornerRadius = dp(28).toFloat()
            setStroke(dp(1), Color.parseColor("#334155"))
        }

        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            background = cardBg
            setPadding(dp(22), dp(28), dp(22), dp(22))
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        }

        // Pulsing glowing badge container
        val haloBg = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            setColor(Color.argb(34, Color.red(accentColor), Color.green(accentColor), Color.blue(accentColor)))
            setStroke(dp(2), Color.argb(120, Color.red(accentColor), Color.green(accentColor), Color.blue(accentColor)))
        }
        val haloContainer = FrameLayout(this).apply {
            background = haloBg
            layoutParams = LinearLayout.LayoutParams(dp(82), dp(82)).apply {
                bottomMargin = dp(16)
            }
        }
        val innerCircleBg = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            setColor(Color.parseColor("#0F172A"))
            setStroke(dp(2), accentColor)
        }
        val innerBadge = FrameLayout(this).apply {
            background = innerCircleBg
            layoutParams = FrameLayout.LayoutParams(dp(58), dp(58), Gravity.CENTER)
        }
        val bellIcon = ImageView(this).apply {
            setImageResource(R.drawable.ic_stat_notify)
            setColorFilter(accentSoftColor)
            layoutParams = FrameLayout.LayoutParams(dp(26), dp(26), Gravity.CENTER)
        }
        innerBadge.addView(bellIcon)
        haloContainer.addView(innerBadge)
        card.addView(haloContainer)

        pulseAnimator = ValueAnimator.ofFloat(0f, 1f).apply {
            duration = 1300L
            repeatCount = ValueAnimator.INFINITE
            repeatMode = ValueAnimator.REVERSE
            addUpdateListener { anim ->
                val v = anim.animatedValue as Float
                val scale = 0.96f + v * 0.12f
                haloContainer.scaleX = scale
                haloContainer.scaleY = scale
                haloContainer.alpha = 0.78f + v * 0.22f
            }
            start()
        }

        val badgeBg = GradientDrawable().apply {
            setColor(Color.argb(36, Color.red(accentColor), Color.green(accentColor), Color.blue(accentColor)))
            cornerRadius = dp(999).toFloat()
            setStroke(dp(1), Color.argb(130, Color.red(accentColor), Color.green(accentColor), Color.blue(accentColor)))
        }
        val badge = TextView(this).apply {
            text = if (isFocusDone) "FOCUS COMPLETE" else "BREAK FINISHED"
            textSize = 10.5f
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            setTextColor(accentSoftColor)
            letterSpacing = 0.1f
            background = badgeBg
            setPadding(dp(13), dp(5), dp(13), dp(5))
        }
        card.addView(badge)

        val titleView = TextView(this).apply {
            text = if (isFocusDone) "Focus Session Complete!" else "Break Time Over!"
            textSize = 23f
            typeface = Typeface.create("sans-serif", Typeface.BOLD)
            setTextColor(Color.parseColor("#F8FAFC"))
            gravity = Gravity.CENTER
            setPadding(0, dp(16), 0, dp(6))
        }
        card.addView(titleView)

        val mins = (snap.completedDurationSeconds / 60).coerceAtLeast(1)
        val detailsLine = if (snap.completedTaskTitle.isNotEmpty()) {
            "$mins minutes completed • ${snap.completedTaskTitle}"
        } else {
            val sessionsNum = snap.todayFocusSessions.coerceAtLeast(1)
            if (isFocusDone) {
                "$mins minutes completed • Session #$sessionsNum today"
            } else {
                "$mins minutes rest completed • Ready for focus"
            }
        }
        val subtitleView = TextView(this).apply {
            text = detailsLine
            textSize = 13.5f
            typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
            setTextColor(Color.parseColor("#94A3B8"))
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(24))
        }
        card.addView(subtitleView)

        // Slide to Stop Alarm Track
        val trackHeight = dp(58)
        val thumbSize = dp(50)
        val thumbPad = dp(4)

        val trackBg = GradientDrawable().apply {
            setColor(Color.parseColor("#090F1E"))
            cornerRadius = dp(999).toFloat()
            setStroke(dp(1), Color.parseColor("#334155"))
        }
        val trackContainer = FrameLayout(this).apply {
            background = trackBg
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                trackHeight
            ).apply {
                bottomMargin = dp(12)
            }
        }

        val trackLabel = TextView(this).apply {
            text = "Slide to Stop Alarm  › › ›"
            textSize = 13.5f
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            setTextColor(Color.parseColor("#E2E8F0"))
            gravity = Gravity.CENTER
            setPadding(dp(44), 0, dp(14), 0)
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT
            )
        }
        trackContainer.addView(trackLabel)

        val thumbBg = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            setColor(accentColor)
        }
        val thumbContainer = FrameLayout(this).apply {
            background = thumbBg
            elevation = dp(4).toFloat()
            layoutParams = FrameLayout.LayoutParams(thumbSize, thumbSize, Gravity.START or Gravity.CENTER_VERTICAL).apply {
                leftMargin = thumbPad
            }
        }
        val thumbChevron = ChevronView(this).apply {
            layoutParams = FrameLayout.LayoutParams(dp(22), dp(22), Gravity.CENTER)
        }
        thumbContainer.addView(thumbChevron)
        trackContainer.addView(thumbContainer)

        var downRawX = 0f
        var startTx = 0f
        var crossedThreshold = false
        var dismissed = false

        thumbContainer.setOnTouchListener { _, event ->
            if (dismissed) return@setOnTouchListener true
            val maxTravel = (trackContainer.width - thumbSize - thumbPad * 2).toFloat().coerceAtLeast(1f)
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    snapAnimator?.cancel()
                    downRawX = event.rawX
                    startTx = thumbContainer.translationX
                    triggerHapticTick()
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val delta = event.rawX - downRawX
                    val nextTx = (startTx + delta).coerceIn(0f, maxTravel)
                    thumbContainer.translationX = nextTx
                    val progress = nextTx / maxTravel
                    trackLabel.alpha = (1f - progress * 1.45f).coerceIn(0f, 1f)
                    val nowCrossed = progress >= 0.85f
                    if (nowCrossed && !crossedThreshold) {
                        triggerHapticTick()
                    }
                    crossedThreshold = nowCrossed
                    true
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    val progress = thumbContainer.translationX / maxTravel
                    if (progress >= 0.85f) {
                        dismissed = true
                        triggerHapticTick()
                        val svc = Intent(applicationContext, PomodoroAlarmService::class.java).apply {
                            action = PomodoroAlarmService.ACTION_DISMISS_ALARM
                        }
                        startService(svc)
                        openMainApp()
                        finish()
                    } else {
                        crossedThreshold = false
                        snapAnimator = ValueAnimator.ofFloat(thumbContainer.translationX, 0f).apply {
                            duration = 220L
                            interpolator = DecelerateInterpolator()
                            addUpdateListener { anim ->
                                val tx = anim.animatedValue as Float
                                thumbContainer.translationX = tx
                                val frac = tx / maxTravel
                                trackLabel.alpha = (1f - frac * 1.45f).coerceIn(0f, 1f)
                            }
                            start()
                        }
                    }
                    true
                }
                else -> false
            }
        }
        card.addView(trackContainer)

        // Secondary Pill Button right below slider
        val nextBtnBg = GradientDrawable().apply {
            setColor(Color.parseColor("#0F172A"))
            cornerRadius = dp(999).toFloat()
            setStroke(dp(1), Color.argb(120, Color.red(accentColor), Color.green(accentColor), Color.blue(accentColor)))
        }
        val secondaryLabel = if (isFocusDone) {
            "Start Short Break (${snap.shortBreakMins.coerceAtLeast(1)}m)"
        } else {
            "Start ${snap.nextModeLabel}"
        }
        val nextBtn = Button(this).apply {
            text = secondaryLabel
            isAllCaps = false
            textSize = 14f
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            setTextColor(accentSoftColor)
            background = nextBtnBg
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dp(48)
            )
            setOnClickListener {
                val svc = Intent(applicationContext, PomodoroAlarmService::class.java).apply {
                    action = PomodoroAlarmService.ACTION_START_NEXT
                }
                startService(svc)
                finish()
            }
        }
        card.addView(nextBtn)

        root.addView(card)
        setContentView(root)
    }

    override fun onDestroy() {
        pulseAnimator?.cancel()
        snapAnimator?.cancel()
        super.onDestroy()
    }

    private fun openMainApp() {
        try {
            val mainIntent = Intent(applicationContext, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            }
            startActivity(mainIntent)
        } catch (_: Throwable) {
        }
    }

    @Suppress("DEPRECATION")
    override fun onBackPressed() {
        val svc = Intent(applicationContext, PomodoroAlarmService::class.java).apply {
            action = PomodoroAlarmService.ACTION_DISMISS_ALARM
        }
        startService(svc)
        super.onBackPressed()
    }

    private class ChevronView(context: Context) : View(context) {
        private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            style = Paint.Style.STROKE
            strokeWidth = 5f
            strokeCap = Paint.Cap.ROUND
            strokeJoin = Paint.Join.ROUND
        }
        private val path = Path()

        override fun onDraw(canvas: Canvas) {
            super.onDraw(canvas)
            val w = width.toFloat()
            val h = height.toFloat()
            path.reset()
            path.moveTo(w * 0.28f, h * 0.24f)
            path.lineTo(w * 0.56f, h * 0.50f)
            path.lineTo(w * 0.28f, h * 0.76f)
            path.moveTo(w * 0.54f, h * 0.24f)
            path.lineTo(w * 0.82f, h * 0.50f)
            path.lineTo(w * 0.54f, h * 0.76f)
            canvas.drawPath(path, paint)
        }
    }
}
