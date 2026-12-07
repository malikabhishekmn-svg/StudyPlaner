package com.roxyofficial.studyplan

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class TasksWidgetProvider : HomeWidgetProvider() {

    override fun onEnabled(context: Context) {
        try {
            super.onEnabled(context)
            WidgetRefreshScheduler.schedule(context)
            val mgr = AppWidgetManager.getInstance(context)
            val ids = mgr.getAppWidgetIds(ComponentName(context, TasksWidgetProvider::class.java))
            if (ids.isNotEmpty()) {
                onUpdate(context, mgr, ids, HomeWidgetPlugin.getData(context))
            }
        } catch (_: Throwable) {
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        try {
            super.onReceive(context, intent)
        } catch (_: Throwable) {
        }
        val action = intent.action
        val isExplicitWidgetUpdate = action == AppWidgetManager.ACTION_APPWIDGET_UPDATE ||
            action == AppWidgetManager.ACTION_APPWIDGET_OPTIONS_CHANGED
        val isSystemClockUpdate = action == Intent.ACTION_DATE_CHANGED ||
            action == Intent.ACTION_TIME_CHANGED ||
            action == Intent.ACTION_TIMEZONE_CHANGED ||
            action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED

        if (isSystemClockUpdate) {
            try {
                val mgr = AppWidgetManager.getInstance(context)
                val ids = mgr.getAppWidgetIds(ComponentName(context, TasksWidgetProvider::class.java))
                if (ids.isNotEmpty()) {
                    onUpdate(context, mgr, ids, HomeWidgetPlugin.getData(context))
                }
                WidgetRefreshScheduler.schedule(context)
            } catch (_: Throwable) {
            }
        } else if (isExplicitWidgetUpdate) {
            // Ensure ListView dataset is invalidated after HomeWidget.updateWidget broadcasts
            try {
                val mgr = AppWidgetManager.getInstance(context)
                val ids = mgr.getAppWidgetIds(ComponentName(context, TasksWidgetProvider::class.java))
                if (ids.isNotEmpty()) {
                    mgr.notifyAppWidgetViewDataChanged(ids, R.id.widget_tasks_list)
                }
            } catch (_: Throwable) {
            }
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val launchIntent = try {
            WidgetAppearanceHelper.buildLaunchPendingIntent(context)
        } catch (_: Throwable) {
            null
        }
        val toggleTemplate = try {
            WidgetAppearanceHelper.buildBackgroundToggleTemplateIntent(context)
        } catch (_: Throwable) {
            null
        }

        try {
            WidgetRefreshScheduler.schedule(context)

            val freshData = try {
                HomeWidgetPlugin.getData(context)
            } catch (_: Throwable) {
                widgetData
            }

            val appearance = try {
                WidgetAppearanceHelper.load(freshData)
            } catch (_: Throwable) {
                WidgetAppearanceHelper.load(null)
            }

            val json = try {
                val raw = freshData.getString("widget_tasks_json", null)
                if (!raw.isNullOrEmpty()) JSONObject(raw) else JSONObject()
            } catch (_: Throwable) {
                JSONObject()
            }

            val now = Date()
            val dateLabel = SimpleDateFormat("EEE, MMM d", Locale.US).format(now)
            val tasksArr = json.optJSONArray("tasks") ?: JSONArray()
            val fallbackPending = countPendingInArray(tasksArr)
            val totalCount = try {
                if (json.has("totalCount")) {
                    json.optInt("totalCount", tasksArr.length())
                } else {
                    freshData.getInt("widget_total_tasks_count", tasksArr.length())
                }
            } catch (_: Throwable) {
                tasksArr.length()
            }
            val pendingCount = try {
                if (json.has("pendingCount")) {
                    json.optInt("pendingCount", fallbackPending)
                } else {
                    freshData.getInt("widget_pending_tasks_count", fallbackPending)
                }
            } catch (_: Throwable) {
                fallbackPending
            }

            appWidgetIds.forEach { widgetId ->
                try {
                    val views = RemoteViews(context.packageName, R.layout.widget_tasks)
                    if (launchIntent != null) {
                        views.setOnClickPendingIntent(R.id.widget_tasks_root, launchIntent)
                    }

                    views.setImageViewResource(R.id.widget_bg_image, appearance.bgDrawableRes)
                    if (appearance.bgAlpha255 < 250) {
                        try {
                            views.setInt(R.id.widget_bg_image, "setImageAlpha", appearance.bgAlpha255)
                        } catch (_: Throwable) {
                        }
                    }

                    views.setTextColor(R.id.tasks_header_title, appearance.textPrimary)
                    views.setTextViewText(R.id.tasks_date_label, dateLabel)
                    views.setTextColor(R.id.tasks_date_label, appearance.textMuted)

                    views.setInt(R.id.tasks_total_badge, "setBackgroundResource", appearance.pillDrawableRes)
                    views.setTextColor(R.id.tasks_total_badge, appearance.textSecondary)
                    views.setTextViewText(R.id.tasks_total_badge, "$totalCount Total")
                    views.setTextViewText(
                        R.id.tasks_pending_badge,
                        if (pendingCount > 0) "$pendingCount Left" else "All Done"
                    )
                    views.setInt(
                        R.id.tasks_pending_badge,
                        "setBackgroundResource",
                        if (pendingCount > 0) R.drawable.widget_badge_blue else R.drawable.widget_badge_green
                    )

                    views.setInt(R.id.tasks_empty_box, "setBackgroundResource", appearance.cardDrawableRes)
                    views.setTextColor(R.id.tasks_empty_title, appearance.textPrimary)
                    views.setTextColor(R.id.tasks_empty_subtitle, appearance.textMuted)

                    val serviceIntent = Intent(context, TasksWidgetService::class.java).apply {
                        putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId)
                        data = Uri.parse(toUri(Intent.URI_INTENT_SCHEME))
                    }
                    @Suppress("DEPRECATION")
                    views.setRemoteAdapter(R.id.widget_tasks_list, serviceIntent)
                    views.setEmptyView(R.id.widget_tasks_list, R.id.tasks_empty_box)
                    if (toggleTemplate != null) {
                        views.setPendingIntentTemplate(R.id.widget_tasks_list, toggleTemplate)
                    }

                    if (tasksArr.length() == 0) {
                        views.setViewVisibility(R.id.tasks_empty_box, View.VISIBLE)
                        views.setViewVisibility(R.id.widget_tasks_list, View.GONE)
                    } else {
                        views.setViewVisibility(R.id.tasks_empty_box, View.GONE)
                        views.setViewVisibility(R.id.widget_tasks_list, View.VISIBLE)
                    }

                    appWidgetManager.updateAppWidget(widgetId, views)
                } catch (_: Throwable) {
                    pushSafeFallback(context, appWidgetManager, widgetId, launchIntent)
                }
            }

            if (appWidgetIds.isNotEmpty()) {
                appWidgetManager.notifyAppWidgetViewDataChanged(appWidgetIds, R.id.widget_tasks_list)
            }
        } catch (_: Throwable) {
            appWidgetIds.forEach { widgetId ->
                pushSafeFallback(context, appWidgetManager, widgetId, launchIntent)
            }
        }
    }

    private fun countPendingInArray(arr: JSONArray): Int {
        var count = 0
        for (i in 0 until arr.length()) {
            val obj = arr.optJSONObject(i) ?: continue
            if (!obj.optBoolean("completed", false)) count++
        }
        return count
    }

    private fun pushSafeFallback(
        context: Context,
        appWidgetManager: AppWidgetManager,
        widgetId: Int,
        launchIntent: android.app.PendingIntent?
    ) {
        try {
            val fallback = RemoteViews(context.packageName, R.layout.widget_tasks)
            if (launchIntent != null) {
                fallback.setOnClickPendingIntent(R.id.widget_tasks_root, launchIntent)
            }
            fallback.setViewVisibility(R.id.tasks_empty_box, View.VISIBLE)
            fallback.setViewVisibility(R.id.widget_tasks_list, View.GONE)
            appWidgetManager.updateAppWidget(widgetId, fallback)
        } catch (_: Throwable) {
        }
    }
}
