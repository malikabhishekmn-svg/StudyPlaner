package com.roxyofficial.studyplan

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat

class PomodoroAlarmService : Service() {

    companion object {
        const val CHANNEL_ID = "pomodoro_alarm_ring_v2"
        const val NOTIF_ID = 61002

        const val ACTION_START_ALARM = "com.roxyofficial.studyplan.ALARM_START"
        const val ACTION_DISMISS_ALARM = "com.roxyofficial.studyplan.ALARM_DISMISS"
        const val ACTION_START_NEXT = "com.roxyofficial.studyplan.ALARM_START_NEXT"
    }

    private var mediaPlayer: MediaPlayer? = null
    private var vibrator: Vibrator? = null
    private var wakeLock: PowerManager.WakeLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        ensureChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_DISMISS_ALARM -> {
                PomodoroPrefsHelper.markAlarmDismissed(applicationContext, "completed_dismissed")
                stopAlarmAndSelf()
                return START_NOT_STICKY
            }
            ACTION_START_NEXT -> {
                handleStartNextAndOpenApp(openMainApp = true)
                return START_NOT_STICKY
            }
        }

        val snap = PomodoroPrefsHelper.read(applicationContext)
        val notif = buildAlarmNotification(snap)

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startForeground(
                    NOTIF_ID,
                    notif,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK or
                        ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
                )
            } else {
                startForeground(NOTIF_ID, notif)
            }
        } catch (_: Throwable) {
            startForeground(NOTIF_ID, notif)
        }

        acquireShortWakeLock()
        if (snap.soundEnabled) {
            startLoopingAlarmSound()
        }
        startLoopingVibration()

        // Try launching full-screen alarm UI directly as well (fullScreenIntent handles lock screen)
        try {
            val fullIntent = Intent(applicationContext, FullScreenAlarmActivity::class.java).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP
                )
            }
            startActivity(fullIntent)
        } catch (_: Throwable) {
        }

        return START_NOT_STICKY
    }

    private fun handleStartNextAndOpenApp(openMainApp: Boolean) {
        val snap = PomodoroPrefsHelper.read(applicationContext)
        val now = System.currentTimeMillis()
        val nextDurationSec = snap.nextDurationSeconds.coerceAtLeast(60)
        val nextTargetEnd = now + (nextDurationSec * 1000L)

        PomodoroPrefsHelper.saveSessionStart(
            context = applicationContext,
            mode = snap.nextMode,
            modeLabel = snap.nextModeLabel,
            targetEndEpochMs = nextTargetEnd,
            durationSeconds = nextDurationSec,
            taskTitle = snap.completedTaskTitle,
            soundEnabled = snap.soundEnabled,
            todayFocusSessions = snap.todayFocusSessions,
            focusMins = snap.focusMins,
            shortBreakMins = snap.shortBreakMins,
            longBreakMins = snap.longBreakMins,
        )
        PomodoroPrefsHelper.markAlarmDismissed(applicationContext, "started_next")

        try {
            val svcIntent = Intent(applicationContext, PomodoroForegroundService::class.java).apply {
                action = PomodoroForegroundService.ACTION_START
            }
            ContextCompat.startForegroundService(applicationContext, svcIntent)
        } catch (_: Throwable) {
        }

        stopAlarmAndSelf()

        if (openMainApp) {
            try {
                val mainIntent = Intent(applicationContext, MainActivity::class.java).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                }
                startActivity(mainIntent)
            } catch (_: Throwable) {
            }
        }
    }

    private fun acquireShortWakeLock() {
        try {
            if (wakeLock?.isHeld == true) return
            val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return
            @Suppress("DEPRECATION")
            wakeLock = pm.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK,
                "StudyPlaner:PomodoroAlarmWakeLock"
            ).apply {
                acquire(3 * 60 * 1000L)
            }
        } catch (_: Throwable) {
        }
    }

    private fun startLoopingAlarmSound() {
        try {
            mediaPlayer?.release()
            val alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)

            val player = MediaPlayer()
            player.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            if (alarmUri != null) {
                player.setDataSource(applicationContext, alarmUri)
            } else {
                val afd = resources.openRawResourceFd(R.raw.notify)
                player.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                afd.close()
            }
            player.isLooping = true
            player.prepare()
            player.start()
            mediaPlayer = player
        } catch (_: Throwable) {
            try {
                val fallbackPlayer = MediaPlayer.create(applicationContext, R.raw.notify)
                fallbackPlayer?.apply {
                    isLooping = true
                    start()
                }
                mediaPlayer = fallbackPlayer
            } catch (_: Throwable) {
            }
        }
    }

    private fun startLoopingVibration() {
        try {
            val vib = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager)?.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            } ?: return
            vibrator = vib

            val pattern = longArrayOf(0L, 650L, 450L)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vib.vibrate(VibrationEffect.createWaveform(pattern, 0))
            } else {
                @Suppress("DEPRECATION")
                vib.vibrate(pattern, 0)
            }
        } catch (_: Throwable) {
        }
    }

    private fun stopAlarmAndSelf() {
        try {
            mediaPlayer?.stop()
        } catch (_: Throwable) {
        }
        try {
            mediaPlayer?.release()
        } catch (_: Throwable) {
        }
        mediaPlayer = null

        try {
            vibrator?.cancel()
        } catch (_: Throwable) {
        }
        vibrator = null

        try {
            if (wakeLock?.isHeld == true) {
                wakeLock?.release()
            }
        } catch (_: Throwable) {
        }
        wakeLock = null

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                stopForeground(STOP_FOREGROUND_REMOVE)
            } else {
                @Suppress("DEPRECATION")
                stopForeground(true)
            }
        } catch (_: Throwable) {
        }
        try {
            val mgr = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            mgr?.cancel(NOTIF_ID)
        } catch (_: Throwable) {
        }
        stopSelf()
    }

    override fun onDestroy() {
        try {
            mediaPlayer?.stop()
            mediaPlayer?.release()
        } catch (_: Throwable) {
        }
        mediaPlayer = null
        try {
            vibrator?.cancel()
        } catch (_: Throwable) {
        }
        try {
            if (wakeLock?.isHeld == true) wakeLock?.release()
        } catch (_: Throwable) {
        }
        super.onDestroy()
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val mgr = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
            if (mgr.getNotificationChannel(CHANNEL_ID) == null) {
                val ch = NotificationChannel(
                    CHANNEL_ID,
                    "Pomodoro Alarm",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Full-screen alarm alert when Pomodoro Focus or Break ends"
                    setSound(null, null)
                    enableVibration(false)
                    enableLights(true)
                    lightColor = NotificationUiHelper.ACCENT_COLOR
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                }
                mgr.createNotificationChannel(ch)
            }
        }
    }

    private fun buildAlarmNotification(snap: PomodoroPrefsHelper.Snapshot): Notification {
        val piFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }

        val fullScreenIntent = Intent(applicationContext, FullScreenAlarmActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        val fullScreenPi = PendingIntent.getActivity(applicationContext, 61020, fullScreenIntent, piFlags)

        val dismissIntent = Intent(applicationContext, PomodoroAlarmService::class.java).apply {
            action = ACTION_DISMISS_ALARM
        }
        val dismissPi = PendingIntent.getService(applicationContext, 61021, dismissIntent, piFlags)

        val nextIntent = Intent(applicationContext, PomodoroAlarmService::class.java).apply {
            action = ACTION_START_NEXT
        }
        val nextPi = PendingIntent.getService(applicationContext, 61022, nextIntent, piFlags)

        val title = if (snap.completedMode == "focus") {
            "Focus Session Complete!"
        } else {
            "Break Time Over!"
        }
        val mins = (snap.completedDurationSeconds / 60).coerceAtLeast(1)
        val body = if (snap.completedTaskTitle.isNotEmpty()) {
            "$mins min finished • ${snap.completedTaskTitle}"
        } else {
            "$mins min ${snap.completedModeLabel.lowercase()} finished"
        }

        return NotificationCompat.Builder(applicationContext, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_notify)
            .setLargeIcon(NotificationUiHelper.loadAppLargeIcon(applicationContext))
            .setColor(NotificationUiHelper.ACCENT_COLOR)
            .setColorized(false)
            .setTicker(NotificationUiHelper.TICKER_TEXT)
            .setContentTitle(title)
            .setContentText(body)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setFullScreenIntent(fullScreenPi, true)
            .setContentIntent(fullScreenPi)
            .addAction(0, "Dismiss Alarm", dismissPi)
            .addAction(0, "Start ${snap.nextModeLabel}", nextPi)
            .build()
    }
}
