package com.roxyofficial.studyplan

import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.net.Uri
import android.os.Binder
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class TasksWidgetService : RemoteViewsService() {

    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        return TasksRemoteViewsFactory(applicationContext)
    }

    private data class WidgetTaskRow(
        val id: String,
        val title: String,
        val completed: Boolean,
        val isOverdue: Boolean,
        val meta: String,
    )

    private class TasksRemoteViewsFactory(
        private val context: Context
    ) : RemoteViewsFactory {

        private val items = mutableListOf<WidgetTaskRow>()
        private var appearance = WidgetAppearanceHelper.load(null)
        private var doneBmp: Bitmap? = null
        private var pendingBmp: Bitmap? = null
        private var overdueBmp: Bitmap? = null

        override fun onCreate() {
            reloadData()
        }

        override fun onDataSetChanged() {
            val token = Binder.clearCallingIdentity()
            try {
                reloadData()
            } finally {
                Binder.restoreCallingIdentity(token)
            }
        }

        private fun reloadData() {
            items.clear()
            try {
                val widgetData = HomeWidgetPlugin.getData(context)
                appearance = try {
                    WidgetAppearanceHelper.load(widgetData)
                } catch (_: Throwable) {
                    WidgetAppearanceHelper.load(null)
                }

                doneBmp = try { drawCheckboxBitmap(true, false) } catch (_: Throwable) { null }
                pendingBmp = try { drawCheckboxBitmap(false, false) } catch (_: Throwable) { null }
                overdueBmp = try { drawCheckboxBitmap(false, true) } catch (_: Throwable) { null }

                val raw = widgetData.getString("widget_tasks_json", null)
                if (raw.isNullOrEmpty()) return

                val json = JSONObject(raw)
                val arr = json.optJSONArray("tasks") ?: JSONArray()
                val todayStr = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

                for (i in 0 until arr.length()) {
                    try {
                        val obj = arr.optJSONObject(i) ?: continue
                        val id = safeOptString(obj, "id", "")
                        val title = safeOptString(obj, "title", "Untitled Task").ifEmpty { "Untitled Task" }
                        val completed = try { obj.optBoolean("completed", false) } catch (_: Throwable) { false }
                        val deadline = safeOptString(obj, "deadline", "")
                        val deadlineTime = safeOptString(obj, "deadlineTime", "")
                        val className = safeOptString(obj, "className", "")
                        val category = safeOptString(obj, "category", "")
                        var meta = safeOptString(obj, "meta", "")
                        if (meta.isEmpty()) {
                            meta = when {
                                deadlineTime.isNotEmpty() -> deadlineTime
                                className.isNotEmpty() -> className
                                category.isNotEmpty() -> category
                                deadline == todayStr -> "Today"
                                deadline.isNotEmpty() -> deadline
                                else -> ""
                            }
                        }
                        val explicitOverdue = try { obj.optBoolean("isOverdue", false) } catch (_: Throwable) { false }
                        val isOverdue = !completed && (
                            (deadline.isNotEmpty() && deadline < todayStr) || explicitOverdue
                        )
                        items.add(
                            WidgetTaskRow(
                                id = id,
                                title = title,
                                completed = completed,
                                isOverdue = isOverdue,
                                meta = meta,
                            )
                        )
                    } catch (_: Throwable) {
                        // Never skip remaining valid rows because of one malformed item
                        items.add(
                            WidgetTaskRow(
                                id = "",
                                title = "Study Task",
                                completed = false,
                                isOverdue = false,
                                meta = "",
                            )
                        )
                    }
                }
            } catch (_: Throwable) {
            }
        }

        private fun safeOptString(obj: JSONObject, key: String, fallback: String): String {
            return try {
                if (!obj.has(key) || obj.isNull(key)) {
                    fallback
                } else {
                    val v = obj.optString(key, fallback)
                    if (v == "null") fallback else v.trim()
                }
            } catch (_: Throwable) {
                fallback
            }
        }

        override fun onDestroy() {
            items.clear()
        }

        override fun getCount(): Int = items.size

        override fun getViewAt(position: Int): RemoteViews {
            val row = RemoteViews(context.packageName, R.layout.widget_task_item)
            if (position < 0 || position >= items.size) return row

            try {
                val item = items[position]
                row.setInt(
                    R.id.widget_task_item_root,
                    "setBackgroundResource",
                    if (item.isOverdue) appearance.overdueCardDrawableRes else appearance.cardDrawableRes
                )
                row.setTextViewText(R.id.widget_task_item_title, item.title)
                row.setTextColor(R.id.widget_task_item_title, appearance.textPrimary)

                if (item.meta.isNotEmpty()) {
                    row.setViewVisibility(R.id.widget_task_item_meta, View.VISIBLE)
                    row.setTextViewText(R.id.widget_task_item_meta, item.meta)
                    row.setTextColor(
                        R.id.widget_task_item_meta,
                        if (item.isOverdue) {
                            Color.parseColor(if (appearance.isLight) "#DC2626" else "#FCA5A5")
                        } else {
                            appearance.accentSoftColor
                        }
                    )
                    row.setInt(
                        R.id.widget_task_item_meta,
                        "setBackgroundResource",
                        if (item.isOverdue) R.drawable.widget_badge_meta_overdue else R.drawable.widget_badge_meta
                    )
                } else {
                    row.setViewVisibility(R.id.widget_task_item_meta, View.GONE)
                }

                val bmp = when {
                    item.completed -> doneBmp
                    item.isOverdue -> overdueBmp
                    else -> pendingBmp
                }
                if (bmp != null) {
                    row.setImageViewBitmap(R.id.widget_task_item_check, bmp)
                } else {
                    row.setImageViewResource(
                        R.id.widget_task_item_check,
                        when {
                            item.completed -> R.drawable.widget_check_done
                            item.isOverdue -> R.drawable.widget_check_overdue
                            else -> R.drawable.widget_check_empty
                        }
                    )
                }

                if (item.id.isNotEmpty()) {
                    val fillIntent = Intent().apply {
                        data = Uri.parse("studyplan://toggle_task?taskId=${Uri.encode(item.id)}")
                    }
                    row.setOnClickFillInIntent(R.id.widget_task_item_check, fillIntent)
                    row.setOnClickFillInIntent(R.id.widget_task_item_root, fillIntent)
                }
            } catch (_: Throwable) {
            }
            return row
        }

        override fun getLoadingView(): RemoteViews? = null

        override fun getViewTypeCount(): Int = 1

        override fun getItemId(position: Int): Long {
            return if (position in items.indices) {
                items[position].id.hashCode().toLong()
            } else {
                position.toLong()
            }
        }

        override fun hasStableIds(): Boolean = true

        private fun drawCheckboxBitmap(completed: Boolean, isOverdue: Boolean): Bitmap {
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
                    moveTo(9f, 16.5f)
                    lineTo(14f, 21.5f)
                    lineTo(23f, 11f)
                }
                canvas.drawPath(path, checkPaint)
            } else {
                val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = Color.TRANSPARENT
                    style = Paint.Style.FILL
                }
                canvas.drawRoundRect(rect, radius, radius, fillPaint)

                val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = if (isOverdue) {
                        Color.parseColor("#EF4444")
                    } else {
                        Color.parseColor("#64748B")
                    }
                    style = Paint.Style.STROKE
                    strokeWidth = 2.6f
                }
                canvas.drawRoundRect(rect, radius, radius, strokePaint)
            }

            return bmp
        }
    }
}
