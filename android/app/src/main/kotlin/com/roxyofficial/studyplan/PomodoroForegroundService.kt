package com.roxyofficial.studyplan

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.app.NotificationCompat

class PomodoroForegroundService : Service() {

    companion object {
        const val CHANNEL_ID = "studyplan_timer_ongoing_v2"
        const val NOTIF_ID = 61001

        const val ACTION_START = "com.roxyofficial.studyplan.POMODORO_START"
        const val ACTION_PAUSE = "com.roxyofficial.studyplan.POMODORO_PAUSE"
        const val ACTION_STOP = "com.roxyofficial.studyplan.POMODORO_STOP"
    }

    private val handler = Handler(Looper.getMainLooper())
    private var tickerRunning = false

    private val tickRunnable = object : Runnable {
        override fun run() {
            val snap = PomodoroPrefsHelper.read(applicationContext)
            if (!snap.isRunning || snap.targetEndEpochMs <= 0L) {
                stopTickerAndService()
                return
            }

            val remMs = snap.targetEndEpochMs - System.currentTimeMillis()
            if (remMs <= 0L) {
                tickerRunning = false
                handler.removeCallbacks(this)
                PomodoroAlarmScheduler.triggerAlarmOnce(
                    context = applicationContext,
                    targetEndMs = snap.targetEndEpochMs,
                    mode = snap.mode,
                    modeLabel = snap.modeLabel,
                    durationSeconds = snap.durationSeconds,
                    taskTitle = snap.taskTitle,
                )
                stopSelf()
                return
            }

            val remSec = ((remMs + 999L) / 1000L).toInt().coerceAtLeast(1)
            PomodoroPrefsHelper.updateRemaining(applicationContext, remSec)

            val mgr = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            mgr?.notify(NOTIF_ID, buildLiveNotification(snap, remSec))

            handler.postDelayed(this, 1000L)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        ensureChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_PAUSE -> {
                val snap = PomodoroPrefsHelper.read(applicationContext)
                val remSec = if (snap.targetEndEpochMs > 0L) {
                    ((snap.targetEndEpochMs - System.currentTimeMillis()) / 1000L).toInt().coerceAtLeast(1)
                } else {
                    snap.remainingSeconds
                }
                PomodoroPrefsHelper.savePaused(applicationContext, remSec, fromNotification = true)
                PomodoroAlarmScheduler.cancel(applicationContext)
                stopTickerAndService()
                return START_NOT_STICKY
            }
            ACTION_STOP -> {
                PomodoroPrefsHelper.saveStopped(applicationContext, fromNotification = true)
                PomodoroAlarmScheduler.cancel(applicationContext)
                stopTickerAndService()
                return START_NOT_STICKY
            }
        }

        val snap = PomodoroPrefsHelper.read(applicationContext)
        if (!snap.isRunning || snap.targetEndEpochMs <= 0L) {
            stopSelf()
            return START_NOT_STICKY
        }

        val remMs = snap.targetEndEpochMs - System.currentTimeMillis()
        if (remMs <= 0L) {
            PomodoroAlarmScheduler.triggerAlarmOnce(
                context = applicationContext,
                targetEndMs = snap.targetEndEpochMs,
                mode = snap.mode,
                modeLabel = snap.modeLabel,
                durationSeconds = snap.durationSeconds,
                taskTitle = snap.taskTitle,
            )
            stopSelf()
            return START_NOT_STICKY
        }

        val remSec = ((remMs + 999L) / 1000L).toInt().coerceAtLeast(1)
        val notif = buildLiveNotification(snap, remSec)
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startForeground(
                    NOTIF_ID,
                    notif,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE or
                        ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
                )
            } else {
                startForeground(NOTIF_ID, notif)
            }
        } catch (_: Throwable) {
            startForeground(NOTIF_ID, notif)
        }

        PomodoroAlarmScheduler.scheduleExact(applicationContext, snap.targetEndEpochMs)

        if (!tickerRunning) {
            tickerRunning = true
            handler.removeCallbacks(tickRunnable)
            handler.postDelayed(tickRunnable, 1000L)
        }

        return START_STICKY
    }

    override fun onDestroy() {
        tickerRunning = false
        handler.removeCallbacks(tickRunnable)
        super.onDestroy()
    }

    private fun stopTickerAndService() {
        tickerRunning = false
        handler.removeCallbacks(tickRunnable)
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                stopForeground(STOP_FOREGROUND_REMOVE)
            } else {
                @Suppress("DEPRECATION")
                stopForeground(true)
            }
        } catch (_: Throwable) {
        }
        stopSelf()
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val mgr = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
            val existing = mgr.getNotificationChannel(CHANNEL_ID)
            if (existing == null) {
                val ch = NotificationChannel(
                    CHANNEL_ID,
                    "Pomodoro Live Timer",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Ongoing countdown notification while Focus or Break is active"
                    setSound(null, null)
                    enableVibration(false)
                    setShowBadge(false)
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                }
                mgr.createNotificationChannel(ch)
            }
        }
    }

    private fun formatClock(seconds: Int): String {
        val safe = seconds.coerceAtLeast(0)
        val m = safe / 60
        val s = safe % 60
        return String.format(java.util.Locale.US, "%02d:%02d", m, s)
    }

    private fun buildLiveNotification(snap: PomodoroPrefsHelper.Snapshot, remSec: Int): Notification {
        val piFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }

        val openIntent = Intent(applicationContext, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPi = PendingIntent.getActivity(applicationContext, 61010, openIntent, piFlags)

        val pauseIntent = Intent(applicationContext, PomodoroForegroundService::class.java).apply {
            action = ACTION_PAUSE
        }
        val pausePi = PendingIntent.getService(applicationContext, 61011, pauseIntent, piFlags)

        val stopIntent = Intent(applicationContext, PomodoroForegroundService::class.java).apply {
            action = ACTION_STOP
        }
        val stopPi = PendingIntent.getService(applicationContext, 61012, stopIntent, piFlags)

        val title = "${snap.modeLabel} — ${formatClock(remSec)} remaining"
        val subtitle = if (snap.taskTitle.isNotEmpty()) {
            "Working on: ${snap.taskTitle}"
        } else {
            "StudyPlaner timer running in background"
        }

        return NotificationCompat.Builder(applicationContext, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_notify)
            .setLargeIcon(NotificationUiHelper.loadAppLargeIcon(applicationContext))
            .setColor(NotificationUiHelper.ACCENT_COLOR)
            .setColorized(false)
            .setContentTitle(title)
            .setContentText(subtitle)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setShowWhen(false)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_PROGRESS)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setContentIntent(openPi)
            .addAction(0, "Pause", pausePi)
            .addAction(0, "Stop", stopPi)
            .build()
    }
}
