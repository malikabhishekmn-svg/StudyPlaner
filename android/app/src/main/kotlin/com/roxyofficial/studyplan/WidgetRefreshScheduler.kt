package com.roxyofficial.studyplan

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import es.antonborri.home_widget.HomeWidgetPlugin
import java.util.Calendar

object WidgetRefreshScheduler {

    const val ACTION_PERIODIC_REFRESH = "com.roxyofficial.studyplan.ACTION_WIDGET_PERIODIC_REFRESH"
    const val ACTION_MIDNIGHT_REFRESH = "com.roxyofficial.studyplan.ACTION_WIDGET_MIDNIGHT_REFRESH"

    private const val REQ_PERIODIC = 41001
    private const val REQ_MIDNIGHT = 41002

    fun schedule(context: Context) {
        try {
            val appCtx = context.applicationContext
            val alarmManager = appCtx.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return

            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }

            // 1. Periodic 15-minute refresh (battery-friendly, no special permission required)
            val periodicIntent = Intent(appCtx, WidgetRefreshReceiver::class.java).apply {
                action = ACTION_PERIODIC_REFRESH
            }
            val periodicPi = PendingIntent.getBroadcast(appCtx, REQ_PERIODIC, periodicIntent, flags)
            val firstTrigger = System.currentTimeMillis() + AlarmManager.INTERVAL_FIFTEEN_MINUTES
            alarmManager.setInexactRepeating(
                AlarmManager.RTC,
                firstTrigger,
                AlarmManager.INTERVAL_FIFTEEN_MINUTES,
                periodicPi
            )

            // 2. Next midnight rollover refresh (00:00:05 local time)
            val cal = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_YEAR, 1)
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 5)
                set(Calendar.MILLISECOND, 0)
            }
            val midnightIntent = Intent(appCtx, WidgetRefreshReceiver::class.java).apply {
                action = ACTION_MIDNIGHT_REFRESH
            }
            val midnightPi = PendingIntent.getBroadcast(appCtx, REQ_MIDNIGHT, midnightIntent, flags)
            var scheduledMidnight = false
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    if (alarmManager.canScheduleExactAlarms()) {
                        alarmManager.setExactAndAllowWhileIdle(
                            AlarmManager.RTC_WAKEUP,
                            cal.timeInMillis,
                            midnightPi
                        )
                        scheduledMidnight = true
                    }
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setExactAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        cal.timeInMillis,
                        midnightPi
                    )
                    scheduledMidnight = true
                }
            } catch (_: Throwable) {
            }
            if (!scheduledMidnight) {
                try {
                    val showIntent = Intent(appCtx, MainActivity::class.java).apply {
                        this.flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
                    }
                    val showPi = PendingIntent.getActivity(appCtx, REQ_MIDNIGHT + 10, showIntent, flags)
                    alarmManager.setAlarmClock(
                        AlarmManager.AlarmClockInfo(cal.timeInMillis, showPi),
                        midnightPi
                    )
                    scheduledMidnight = true
                } catch (_: Throwable) {
                }
            }
            if (!scheduledMidnight) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, cal.timeInMillis, midnightPi)
                } else {
                    alarmManager.set(AlarmManager.RTC_WAKEUP, cal.timeInMillis, midnightPi)
                }
            }
        } catch (_: Exception) {
        }
    }

    private fun broadcastAndRefresh(
        appCtx: Context,
        mgr: AppWidgetManager,
        cls: Class<out es.antonborri.home_widget.HomeWidgetProvider>,
        provider: es.antonborri.home_widget.HomeWidgetProvider,
        prefs: android.content.SharedPreferences,
    ) {
        try {
            val ids = mgr.getAppWidgetIds(ComponentName(appCtx, cls))
            if (ids.isEmpty()) return

            // Direct immediate update from HomeWidgetPreferences
            provider.onUpdate(appCtx, mgr, ids, prefs)

            if (cls == TasksWidgetProvider::class.java) {
                mgr.notifyAppWidgetViewDataChanged(ids, R.id.widget_tasks_list)
            }

            // Explicit ACTION_APPWIDGET_UPDATE broadcast so MIUI / Android launchers invalidate cache
            val updateIntent = Intent(appCtx, cls).apply {
                action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
            }
            appCtx.sendBroadcast(updateIntent)
        } catch (_: Exception) {
        }
    }

    fun refreshAllWidgets(context: Context) {
        try {
            val appCtx = context.applicationContext
            val mgr = AppWidgetManager.getInstance(appCtx)
            val prefs = HomeWidgetPlugin.getData(appCtx)

            broadcastAndRefresh(
                appCtx,
                mgr,
                ALCountdownWidgetProvider::class.java,
                ALCountdownWidgetProvider(),
                prefs
            )
            broadcastAndRefresh(
                appCtx,
                mgr,
                TasksWidgetProvider::class.java,
                TasksWidgetProvider(),
                prefs
            )
            broadcastAndRefresh(
                appCtx,
                mgr,
                CalendarWidgetProvider::class.java,
                CalendarWidgetProvider(),
                prefs
            )
        } catch (_: Exception) {
        }
    }
}
