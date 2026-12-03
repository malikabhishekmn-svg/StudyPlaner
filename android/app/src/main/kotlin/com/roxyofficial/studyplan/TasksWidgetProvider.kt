package com.roxyofficial.studyplan

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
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
        } catch (_: Throwable) {
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        try {
            super.onReceive(context, intent)
        } catch (_: Throwable) {
        }
        val action = intent.action
        if (action == Intent.ACTION_DATE_CHANGED ||
            action == Intent.ACTION_TIME_CHANGED ||
            action == Intent.ACTION_TIMEZONE_CHANGED ||
            action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            try {
                val mgr = AppWidgetManager.getInstance(context)
                val ids = mgr.getAppWidgetIds(ComponentName(context, TasksWidgetProvider::class.java))
                if (ids.isNotEmpty()) {
                    onUpdate(context, mgr, ids, HomeWidgetPlugin.getData(context))
                }
                WidgetRefreshScheduler.schedule(context)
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

        try {
            WidgetRefreshScheduler.schedule(context)

            val appearance = try {
                WidgetAppearanceHelper.load(widgetData)
            } catch (_: Throwable) {
                WidgetAppearanceHelper.load(null)
            }

            val json = try {
                val raw = widgetData.getString("widget_tasks_json", null)
                if (!raw.isNullOrEmpty()) JSONObject(raw) else JSONObject()
            } catch (_: Throwable) {
                JSONObject()
            }

            val now = Date()
            val todayStr = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(now)
            val dateLabel = SimpleDateFormat("EEE, MMM d", Locale.US).format(now)
            val totalCount = try {
                json.optInt(
                    "totalCount",
                    widgetData.getInt("widget_total_tasks_count", 0)
                )
            } catch (_: Throwable) {
                0
            }
            val pendingCount = try {
                json.optInt(
                    "pendingCount",
                    widgetData.getInt("widget_pending_tasks_count", 0)
                )
            } catch (_: Throwable) {
                0
            }
            val tasksArr = json.optJSONArray("tasks") ?: JSONArray()

            val rowIds = intArrayOf(
                R.id.task_row_0, R.id.task_row_1, R.id.task_row_2, R.id.task_row_3,
                R.id.task_row_4, R.id.task_row_5, R.id.task_row_6, R.id.task_row_7
            )
            val checkIds = intArrayOf(
                R.id.task_check_0, R.id.task_check_1, R.id.task_check_2, R.id.task_check_3,
                R.id.task_check_4, R.id.task_check_5, R.id.task_check_6, R.id.task_check_7
            )
            val titleIds = intArrayOf(
                R.id.task_title_0, R.id.task_title_1, R.id.task_title_2, R.id.task_title_3,
                R.id.task_title_4, R.id.task_title_5, R.id.task_title_6, R.id.task_title_7
            )
            val metaIds = intArrayOf(
                R.id.task_meta_0, R.id.task_meta_1, R.id.task_meta_2, R.id.task_meta_3,
                R.id.task_meta_4, R.id.task_meta_5, R.id.task_meta_6, R.id.task_meta_7
            )

            val doneBmp = try { drawCheckboxBitmap(true, false, appearance) } catch (_: Throwable) { null }
            val pendingBmp = try { drawCheckboxBitmap(false, false, appearance) } catch (_: Throwable) { null }
            val overdueBmp = try { drawCheckboxBitmap(false, true, appearance) } catch (_: Throwable) { null }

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

                    val count = minOf(tasksArr.length(), 8)
                    if (count == 0) {
                        views.setViewVisibility(R.id.tasks_empty_box, View.VISIBLE)
                        views.setViewVisibility(R.id.tasks_list_container, View.GONE)
                    } else {
                        views.setViewVisibility(R.id.tasks_empty_box, View.GONE)
                        views.setViewVisibility(R.id.tasks_list_container, View.VISIBLE)

                        for (i in 0 until 8) {
                            if (i < count) {
                                val task = tasksArr.optJSONObject(i) ?: JSONObject()
                                val taskId = task.optString("id", "")
                                val title = task.optString("title", "Untitled Task")
                                val completed = task.optBoolean("completed", false)
                                val deadline = task.optString("deadline", "")
                                val isOverdue = !completed && (
                                    (deadline.isNotEmpty() && deadline < todayStr) ||
                                        task.optBoolean("isOverdue", false)
                                    )
                                val meta = task.optString("meta", "")

                                views.setViewVisibility(rowIds[i], View.VISIBLE)
                                views.setInt(
                                    rowIds[i],
                                    "setBackgroundResource",
                                    if (isOverdue) appearance.overdueCardDrawableRes else appearance.cardDrawableRes
                                )
                                views.setTextViewText(titleIds[i], title)
                                views.setTextColor(titleIds[i], appearance.textPrimary)

                                if (meta.isNotEmpty()) {
                                    views.setViewVisibility(metaIds[i], View.VISIBLE)
                                    views.setTextViewText(metaIds[i], meta)
                                    views.setTextColor(
                                        metaIds[i],
                                        if (isOverdue) {
                                            Color.parseColor(if (appearance.isLight) "#DC2626" else "#FCA5A5")
                                        } else {
                                            appearance.accentSoftColor
                                        }
                                    )
                                    views.setInt(
                                        metaIds[i],
                                        "setBackgroundResource",
                                        if (isOverdue) R.drawable.widget_badge_meta_overdue else R.drawable.widget_badge_meta
                                    )
                                } else {
                                    views.setViewVisibility(metaIds[i], View.GONE)
                                }

                                val bmp = when {
                                    completed -> doneBmp
                                    isOverdue -> overdueBmp
                                    else -> pendingBmp
                                }
                                if (bmp != null) {
                                    views.setImageViewBitmap(checkIds[i], bmp)
                                } else {
                                    views.setImageViewResource(
                                        checkIds[i],
                                        when {
                                            completed -> R.drawable.widget_check_done
                                            isOverdue -> R.drawable.widget_check_overdue
                                            else -> R.drawable.widget_check_empty
                                        }
                                    )
                                }

                                if (taskId.isNotEmpty()) {
                                    try {
                                        val toggleIntent = WidgetAppearanceHelper.buildBackgroundToggleIntent(
                                            context,
                                            taskId,
                                            1000 + i
                                        )
                                        views.setOnClickPendingIntent(checkIds[i], toggleIntent)
                                    } catch (_: Throwable) {
                                    }
                                }
                            } else {
                                views.setViewVisibility(rowIds[i], View.GONE)
                            }
                        }
                    }

                    appWidgetManager.updateAppWidget(widgetId, views)
                } catch (_: Throwable) {
                    pushSafeFallback(context, appWidgetManager, widgetId, launchIntent)
                }
            }
        } catch (_: Throwable) {
            appWidgetIds.forEach { widgetId ->
                pushSafeFallback(context, appWidgetManager, widgetId, launchIntent)
            }
        }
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
            fallback.setViewVisibility(R.id.tasks_list_container, View.GONE)
            appWidgetManager.updateAppWidget(widgetId, fallback)
        } catch (_: Throwable) {
        }
    }

    private fun drawCheckboxBitmap(
        completed: Boolean,
        isOverdue: Boolean,
        appearance: WidgetAppearanceConfig
    ): Bitmap {
        val size = 32
        val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)
        val rect = RectF(3f, 3f, size - 3f, size - 3f)
        val radius = 8f

        if (completed) {
            val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor("#10B981")
                style = Paint.Style.FILL
            }
            canvas.drawRoundRect(rect, radius, radius, fillPaint)

            val checkPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.WHITE
                style = Paint.Style.STROKE
                strokeWidth = 3.4f
                strokeCap = Paint.Cap.ROUND
                strokeJoin = Paint.Join.ROUND
            }
            val path = Path().apply {
                moveTo(size * 0.30f, size * 0.52f)
                lineTo(size * 0.45f, size * 0.66f)
                lineTo(size * 0.72f, size * 0.36f)
            }
            canvas.drawPath(path, checkPaint)
        } else {
            val bgPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor(if (appearance.isLight) "#FFFFFF" else "#0A0A0D")
                style = Paint.Style.FILL
            }
            canvas.drawRoundRect(rect, radius, radius, bgPaint)

            val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = if (isOverdue) Color.parseColor("#EF4444") else appearance.accentColor
                style = Paint.Style.STROKE
                strokeWidth = 3.2f
            }
            canvas.drawRoundRect(rect, radius, radius, strokePaint)
        }
        return bmp
    }
}
