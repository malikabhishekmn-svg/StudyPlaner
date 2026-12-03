package com.roxyofficial.studyplan

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.content.ContextCompat

class PomodoroAlarmReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent?) {
        val appCtx = context.applicationContext
        val action = intent?.action

        val snap = PomodoroPrefsHelper.read(appCtx)
        when (action) {
            PomodoroAlarmScheduler.ACTION_EXACT_ALARM -> {
                if (snap.isRunning && snap.targetEndEpochMs > 0L) {
                    val now = System.currentTimeMillis()
                    if (snap.targetEndEpochMs <= now + 1500L) {
                        PomodoroAlarmScheduler.triggerAlarmOnce(
                            context = appCtx,
                            targetEndMs = snap.targetEndEpochMs,
                            mode = snap.mode,
                            modeLabel = snap.modeLabel,
                            durationSeconds = snap.durationSeconds,
                            taskTitle = snap.taskTitle,
                        )
                    } else {
                        PomodoroAlarmScheduler.scheduleExact(appCtx, snap.targetEndEpochMs)
                    }
                }
            }
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED -> {
                if (snap.isRunning && snap.targetEndEpochMs > 0L) {
                    val now = System.currentTimeMillis()
                    if (snap.targetEndEpochMs <= now) {
                        PomodoroAlarmScheduler.triggerAlarmOnce(
                            context = appCtx,
                            targetEndMs = snap.targetEndEpochMs,
                            mode = snap.mode,
                            modeLabel = snap.modeLabel,
                            durationSeconds = snap.durationSeconds,
                            taskTitle = snap.taskTitle,
                        )
                    } else {
                        try {
                            val svcIntent = Intent(appCtx, PomodoroForegroundService::class.java).apply {
                                this.action = PomodoroForegroundService.ACTION_START
                            }
                            ContextCompat.startForegroundService(appCtx, svcIntent)
                        } catch (_: Throwable) {
                        }
                        PomodoroAlarmScheduler.scheduleExact(appCtx, snap.targetEndEpochMs)
                    }
                }
            }
        }
    }
}
