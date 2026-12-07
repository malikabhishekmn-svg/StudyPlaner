package com.roxyofficial.studyplan

import android.content.Intent
import android.os.Bundle
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        private const val WIDGET_CHANNEL = "com.roxyofficial.studyplan/widgets"
        private const val POMODORO_CHANNEL = "com.roxyofficial.studyplan/pomodoro"
        private const val TASK_REMINDER_CHANNEL = "com.roxyofficial.studyplan/task_reminders"
        private const val AUTH_CHANNEL = "com.roxyofficial.studyplan/auth"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WidgetRefreshScheduler.schedule(this)
        WidgetRefreshScheduler.refreshAllWidgets(applicationContext)
        TaskReminderScheduler.rescheduleAll(this)
    }

    override fun onResume() {
        super.onResume()
        WidgetRefreshScheduler.refreshAllWidgets(applicationContext)
        WidgetRefreshScheduler.schedule(applicationContext)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WIDGET_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "refreshAllWidgets" -> {
                        WidgetRefreshScheduler.refreshAllWidgets(applicationContext)
                        WidgetRefreshScheduler.schedule(applicationContext)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, POMODORO_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startSession" -> {
                        try {
                            val mode = call.argument<String>("mode") ?: "focus"
                            val modeLabel = call.argument<String>("modeLabel") ?: "Focus Session"
                            val targetEndMs = call.argument<Number>("targetEndEpochMs")?.toLong() ?: 0L
                            val durationSec = call.argument<Number>("durationSeconds")?.toInt() ?: (25 * 60)
                            val taskTitle = call.argument<String>("taskTitle") ?: ""
                            val soundEnabled = call.argument<Boolean>("soundEnabled") ?: true
                            val todaySessions = call.argument<Number>("todayFocusSessions")?.toInt() ?: 0
                            val focusMins = call.argument<Number>("focusMins")?.toInt() ?: 25
                            val shortMins = call.argument<Number>("shortBreakMins")?.toInt() ?: 5
                            val longMins = call.argument<Number>("longBreakMins")?.toInt() ?: 15

                            PomodoroPrefsHelper.saveSessionStart(
                                context = applicationContext,
                                mode = mode,
                                modeLabel = modeLabel,
                                targetEndEpochMs = targetEndMs,
                                durationSeconds = durationSec,
                                taskTitle = taskTitle,
                                soundEnabled = soundEnabled,
                                todayFocusSessions = todaySessions,
                                focusMins = focusMins,
                                shortBreakMins = shortMins,
                                longBreakMins = longMins,
                            )

                            val svcIntent = Intent(applicationContext, PomodoroForegroundService::class.java).apply {
                                action = PomodoroForegroundService.ACTION_START
                            }
                            ContextCompat.startForegroundService(applicationContext, svcIntent)
                            PomodoroAlarmScheduler.scheduleExact(applicationContext, targetEndMs)
                            result.success(true)
                        } catch (_: Throwable) {
                            result.success(false)
                        }
                    }
                    "pauseSession" -> {
                        try {
                            val rem = call.argument<Number>("remainingSeconds")?.toInt() ?: 0
                            PomodoroPrefsHelper.savePaused(applicationContext, rem, fromNotification = false)
                            PomodoroAlarmScheduler.cancel(applicationContext)
                            applicationContext.stopService(Intent(applicationContext, PomodoroForegroundService::class.java))
                            result.success(true)
                        } catch (_: Throwable) {
                            result.success(false)
                        }
                    }
                    "stopSession" -> {
                        try {
                            PomodoroPrefsHelper.saveStopped(applicationContext, fromNotification = false)
                            PomodoroAlarmScheduler.cancel(applicationContext)
                            applicationContext.stopService(Intent(applicationContext, PomodoroForegroundService::class.java))
                            result.success(true)
                        } catch (_: Throwable) {
                            result.success(false)
                        }
                    }
                    "triggerAlarm" -> {
                        try {
                            val targetEndMs = call.argument<Number>("targetEndEpochMs")?.toLong() ?: System.currentTimeMillis()
                            val mode = call.argument<String>("mode") ?: "focus"
                            val modeLabel = call.argument<String>("modeLabel") ?: "Focus Session"
                            val durationSec = call.argument<Number>("durationSeconds")?.toInt() ?: (25 * 60)
                            val taskTitle = call.argument<String>("taskTitle") ?: ""
                            PomodoroAlarmScheduler.triggerAlarmOnce(
                                context = applicationContext,
                                targetEndMs = targetEndMs,
                                mode = mode,
                                modeLabel = modeLabel,
                                durationSeconds = durationSec,
                                taskTitle = taskTitle,
                            )
                            result.success(true)
                        } catch (_: Throwable) {
                            result.success(false)
                        }
                    }
                    "dismissAlarm" -> {
                        try {
                            PomodoroPrefsHelper.markAlarmDismissed(applicationContext, "")
                            applicationContext.stopService(Intent(applicationContext, PomodoroAlarmService::class.java))
                            result.success(true)
                        } catch (_: Throwable) {
                            result.success(false)
                        }
                    }
                    "updateSoundEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: true
                        PomodoroPrefsHelper.updateSoundEnabled(applicationContext, enabled)
                        result.success(true)
                    }
                    "getNativeState" -> {
                        val s = PomodoroPrefsHelper.read(applicationContext)
                        result.success(
                            mapOf(
                                "isRunning" to s.isRunning,
                                "mode" to s.mode,
                                "modeLabel" to s.modeLabel,
                                "targetEndEpochMs" to s.targetEndEpochMs,
                                "remainingSeconds" to s.remainingSeconds,
                                "durationSeconds" to s.durationSeconds,
                                "taskTitle" to s.taskTitle,
                                "alarmRinging" to s.alarmRinging,
                                "completedMode" to s.completedMode,
                                "completedModeLabel" to s.completedModeLabel,
                                "completedDurationSeconds" to s.completedDurationSeconds,
                                "completedTaskTitle" to s.completedTaskTitle,
                                "nextMode" to s.nextMode,
                                "nextModeLabel" to s.nextModeLabel,
                                "pendingFlutterAction" to s.pendingFlutterAction,
                                "pendingCompletedFocusSessions" to s.pendingCompletedFocusSessions,
                                "pendingCompletedFocusMinutes" to s.pendingCompletedFocusMinutes,
                            )
                        )
                    }
                    "clearPendingSync" -> {
                        PomodoroPrefsHelper.clearPendingFlutterSync(applicationContext)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, TASK_REMINDER_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "scheduleTaskReminder" -> {
                        try {
                            val notifId = call.argument<Number>("notifId")?.toInt() ?: 0
                            val taskId = call.argument<String>("taskId") ?: ""
                            val title = call.argument<String>("title") ?: "Study Task"
                            val className = call.argument<String>("className") ?: ""
                            val notes = call.argument<String>("notes") ?: ""
                            val dueDisplay = call.argument<String>("dueDisplay") ?: ""
                            val triggerAtMs = call.argument<Number>("triggerAtEpochMs")?.toLong() ?: 0L
                            val soundEnabled = call.argument<Boolean>("soundEnabled") ?: true
                            val bannerPath = call.argument<String>("bannerPath") ?: ""

                            val safeNotifId = if (notifId != 0) notifId else ((taskId.hashCode() and 0x7FFFFFFF).let { if (it == 0) 1 else it })
                            TaskReminderScheduler.schedule(
                                context = applicationContext,
                                notifId = safeNotifId,
                                taskId = taskId,
                                title = title,
                                className = className,
                                notes = notes,
                                dueDisplay = dueDisplay,
                                triggerAtEpochMs = triggerAtMs,
                                soundEnabled = soundEnabled,
                                bannerPath = bannerPath,
                            )
                            result.success(true)
                        } catch (_: Throwable) {
                            result.success(false)
                        }
                    }
                    "cancelTaskReminder" -> {
                        try {
                            val notifId = call.argument<Number>("notifId")?.toInt() ?: 0
                            val taskId = call.argument<String>("taskId")
                            TaskReminderScheduler.cancel(applicationContext, notifId, taskId)
                            result.success(true)
                        } catch (_: Throwable) {
                            result.success(false)
                        }
                    }
                    "rescheduleTaskReminders" -> {
                        try {
                            TaskReminderScheduler.rescheduleAll(applicationContext)
                            result.success(true)
                        } catch (_: Throwable) {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUTH_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getGoogleServerClientId" -> {
                        try {
                            var clientId: String? = null
                            val resId = resources.getIdentifier(
                                "default_web_client_id",
                                "string",
                                packageName
                            )
                            if (resId != 0) {
                                val raw = getString(resId).trim()
                                if (raw.isNotEmpty()) {
                                    clientId = raw
                                }
                            }
                            if (clientId.isNullOrEmpty()) {
                                try {
                                    assets.open("google-services.json").bufferedReader().use { reader ->
                                        val root = org.json.JSONObject(reader.readText())
                                        val clients = root.optJSONArray("client")
                                        if (clients != null) {
                                            outer@ for (i in 0 until clients.length()) {
                                                val c = clients.optJSONObject(i) ?: continue
                                                val oauth = c.optJSONArray("oauth_client") ?: continue
                                                for (j in 0 until oauth.length()) {
                                                    val o = oauth.optJSONObject(j) ?: continue
                                                    if (o.optInt("client_type", 0) == 3) {
                                                        val cid = o.optString("client_id", "").trim()
                                                        if (cid.isNotEmpty()) {
                                                            clientId = cid
                                                            break@outer
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                } catch (_: Throwable) {
                                }
                            }
                            result.success(clientId)
                        } catch (_: Throwable) {
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
