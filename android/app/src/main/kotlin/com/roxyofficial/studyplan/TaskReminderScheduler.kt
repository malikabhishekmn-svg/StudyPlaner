package com.roxyofficial.studyplan

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

object TaskReminderScheduler {

    const val ACTION_TASK_REMINDER = "com.roxyofficial.studyplan.ACTION_TASK_REMINDER"
    private const val PREFS_NAME = "studyplan_task_reminders"
    private const val KEY_REMINDERS = "scheduled_reminders_json"

    private fun pendingIntentFlags(): Int {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
    }

    fun schedule(
        context: Context,
        notifId: Int,
        taskId: String,
        title: String,
        className: String,
        notes: String,
        dueDisplay: String,
        triggerAtEpochMs: Long,
        soundEnabled: Boolean,
        bannerPath: String = "",
    ) {
        val appCtx = context.applicationContext
        if (triggerAtEpochMs <= System.currentTimeMillis() + 500L) {
            cancel(appCtx, notifId, taskId)
            return
        }

        saveEntry(
            context = appCtx,
            notifId = notifId,
            taskId = taskId,
            title = title,
            className = className,
            notes = notes,
            dueDisplay = dueDisplay,
            triggerAtEpochMs = triggerAtEpochMs,
            soundEnabled = soundEnabled,
            bannerPath = bannerPath,
        )

        scheduleAlarmInternal(
            context = appCtx,
            notifId = notifId,
            taskId = taskId,
            title = title,
            className = className,
            notes = notes,
            dueDisplay = dueDisplay,
            triggerAtEpochMs = triggerAtEpochMs,
            soundEnabled = soundEnabled,
            bannerPath = bannerPath,
        )
    }

    private fun scheduleAlarmInternal(
        context: Context,
        notifId: Int,
        taskId: String,
        title: String,
        className: String,
        notes: String,
        dueDisplay: String,
        triggerAtEpochMs: Long,
        soundEnabled: Boolean,
        bannerPath: String = "",
    ) {
        try {
            val appCtx = context.applicationContext
            val alarmManager = appCtx.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return

            val receiverIntent = Intent(appCtx, TaskReminderReceiver::class.java).apply {
                action = ACTION_TASK_REMINDER
                putExtra("notifId", notifId)
                putExtra("taskId", taskId)
                putExtra("title", title)
                putExtra("className", className)
                putExtra("notes", notes)
                putExtra("dueDisplay", dueDisplay)
                putExtra("triggerAtEpochMs", triggerAtEpochMs)
                putExtra("soundEnabled", soundEnabled)
                putExtra("bannerPath", bannerPath)
            }
            val opPi = PendingIntent.getBroadcast(
                appCtx,
                notifId,
                receiverIntent,
                pendingIntentFlags()
            )

            val showIntent = Intent(appCtx, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra("taskId", taskId)
            }
            val showPi = PendingIntent.getActivity(
                appCtx,
                notifId,
                showIntent,
                pendingIntentFlags()
            )

            var scheduled = false
            try {
                alarmManager.setAlarmClock(
                    AlarmManager.AlarmClockInfo(triggerAtEpochMs, showPi),
                    opPi
                )
                scheduled = true
            } catch (_: Throwable) {
            }

            if (!scheduled) {
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                        alarmManager.canScheduleExactAlarms()
                    ) {
                        alarmManager.setExactAndAllowWhileIdle(
                            AlarmManager.RTC_WAKEUP,
                            triggerAtEpochMs,
                            opPi
                        )
                        scheduled = true
                    } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        alarmManager.setExactAndAllowWhileIdle(
                            AlarmManager.RTC_WAKEUP,
                            triggerAtEpochMs,
                            opPi
                        )
                        scheduled = true
                    }
                } catch (_: Throwable) {
                }
            }

            if (!scheduled) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtEpochMs,
                        opPi
                    )
                } else {
                    alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAtEpochMs, opPi)
                }
            }
        } catch (_: Throwable) {
        }
    }

    fun cancel(context: Context, notifId: Int, taskId: String? = null) {
        try {
            val appCtx = context.applicationContext
            removeEntry(appCtx, notifId, taskId)

            val alarmManager = appCtx.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val intent = Intent(appCtx, TaskReminderReceiver::class.java).apply {
                action = ACTION_TASK_REMINDER
            }
            val pi = PendingIntent.getBroadcast(appCtx, notifId, intent, pendingIntentFlags())
            alarmManager.cancel(pi)
            pi.cancel()
        } catch (_: Throwable) {
        }
    }

    fun rescheduleAll(context: Context) {
        try {
            val appCtx = context.applicationContext
            val arr = readEntries(appCtx)
            val kept = JSONArray()
            val now = System.currentTimeMillis()
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                val triggerAt = obj.optLong("triggerAtEpochMs", 0L)
                if (triggerAt <= now + 500L) continue
                val notifId = obj.optInt("notifId", 0)
                val taskId = obj.optString("taskId", "")
                if (notifId == 0 || taskId.isEmpty()) continue
                kept.put(obj)
                scheduleAlarmInternal(
                    context = appCtx,
                    notifId = notifId,
                    taskId = taskId,
                    title = obj.optString("title", "Study Task"),
                    className = obj.optString("className", ""),
                    notes = obj.optString("notes", ""),
                    dueDisplay = obj.optString("dueDisplay", ""),
                    triggerAtEpochMs = triggerAt,
                    soundEnabled = obj.optBoolean("soundEnabled", true),
                    bannerPath = obj.optString("bannerPath", ""),
                )
            }
            saveArray(appCtx, kept)
        } catch (_: Throwable) {
        }
    }

    fun removeFiredEntry(context: Context, notifId: Int, taskId: String?) {
        removeEntry(context.applicationContext, notifId, taskId)
    }

    private fun readEntries(context: Context): JSONArray {
        return try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_REMINDERS, null) ?: return JSONArray()
            JSONArray(raw)
        } catch (_: Throwable) {
            JSONArray()
        }
    }

    private fun saveArray(context: Context, arr: JSONArray) {
        try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit().putString(KEY_REMINDERS, arr.toString()).apply()
        } catch (_: Throwable) {
        }
    }

    private fun saveEntry(
        context: Context,
        notifId: Int,
        taskId: String,
        title: String,
        className: String,
        notes: String,
        dueDisplay: String,
        triggerAtEpochMs: Long,
        soundEnabled: Boolean,
        bannerPath: String = "",
    ) {
        val current = readEntries(context)
        val next = JSONArray()
        for (i in 0 until current.length()) {
            val item = current.optJSONObject(i) ?: continue
            val sameId = item.optString("taskId", "") == taskId || item.optInt("notifId", 0) == notifId
            if (!sameId) next.put(item)
        }
        val obj = JSONObject().apply {
            put("notifId", notifId)
            put("taskId", taskId)
            put("title", title)
            put("className", className)
            put("notes", notes)
            put("dueDisplay", dueDisplay)
            put("triggerAtEpochMs", triggerAtEpochMs)
            put("soundEnabled", soundEnabled)
            put("bannerPath", bannerPath)
        }
        next.put(obj)
        saveArray(context, next)
    }

    private fun removeEntry(context: Context, notifId: Int, taskId: String?) {
        val current = readEntries(context)
        val next = JSONArray()
        for (i in 0 until current.length()) {
            val item = current.optJSONObject(i) ?: continue
            val matchesTask = !taskId.isNullOrEmpty() && item.optString("taskId", "") == taskId
            val matchesNotif = item.optInt("notifId", 0) == notifId
            if (!matchesTask && !matchesNotif) next.put(item)
        }
        saveArray(context, next)
    }
}
