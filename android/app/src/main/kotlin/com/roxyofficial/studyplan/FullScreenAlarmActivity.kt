package com.roxyofficial.studyplan

import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.util.TypedValue
import android.view.Gravity
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView

class FullScreenAlarmActivity : Activity() {

    private fun dp(value: Int): Int = TypedValue.applyDimension(
        TypedValue.COMPLEX_UNIT_DIP,
        value.toFloat(),
        resources.displayMetrics
    ).toInt()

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
        val accentColor = Color.parseColor(accentHex)

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#000000"))
            setPadding(dp(22), dp(28), dp(22), dp(28))
            layoutParams = ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
        }

        val cardBg = GradientDrawable().apply {
            setColor(Color.parseColor("#111114"))
            cornerRadius = dp(24).toFloat()
            setStroke(dp(1), Color.parseColor("#26262A"))
        }

        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            background = cardBg
            setPadding(dp(24), dp(28), dp(24), dp(24))
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        }

        val badgeBg = GradientDrawable().apply {
            setColor(Color.parseColor(if (isFocusDone) "#102820" else "#101E36"))
            cornerRadius = dp(999).toFloat()
            setStroke(dp(1), accentColor)
        }

        val badge = TextView(this).apply {
            text = if (isFocusDone) "SESSION COMPLETE" else "BREAK FINISHED"
            textSize = 11f
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            setTextColor(accentColor)
            letterSpacing = 0.08f
            background = badgeBg
            setPadding(dp(14), dp(6), dp(14), dp(6))
        }
        card.addView(badge)

        val titleView = TextView(this).apply {
            text = if (isFocusDone) "Focus Session Complete!" else "Break Time Over!"
            textSize = 24f
            typeface = Typeface.create("sans-serif", Typeface.BOLD)
            setTextColor(Color.parseColor("#FAFAFA"))
            gravity = Gravity.CENTER
            setPadding(0, dp(20), 0, dp(8))
        }
        card.addView(titleView)

        val mins = (snap.completedDurationSeconds / 60).coerceAtLeast(1)
        val detailsLine = if (snap.completedTaskTitle.isNotEmpty()) {
            "$mins minutes completed • ${snap.completedTaskTitle}"
        } else {
            "$mins minutes completed • Ready for ${snap.nextModeLabel}"
        }
        val subtitleView = TextView(this).apply {
            text = detailsLine
            textSize = 14f
            typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
            setTextColor(Color.parseColor("#A1A1AA"))
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(24))
        }
        card.addView(subtitleView)

        val nextBtnBg = GradientDrawable().apply {
            setColor(accentColor)
            cornerRadius = dp(14).toFloat()
        }
        val nextBtn = Button(this).apply {
            text = "Start ${snap.nextModeLabel}"
            isAllCaps = false
            textSize = 15f
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            setTextColor(Color.WHITE)
            background = nextBtnBg
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dp(50)
            ).apply {
                bottomMargin = dp(10)
            }
            setOnClickListener {
                val svc = Intent(applicationContext, PomodoroAlarmService::class.java).apply {
                    action = PomodoroAlarmService.ACTION_START_NEXT
                }
                startService(svc)
                finish()
            }
        }
        card.addView(nextBtn)

        val dismissBg = GradientDrawable().apply {
            setColor(Color.parseColor("#18181B"))
            cornerRadius = dp(14).toFloat()
            setStroke(dp(1), Color.parseColor("#3F3F46"))
        }
        val dismissBtn = Button(this).apply {
            text = "Dismiss Alarm"
            isAllCaps = false
            textSize = 15f
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            setTextColor(Color.parseColor("#FAFAFA"))
            background = dismissBg
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dp(50)
            )
            setOnClickListener {
                val svc = Intent(applicationContext, PomodoroAlarmService::class.java).apply {
                    action = PomodoroAlarmService.ACTION_DISMISS_ALARM
                }
                startService(svc)
                openMainApp()
                finish()
            }
        }
        card.addView(dismissBtn)

        root.addView(card)
        setContentView(root)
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

    override fun onBackPressed() {
        val svc = Intent(applicationContext, PomodoroAlarmService::class.java).apply {
            action = PomodoroAlarmService.ACTION_DISMISS_ALARM
        }
        startService(svc)
        super.onBackPressed()
    }
}
