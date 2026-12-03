package com.roxyofficial.studyplan

import android.content.Context
import android.content.SharedPreferences

object PomodoroPrefsHelper {
    private const val PREFS_NAME = "StudyPlanerPomodoroPrefs"

    private const val KEY_IS_RUNNING = "isRunning"
    private const val KEY_MODE = "mode"
    private const val KEY_MODE_LABEL = "modeLabel"
    private const val KEY_TARGET_END_MS = "targetEndEpochMs"
    private const val KEY_REMAINING_SEC = "remainingSeconds"
    private const val KEY_DURATION_SEC = "durationSeconds"
    private const val KEY_TASK_TITLE = "taskTitle"
    private const val KEY_SOUND_ENABLED = "soundEnabled"
    private const val KEY_FOCUS_SESSIONS_TODAY = "todayFocusSessions"
    private const val KEY_SHORT_MINS = "shortBreakMins"
    private const val KEY_LONG_MINS = "longBreakMins"
    private const val KEY_FOCUS_MINS = "focusMins"

    private const val KEY_ALARM_RINGING = "alarmRinging"
    private const val KEY_COMPLETED_MODE = "completedMode"
    private const val KEY_COMPLETED_LABEL = "completedModeLabel"
    private const val KEY_COMPLETED_DURATION_SEC = "completedDurationSeconds"
    private const val KEY_COMPLETED_TASK = "completedTaskTitle"
    private const val KEY_NEXT_MODE = "nextMode"
    private const val KEY_NEXT_LABEL = "nextModeLabel"
    private const val KEY_NEXT_DURATION_SEC = "nextDurationSeconds"
    private const val KEY_LAST_TRIGGERED_END_MS = "lastTriggeredEndMs"
    private const val KEY_PENDING_ACTION = "pendingFlutterAction"
    private const val KEY_PENDING_SESSIONS = "pendingCompletedFocusSessions"
    private const val KEY_PENDING_MINUTES = "pendingCompletedFocusMinutes"

    data class Snapshot(
        val isRunning: Boolean,
        val mode: String,
        val modeLabel: String,
        val targetEndEpochMs: Long,
        val remainingSeconds: Int,
        val durationSeconds: Int,
        val taskTitle: String,
        val soundEnabled: Boolean,
        val todayFocusSessions: Int,
        val focusMins: Int,
        val shortBreakMins: Int,
        val longBreakMins: Int,
        val alarmRinging: Boolean,
        val completedMode: String,
        val completedModeLabel: String,
        val completedDurationSeconds: Int,
        val completedTaskTitle: String,
        val nextMode: String,
        val nextModeLabel: String,
        val nextDurationSeconds: Int,
        val pendingFlutterAction: String,
        val pendingCompletedFocusSessions: Int,
        val pendingCompletedFocusMinutes: Int,
    )

    private fun prefs(context: Context): SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun saveSessionStart(
        context: Context,
        mode: String,
        modeLabel: String,
        targetEndEpochMs: Long,
        durationSeconds: Int,
        taskTitle: String,
        soundEnabled: Boolean,
        todayFocusSessions: Int,
        focusMins: Int,
        shortBreakMins: Int,
        longBreakMins: Int,
    ) {
        val rem = ((targetEndEpochMs - System.currentTimeMillis()) / 1000L).toInt().coerceAtLeast(0)
        prefs(context).edit()
            .putBoolean(KEY_IS_RUNNING, true)
            .putString(KEY_MODE, mode)
            .putString(KEY_MODE_LABEL, modeLabel)
            .putLong(KEY_TARGET_END_MS, targetEndEpochMs)
            .putInt(KEY_REMAINING_SEC, rem)
            .putInt(KEY_DURATION_SEC, durationSeconds)
            .putString(KEY_TASK_TITLE, taskTitle)
            .putBoolean(KEY_SOUND_ENABLED, soundEnabled)
            .putInt(KEY_FOCUS_SESSIONS_TODAY, todayFocusSessions)
            .putInt(KEY_FOCUS_MINS, focusMins)
            .putInt(KEY_SHORT_MINS, shortBreakMins)
            .putInt(KEY_LONG_MINS, longBreakMins)
            .putBoolean(KEY_ALARM_RINGING, false)
            .putString(KEY_PENDING_ACTION, "")
            .apply()
    }

    fun updateRemaining(context: Context, remainingSeconds: Int) {
        prefs(context).edit()
            .putInt(KEY_REMAINING_SEC, remainingSeconds.coerceAtLeast(0))
            .apply()
    }

    fun savePaused(context: Context, remainingSeconds: Int, fromNotification: Boolean) {
        val ed = prefs(context).edit()
            .putBoolean(KEY_IS_RUNNING, false)
            .putLong(KEY_TARGET_END_MS, 0L)
            .putInt(KEY_REMAINING_SEC, remainingSeconds.coerceAtLeast(0))
        if (fromNotification) {
            ed.putString(KEY_PENDING_ACTION, "paused")
        }
        ed.apply()
    }

    fun saveStopped(context: Context, fromNotification: Boolean) {
        val p = prefs(context)
        val dur = p.getInt(KEY_DURATION_SEC, 25 * 60)
        val ed = p.edit()
            .putBoolean(KEY_IS_RUNNING, false)
            .putLong(KEY_TARGET_END_MS, 0L)
            .putInt(KEY_REMAINING_SEC, dur)
        if (fromNotification) {
            ed.putString(KEY_PENDING_ACTION, "stopped")
        }
        ed.apply()
    }

    @Synchronized
    fun tryMarkCompletionAndPrepareNext(
        context: Context,
        targetEndMs: Long,
        mode: String,
        modeLabel: String,
        durationSeconds: Int,
        taskTitle: String,
    ): Boolean {
        val p = prefs(context)
        if (targetEndMs > 0L && p.getLong(KEY_LAST_TRIGGERED_END_MS, -1L) == targetEndMs) {
            return false
        }

        val currentSessions = p.getInt(KEY_FOCUS_SESSIONS_TODAY, 0)
        val focusMins = p.getInt(KEY_FOCUS_MINS, 25)
        val shortMins = p.getInt(KEY_SHORT_MINS, 5)
        val longMins = p.getInt(KEY_LONG_MINS, 15)

        var nextSessions = currentSessions
        var pendingCount = p.getInt(KEY_PENDING_SESSIONS, 0)
        var pendingMins = p.getInt(KEY_PENDING_MINUTES, 0)

        if (mode == "focus") {
            nextSessions += 1
            pendingCount += 1
            pendingMins += (durationSeconds / 60).coerceAtLeast(1)
        }

        val nextMode: String
        val nextLabel: String
        val nextDurationSec: Int
        if (mode == "focus") {
            if (nextSessions % 4 == 0) {
                nextMode = "long"
                nextLabel = "Long Break"
                nextDurationSec = longMins * 60
            } else {
                nextMode = "short"
                nextLabel = "Short Break"
                nextDurationSec = shortMins * 60
            }
        } else {
            nextMode = "focus"
            nextLabel = "Focus Session"
            nextDurationSec = focusMins * 60
        }

        p.edit()
            .putLong(KEY_LAST_TRIGGERED_END_MS, targetEndMs)
            .putBoolean(KEY_IS_RUNNING, false)
            .putLong(KEY_TARGET_END_MS, 0L)
            .putInt(KEY_REMAINING_SEC, nextDurationSec)
            .putInt(KEY_FOCUS_SESSIONS_TODAY, nextSessions)
            .putInt(KEY_PENDING_SESSIONS, pendingCount)
            .putInt(KEY_PENDING_MINUTES, pendingMins)
            .putBoolean(KEY_ALARM_RINGING, true)
            .putString(KEY_COMPLETED_MODE, mode)
            .putString(KEY_COMPLETED_LABEL, modeLabel)
            .putInt(KEY_COMPLETED_DURATION_SEC, durationSeconds)
            .putString(KEY_COMPLETED_TASK, taskTitle)
            .putString(KEY_NEXT_MODE, nextMode)
            .putString(KEY_NEXT_LABEL, nextLabel)
            .putInt(KEY_NEXT_DURATION_SEC, nextDurationSec)
            .putString(KEY_MODE, nextMode)
            .putString(KEY_MODE_LABEL, nextLabel)
            .putInt(KEY_DURATION_SEC, nextDurationSec)
            .apply()

        return true
    }

    fun markAlarmDismissed(context: Context, actionName: String) {
        prefs(context).edit()
            .putBoolean(KEY_ALARM_RINGING, false)
            .putString(KEY_PENDING_ACTION, actionName)
            .apply()
    }

    fun updateSoundEnabled(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_SOUND_ENABLED, enabled).apply()
    }

    fun clearPendingFlutterSync(context: Context) {
        prefs(context).edit()
            .putString(KEY_PENDING_ACTION, "")
            .putInt(KEY_PENDING_SESSIONS, 0)
            .putInt(KEY_PENDING_MINUTES, 0)
            .apply()
    }

    fun read(context: Context): Snapshot {
        val p = prefs(context)
        return Snapshot(
            isRunning = p.getBoolean(KEY_IS_RUNNING, false),
            mode = p.getString(KEY_MODE, "focus") ?: "focus",
            modeLabel = p.getString(KEY_MODE_LABEL, "Focus Session") ?: "Focus Session",
            targetEndEpochMs = p.getLong(KEY_TARGET_END_MS, 0L),
            remainingSeconds = p.getInt(KEY_REMAINING_SEC, 25 * 60),
            durationSeconds = p.getInt(KEY_DURATION_SEC, 25 * 60),
            taskTitle = p.getString(KEY_TASK_TITLE, "") ?: "",
            soundEnabled = p.getBoolean(KEY_SOUND_ENABLED, true),
            todayFocusSessions = p.getInt(KEY_FOCUS_SESSIONS_TODAY, 0),
            focusMins = p.getInt(KEY_FOCUS_MINS, 25),
            shortBreakMins = p.getInt(KEY_SHORT_MINS, 5),
            longBreakMins = p.getInt(KEY_LONG_MINS, 15),
            alarmRinging = p.getBoolean(KEY_ALARM_RINGING, false),
            completedMode = p.getString(KEY_COMPLETED_MODE, "focus") ?: "focus",
            completedModeLabel = p.getString(KEY_COMPLETED_LABEL, "Focus Session") ?: "Focus Session",
            completedDurationSeconds = p.getInt(KEY_COMPLETED_DURATION_SEC, 25 * 60),
            completedTaskTitle = p.getString(KEY_COMPLETED_TASK, "") ?: "",
            nextMode = p.getString(KEY_NEXT_MODE, "short") ?: "short",
            nextModeLabel = p.getString(KEY_NEXT_LABEL, "Short Break") ?: "Short Break",
            nextDurationSeconds = p.getInt(KEY_NEXT_DURATION_SEC, 5 * 60),
            pendingFlutterAction = p.getString(KEY_PENDING_ACTION, "") ?: "",
            pendingCompletedFocusSessions = p.getInt(KEY_PENDING_SESSIONS, 0),
            pendingCompletedFocusMinutes = p.getInt(KEY_PENDING_MINUTES, 0),
        )
    }
}
