package com.roxyofficial.studyplan

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.content.ContextCompat

object PomodoroAlarmScheduler {

    const val ACTION_EXACT_ALARM = "com.roxyofficial.studyplan.ACTION_POMODORO_EXACT_ALARM"
    private const val REQ_EXACT_ALARM = 52001
    private const val REQ_ALARM_SHOW = 52002

    private fun pendingIntentFlags(): Int {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
    }

    fun scheduleExact(context: Context, triggerAtMs: Long) {
        try {
            val appCtx = context.applicationContext
            val alarmManager = appCtx.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val intent = Intent(appCtx, PomodoroAlarmReceiver::class.java).apply {
                action = ACTION_EXACT_ALARM
            }
            val opPi = PendingIntent.getBroadcast(appCtx, REQ_EXACT_ALARM, intent, pendingIntentFlags())

            val showIntent = Intent(appCtx, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val showPi = PendingIntent.getActivity(appCtx, REQ_ALARM_SHOW, showIntent, pendingIntentFlags())

            var scheduled = false
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                if (alarmManager.canScheduleExactAlarms()) {
                    alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, opPi)
                    scheduled = true
                }
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, opPi)
                scheduled = true
            }

            if (!scheduled) {
                try {
                    alarmManager.setAlarmClock(
                        AlarmManager.AlarmClockInfo(triggerAtMs, showPi),
                        opPi
                    )
                    scheduled = true
                } catch (_: Throwable) {
                }
            }

            if (!scheduled) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, opPi)
                } else {
                    alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAtMs, opPi)
                }
            }
        } catch (_: Throwable) {
        }
    }

    fun cancel(context: Context) {
        try {
            val appCtx = context.applicationContext
            val alarmManager = appCtx.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val intent = Intent(appCtx, PomodoroAlarmReceiver::class.java).apply {
                action = ACTION_EXACT_ALARM
            }
            val pi = PendingIntent.getBroadcast(appCtx, REQ_EXACT_ALARM, intent, pendingIntentFlags())
            alarmManager.cancel(pi)
            pi.cancel()
        } catch (_: Throwable) {
        }
    }

    fun triggerAlarmOnce(
        context: Context,
        targetEndMs: Long,
        mode: String,
        modeLabel: String,
        durationSeconds: Int,
        taskTitle: String,
    ) {
        val appCtx = context.applicationContext
        val shouldTrigger = PomodoroPrefsHelper.tryMarkCompletionAndPrepareNext(
            context = appCtx,
            targetEndMs = targetEndMs,
            mode = mode,
            modeLabel = modeLabel,
            durationSeconds = durationSeconds,
            taskTitle = taskTitle,
        )
        if (!shouldTrigger) return

        cancel(appCtx)

        try {
            appCtx.stopService(Intent(appCtx, PomodoroForegroundService::class.java))
        } catch (_: Throwable) {
        }

        try {
            val alarmIntent = Intent(appCtx, PomodoroAlarmService::class.java).apply {
                action = PomodoroAlarmService.ACTION_START_ALARM
            }
            ContextCompat.startForegroundService(appCtx, alarmIntent)
        } catch (_: Throwable) {
            try {
                val actIntent = Intent(appCtx, FullScreenAlarmActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                }
                appCtx.startActivity(actIntent)
            } catch (_: Throwable) {
            }
        }
    }
}
