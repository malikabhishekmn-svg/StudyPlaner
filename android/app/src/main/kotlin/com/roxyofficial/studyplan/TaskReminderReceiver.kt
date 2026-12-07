package com.roxyofficial.studyplan

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import android.os.PowerManager
import androidx.core.app.NotificationCompat

class TaskReminderReceiver : BroadcastReceiver() {

    companion object {
        private const val CHANNEL_DEFAULT = "studyplan_alerts_headsup_v2"
        private const val CHANNEL_DEFAULT_NAME = "Study Task Reminders"
        private const val CHANNEL_SILENT = "studyplan_alerts_headsup_v2_silent"
        private const val CHANNEL_SILENT_NAME = "Study Reminders (Silent)"
    }

    override fun onReceive(context: Context, intent: Intent?) {
        val appCtx = context.applicationContext
        val action = intent?.action ?: return

        when (action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            "android.intent.action.QUICKBOOT_POWERON",
            "com.htc.intent.action.QUICKBOOT_POWERON" -> {
                TaskReminderScheduler.rescheduleAll(appCtx)
                return
            }
            TaskReminderScheduler.ACTION_TASK_REMINDER -> {
                val notifId = intent.getIntExtra("notifId", 0)
                val taskId = intent.getStringExtra("taskId") ?: ""
                val title = intent.getStringExtra("title") ?: "Study Task"
                val className = intent.getStringExtra("className") ?: ""
                val notes = intent.getStringExtra("notes") ?: ""
                val dueDisplay = intent.getStringExtra("dueDisplay") ?: ""
                val soundEnabled = intent.getBooleanExtra("soundEnabled", true)
                val bannerPath = intent.getStringExtra("bannerPath") ?: ""

                val safeNotifId = if (notifId != 0) notifId else ((taskId.hashCode() and 0x7FFFFFFF).let { if (it == 0) 1 else it })
                TaskReminderScheduler.removeFiredEntry(appCtx, safeNotifId, taskId)

                wakeScreenBriefly(appCtx)
                postReminderNotification(
                    context = appCtx,
                    notifId = safeNotifId,
                    taskId = taskId,
                    title = title,
                    className = className,
                    notes = notes,
                    dueDisplay = dueDisplay,
                    soundEnabled = soundEnabled,
                    bannerPath = bannerPath,
                )
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun wakeScreenBriefly(context: Context) {
        try {
            val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return
            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                PowerManager.PARTIAL_WAKE_LOCK or PowerManager.ACQUIRE_CAUSES_WAKEUP
            } else {
                PowerManager.SCREEN_DIM_WAKE_LOCK or PowerManager.ACQUIRE_CAUSES_WAKEUP
            }
            val lock = try {
                pm.newWakeLock(flags, "StudyPlaner:TaskReminderWake")
            } catch (_: Throwable) {
                pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "StudyPlaner:TaskReminderWake")
            }
            lock.acquire(5000L)
        } catch (_: Throwable) {
        }
    }

    private fun postReminderNotification(
        context: Context,
        notifId: Int,
        taskId: String,
        title: String,
        className: String,
        notes: String,
        dueDisplay: String,
        soundEnabled: Boolean,
        bannerPath: String = "",
    ) {
        try {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
            val defaultSoundUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            val channelId = if (soundEnabled) CHANNEL_DEFAULT else CHANNEL_SILENT

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                if (soundEnabled) {
                    val attrs = AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                    val ch = NotificationChannel(
                        CHANNEL_DEFAULT,
                        CHANNEL_DEFAULT_NAME,
                        NotificationManager.IMPORTANCE_HIGH
                    ).apply {
                        setSound(defaultSoundUri, attrs)
                        enableVibration(true)
                        vibrationPattern = longArrayOf(0L, 250L, 120L, 250L)
                        enableLights(true)
                        lightColor = NotificationUiHelper.ACCENT_COLOR
                        setShowBadge(true)
                        lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                    }
                    nm.createNotificationChannel(ch)
                } else {
                    val ch = NotificationChannel(
                        CHANNEL_SILENT,
                        CHANNEL_SILENT_NAME,
                        NotificationManager.IMPORTANCE_HIGH
                    ).apply {
                        setSound(null, null)
                        enableVibration(true)
                        vibrationPattern = longArrayOf(0L, 220L, 120L, 220L)
                        enableLights(true)
                        lightColor = NotificationUiHelper.ACCENT_COLOR
                        setShowBadge(true)
                        lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                    }
                    nm.createNotificationChannel(ch)
                }
            }

            val bodyParts = mutableListOf<String>()
            if (className.isNotBlank()) bodyParts.add(className.trim())
            if (dueDisplay.isNotBlank()) bodyParts.add("Due $dueDisplay")
            if (notes.isNotBlank()) bodyParts.add(notes.trim())
            val bodyText = if (bodyParts.isNotEmpty()) {
                bodyParts.joinToString(" • ")
            } else {
                "Time to work on your study task."
            }

            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra("taskId", taskId)
            }
            val piFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            val contentPi = PendingIntent.getActivity(context, notifId, openIntent, piFlags)

            val largeIcon = NotificationUiHelper.loadAppLargeIcon(context)
            val bannerBmp: Bitmap? = try {
                if (bannerPath.isNotBlank()) BitmapFactory.decodeFile(bannerPath) else null
            } catch (_: Throwable) {
                null
            }

            val notifStyle: NotificationCompat.Style = if (bannerBmp != null) {
                NotificationCompat.BigPictureStyle()
                    .bigPicture(bannerBmp)
                    .bigLargeIcon(largeIcon)
                    .setBigContentTitle("Study Reminder: $title")
                    .setSummaryText(bodyText)
            } else {
                NotificationCompat.BigTextStyle().bigText(bodyText)
            }

            val builder = NotificationCompat.Builder(context, channelId)
                .setSmallIcon(R.drawable.ic_stat_notify)
                .setLargeIcon(largeIcon)
                .setColor(NotificationUiHelper.ACCENT_COLOR)
                .setColorized(false)
                .setTicker(NotificationUiHelper.TICKER_TEXT)
                .setContentTitle("Study Reminder: $title")
                .setContentText(bodyText)
                .setStyle(notifStyle)
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_REMINDER)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setAutoCancel(true)
                .setContentIntent(contentPi)
                .setVibrate(longArrayOf(0L, 250L, 120L, 250L))

            if (soundEnabled) {
                builder.setSound(defaultSoundUri)
            }

            nm.notify(notifId, builder.build())
        } catch (_: Throwable) {
        }
    }
}
