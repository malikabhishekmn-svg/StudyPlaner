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
import kotlin.math.abs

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
        val deadline: String,
        val createdAt: String,
        val points: Int,
        val orderIndex: Int,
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
                // Re-read directly from HomeWidgetPreferences to avoid stale in-memory state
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
                val now = Date()
                val todayStr = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(now)
                val sortOrder = widgetData.getString("task_sort_order", null)?.trim()?.ifEmpty { null }
                    ?: safeOptString(json, "taskSortOrder", "deadline")

                for (i in 0 until arr.length()) {
                    try {
                        val obj = arr.optJSONObject(i) ?: continue
                        val id = safeOptString(obj, "id", "")
                        val title = safeOptString(obj, "title", "Untitled Task").ifEmpty { "Untitled Task" }
                        val completed = try { obj.optBoolean("completed", false) } catch (_: Throwable) { false }
                        val deadline = safeOptString(obj, "deadline", "")
                        val deadlineTime = safeOptString(obj, "deadlineTime", "")
                        val reminderAt = safeOptString(obj, "reminderAt", "")
                        val className = safeOptString(obj, "className", "")
                        val category = safeOptString(obj, "category", "")
                        val createdAt = safeOptString(obj, "createdAt", "")
                        val points = try {
                            if (obj.has("points")) obj.optInt("points", estimatePoints(deadline, todayStr))
                            else estimatePoints(deadline, todayStr)
                        } catch (_: Throwable) {
                            estimatePoints(deadline, todayStr)
                        }

                        var meta = safeOptString(obj, "meta", "")
                        if (meta.isEmpty()) {
                            meta = when {
                                reminderAt.isNotEmpty() -> formatIsoDateTime(reminderAt, todayStr)
                                deadlineTime.isNotEmpty() -> formatTime12h(deadlineTime)
                                className.isNotEmpty() -> className
                                category.isNotEmpty() -> category
                                deadline == todayStr -> "Today"
                                deadline.isNotEmpty() -> formatDeadlineLabel(deadline, todayStr)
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
                                deadline = deadline,
                                createdAt = createdAt,
                                points = points,
                                orderIndex = i,
                            )
                        )
                    } catch (_: Throwable) {
                        items.add(
                            WidgetTaskRow(
                                id = "",
                                title = "Study Task",
                                completed = false,
                                isOverdue = false,
                                meta = "",
                                deadline = "",
                                createdAt = "",
                                points = 0,
                                orderIndex = i,
                            )
                        )
                    }
                }

                applySortOrder(items, sortOrder, todayStr)
            } catch (_: Throwable) {
            }
        }

        private fun applySortOrder(
            list: MutableList<WidgetTaskRow>,
            sortOrder: String,
            todayStr: String
        ) {
            if (list.size <= 1) return
            list.sortWith { a, b ->
                val cmp = when (sortOrder) {
                    "deadline" -> {
                        val aPri = deadlinePriority(a.deadline, todayStr)
                        val bPri = deadlinePriority(b.deadline, todayStr)
                        if (aPri != bPri) aPri.compareTo(bPri)
                        else a.createdAt.compareTo(b.createdAt)
                    }
                    "created" -> b.createdAt.compareTo(a.createdAt)
                    "oldest" -> a.createdAt.compareTo(b.createdAt)
                    "points" -> b.points.compareTo(a.points)
                    "alpha" -> a.title.lowercase(Locale.US).compareTo(b.title.lowercase(Locale.US))
                    "alpha-desc" -> b.title.lowercase(Locale.US).compareTo(a.title.lowercase(Locale.US))
                    else -> a.orderIndex.compareTo(b.orderIndex)
                }
                if (cmp != 0) cmp else a.orderIndex.compareTo(b.orderIndex)
            }
        }

        private fun deadlinePriority(deadline: String, todayStr: String): Int {
            if (deadline.isEmpty()) return 9999999
            return try {
                val fmt = SimpleDateFormat("yyyy-MM-dd", Locale.US)
                val target = fmt.parse(deadline) ?: return 9999999
                val today = fmt.parse(todayStr) ?: return 9999999
                ((target.time - today.time) / 86_400_000L).toInt()
            } catch (_: Throwable) {
                9999999
            }
        }

        private fun estimatePoints(deadline: String, todayStr: String): Int {
            if (deadline.isEmpty()) return 10
            val diff = deadlinePriority(deadline, todayStr)
            if (diff == 9999999) return 10
            return when {
                diff < 0 -> {
                    val late = abs(diff)
                    when (late) {
                        1 -> 8
                        2 -> 6
                        else -> 5
                    }
                }
                diff == 0 -> 10
                diff == 1 -> 12
                diff == 2 -> 14
                diff == 3 -> 16
                else -> 20
            }
        }

        private fun formatDeadlineLabel(deadline: String, todayStr: String): String {
            val diff = deadlinePriority(deadline, todayStr)
            return when (diff) {
                0 -> "Today"
                1 -> "Tomorrow"
                -1 -> "Yesterday"
                9999999 -> deadline
                else -> try {
                    val parsed = SimpleDateFormat("yyyy-MM-dd", Locale.US).parse(deadline)
                    if (parsed != null) SimpleDateFormat("MMM d", Locale.US).format(parsed) else deadline
                } catch (_: Throwable) {
                    deadline
                }
            }
        }

        private fun formatTime12h(timeStr: String): String {
            val parts = timeStr.split(":")
            if (parts.size < 2) return timeStr
            val h = parts[0].toIntOrNull() ?: return timeStr
            val m = parts[1].toIntOrNull() ?: return timeStr
            val suffix = if (h >= 12) "PM" else "AM"
            val hour12 = if (h % 12 == 0) 12 else h % 12
            return String.format(Locale.US, "%d:%02d %s", hour12, m, suffix)
        }

        private fun formatIsoDateTime(iso: String, todayStr: String): String {
            return try {
                val cleaned = iso.replace("Z", "")
                val formats = arrayOf(
                    SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS", Locale.US),
                    SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", Locale.US),
                    SimpleDateFormat("yyyy-MM-dd'T'HH:mm", Locale.US)
                )
                var dt: Date? = null
                for (f in formats) {
                    try {
                        dt = f.parse(cleaned)
                        if (dt != null) break
                    } catch (_: Throwable) {
                    }
                }
                if (dt == null) return iso
                val datePart = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(dt)
                val timePart = SimpleDateFormat("h:mm a", Locale.US).format(dt)
                "${formatDeadlineLabel(datePart, todayStr)} • $timePart"
            } catch (_: Throwable) {
                iso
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
                row.setTextColor(
                    R.id.widget_task_item_title,
                    if (item.completed) appearance.textMuted else appearance.textPrimary
                )
                row.setInt(
                    R.id.widget_task_item_title,
                    "setPaintFlags",
                    if (item.completed) {
                        Paint.ANTI_ALIAS_FLAG or Paint.STRIKE_THRU_TEXT_FLAG
                    } else {
                        Paint.ANTI_ALIAS_FLAG
                    }
                )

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

        override fun getItemId(position: Int): Long = position.toLong()

        override fun hasStableIds(): Boolean = false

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
