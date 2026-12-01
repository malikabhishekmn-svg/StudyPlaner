package com.roxyofficial.studyplan

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import org.json.JSONObject

class TasksWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val raw = widgetData.getString("widget_tasks_json", null)
        val json = try {
            if (!raw.isNullOrEmpty()) JSONObject(raw) else JSONObject()
        } catch (_: Exception) {
            JSONObject()
        }

        val dateLabel = json.optString("dateLabel", "Today")
        val totalCount = json.optInt("totalCount", 0)
        val pendingCount = json.optInt("pendingCount", 0)
        val tasksArr = json.optJSONArray("tasks") ?: JSONArray()

        val rowIds = intArrayOf(R.id.task_row_0, R.id.task_row_1, R.id.task_row_2, R.id.task_row_3)
        val checkIds = intArrayOf(R.id.task_check_0, R.id.task_check_1, R.id.task_check_2, R.id.task_check_3)
        val titleIds = intArrayOf(R.id.task_title_0, R.id.task_title_1, R.id.task_title_2, R.id.task_title_3)
        val metaIds = intArrayOf(R.id.task_meta_0, R.id.task_meta_1, R.id.task_meta_2, R.id.task_meta_3)

        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.widget_tasks)

            val launchIntent = HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java)
            views.setOnClickPendingIntent(R.id.widget_tasks_root, launchIntent)

            views.setTextViewText(R.id.tasks_date_label, dateLabel)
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

            val count = minOf(tasksArr.length(), 4)
            if (count == 0) {
                views.setViewVisibility(R.id.tasks_empty_box, View.VISIBLE)
                views.setViewVisibility(R.id.tasks_list_container, View.GONE)
            } else {
                views.setViewVisibility(R.id.tasks_empty_box, View.GONE)
                views.setViewVisibility(R.id.tasks_list_container, View.VISIBLE)

                for (i in 0 until 4) {
                    if (i < count) {
                        val task = tasksArr.optJSONObject(i) ?: JSONObject()
                        val taskId = task.optString("id", "")
                        val title = task.optString("title", "Untitled Task")
                        val completed = task.optBoolean("completed", false)
                        val isOverdue = task.optBoolean("isOverdue", false)
                        val meta = task.optString("meta", "")

                        views.setViewVisibility(rowIds[i], View.VISIBLE)
                        views.setInt(
                            rowIds[i],
                            "setBackgroundResource",
                            if (isOverdue) R.drawable.widget_card_overdue_bg else R.drawable.widget_card_bg
                        )
                        views.setTextViewText(titleIds[i], title)

                        if (meta.isNotEmpty()) {
                            views.setViewVisibility(metaIds[i], View.VISIBLE)
                            views.setTextViewText(metaIds[i], meta)
                            views.setTextColor(
                                metaIds[i],
                                Color.parseColor(if (isOverdue) "#FCA5A5" else "#93C5FD")
                            )
                            views.setInt(
                                metaIds[i],
                                "setBackgroundResource",
                                if (isOverdue) R.drawable.widget_badge_meta_overdue else R.drawable.widget_badge_meta
                            )
                        } else {
                            views.setViewVisibility(metaIds[i], View.GONE)
                        }

                        views.setImageViewBitmap(
                            checkIds[i],
                            drawCheckboxBitmap(completed, isOverdue)
                        )

                        if (taskId.isNotEmpty()) {
                            val toggleIntent = HomeWidgetBackgroundIntent.getBroadcast(
                                context,
                                Uri.parse("studyplan://toggle_task?taskId=$taskId")
                            )
                            views.setOnClickPendingIntent(checkIds[i], toggleIntent)
                        }
                    } else {
                        views.setViewVisibility(rowIds[i], View.GONE)
                    }
                }
            }

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    private fun drawCheckboxBitmap(completed: Boolean, isOverdue: Boolean): Bitmap {
        val size = 60
        val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)
        val rect = RectF(5f, 5f, size - 5f, size - 5f)
        val radius = 15f

        if (completed) {
            val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor("#10B981")
                style = Paint.Style.FILL
            }
            canvas.drawRoundRect(rect, radius, radius, fillPaint)

            val checkPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.WHITE
                style = Paint.Style.STROKE
                strokeWidth = 6f
                strokeCap = Paint.Cap.ROUND
                strokeJoin = Paint.Join.ROUND
            }
            val path = android.graphics.Path().apply {
                moveTo(size * 0.30f, size * 0.52f)
                lineTo(size * 0.45f, size * 0.66f)
                lineTo(size * 0.72f, size * 0.36f)
            }
            canvas.drawPath(path, checkPaint)
        } else {
            val bgPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor("#0F172A")
                style = Paint.Style.FILL
            }
            canvas.drawRoundRect(rect, radius, radius, bgPaint)

            val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor(if (isOverdue) "#EF4444" else "#3B82F6")
                style = Paint.Style.STROKE
                strokeWidth = 5.5f
            }
            canvas.drawRoundRect(rect, radius, radius, strokePaint)
        }
        return bmp
    }
}
