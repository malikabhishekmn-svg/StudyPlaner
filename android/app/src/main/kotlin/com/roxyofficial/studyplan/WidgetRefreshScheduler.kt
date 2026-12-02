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

            // 1. Periodic 15-minute refresh (inexact repeating, battery-friendly, no special permission)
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
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC, cal.timeInMillis, midnightPi)
            } else {
                alarmManager.set(AlarmManager.RTC, cal.timeInMillis, midnightPi)
            }
        } catch (_: Exception) {
        }
    }

    fun refreshAllWidgets(context: Context) {
        try {
            val appCtx = context.applicationContext
            val mgr = AppWidgetManager.getInstance(appCtx)
            val prefs = HomeWidgetPlugin.getData(appCtx)

            val countdownIds = mgr.getAppWidgetIds(ComponentName(appCtx, ALCountdownWidgetProvider::class.java))
            if (countdownIds.isNotEmpty()) {
                ALCountdownWidgetProvider().onUpdate(appCtx, mgr, countdownIds, prefs)
            }

            val tasksIds = mgr.getAppWidgetIds(ComponentName(appCtx, TasksWidgetProvider::class.java))
            if (tasksIds.isNotEmpty()) {
                TasksWidgetProvider().onUpdate(appCtx, mgr, tasksIds, prefs)
            }

            val calendarIds = mgr.getAppWidgetIds(ComponentName(appCtx, CalendarWidgetProvider::class.java))
            if (calendarIds.isNotEmpty()) {
                CalendarWidgetProvider().onUpdate(appCtx, mgr, calendarIds, prefs)
            }
        } catch (_: Exception) {
        }
    }
}
