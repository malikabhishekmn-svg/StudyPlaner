package com.roxyofficial.studyplan

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.graphics.Paint
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.abs

class TasksWidgetProvider : HomeWidgetProvider() {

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

    private data class SlotViewIds(
        val rowId: Int,
        val checkId: Int,
        val titleId: Int,
        val dateId: Int,
    )

    companion object {
        private val TASK_SLOTS = listOf(
            SlotViewIds(R.id.widget_task_row_1, R.id.task_check_1, R.id.task_title_1, R.id.task_date_1),
            SlotViewIds(R.id.widget_task_row_2, R.id.task_check_2, R.id.task_title_2, R.id.task_date_2),
            SlotViewIds(R.id.widget_task_row_3, R.id.task_check_3, R.id.task_title_3, R.id.task_date_3),
            SlotViewIds(R.id.widget_task_row_4, R.id.task_check_4, R.id.task_title_4, R.id.task_date_4),
            SlotViewIds(R.id.widget_task_row_5, R.id.task_check_5, R.id.task_title_5, R.id.task_date_5),
        )
    }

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
            val todayStr = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(now)
            val tasksArr = json.optJSONArray("tasks") ?: JSONArray()
            val sortOrder = freshData.getString("task_sort_order", null)?.trim()?.ifEmpty { null }
                ?: safeOptString(json, "taskSortOrder", "deadline")

            val parsedPending = parseAndSortPendingTasks(tasksArr, sortOrder, todayStr)
            val fallbackPendingCount = if (parsedPending.isNotEmpty()) parsedPending.size else countPendingInArray(tasksArr)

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
                    json.optInt("pendingCount", fallbackPendingCount)
                } else {
                    freshData.getInt("widget_pending_tasks_count", fallbackPendingCount)
                }
            } catch (_: Throwable) {
                fallbackPendingCount
            }

            val visibleTasks = parsedPending.take(TASK_SLOTS.size)

            appWidgetIds.forEach { widgetId ->
                try {
                    val views = RemoteViews(context.packageName, R.layout.widget_tasks)
                    if (launchIntent != null) {
                        views.setOnClickPendingIntent(R.id.widget_tasks_root, launchIntent)
                        views.setOnClickPendingIntent(R.id.widget_empty_state, launchIntent)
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

                    views.setInt(R.id.widget_empty_state, "setBackgroundResource", appearance.cardDrawableRes)
                    views.setTextColor(R.id.tasks_empty_title, appearance.textPrimary)
                    views.setTextColor(R.id.tasks_empty_subtitle, appearance.textMuted)

                    if (visibleTasks.isEmpty()) {
                        views.setViewVisibility(R.id.widget_empty_state, View.VISIBLE)
                        views.setViewVisibility(R.id.widget_tasks_container, View.GONE)
                        TASK_SLOTS.forEach { slot ->
                            views.setViewVisibility(slot.rowId, View.GONE)
                        }
                    } else {
                        views.setViewVisibility(R.id.widget_empty_state, View.GONE)
                        views.setViewVisibility(R.id.widget_tasks_container, View.VISIBLE)

                        TASK_SLOTS.forEachIndexed { index, slot ->
                            if (index < visibleTasks.size) {
                                val item = visibleTasks[index]
                                views.setViewVisibility(slot.rowId, View.VISIBLE)
                                views.setInt(
                                    slot.rowId,
                                    "setBackgroundResource",
                                    if (item.isOverdue) appearance.overdueCardDrawableRes else appearance.cardDrawableRes
                                )
                                views.setTextViewText(slot.titleId, item.title)
                                views.setTextColor(
                                    slot.titleId,
                                    if (item.completed) appearance.textMuted else appearance.textPrimary
                                )
                                views.setInt(
                                    slot.titleId,
                                    "setPaintFlags",
                                    if (item.completed) {
                                        Paint.ANTI_ALIAS_FLAG or Paint.STRIKE_THRU_TEXT_FLAG
                                    } else {
                                        Paint.ANTI_ALIAS_FLAG
                                    }
                                )
                                views.setImageViewResource(
                                    slot.checkId,
                                    when {
                                        item.completed -> R.drawable.widget_check_done
                                        item.isOverdue -> R.drawable.widget_check_overdue
                                        else -> R.drawable.widget_check_empty
                                    }
                                )

                                if (item.meta.isNotEmpty()) {
                                    views.setViewVisibility(slot.dateId, View.VISIBLE)
                                    views.setTextViewText(slot.dateId, item.meta)
                                    views.setTextColor(
                                        slot.dateId,
                                        if (item.isOverdue) {
                                            Color.parseColor(if (appearance.isLight) "#DC2626" else "#FCA5A5")
                                        } else {
                                            appearance.accentSoftColor
                                        }
                                    )
                                    views.setInt(
                                        slot.dateId,
                                        "setBackgroundResource",
                                        if (item.isOverdue) R.drawable.widget_badge_meta_overdue else R.drawable.widget_badge_meta
                                    )
                                } else {
                                    views.setViewVisibility(slot.dateId, View.GONE)
                                }

                                if (launchIntent != null) {
                                    views.setOnClickPendingIntent(slot.rowId, launchIntent)
                                }
                                if (item.id.isNotEmpty()) {
                                    val togglePi = WidgetAppearanceHelper.buildBackgroundToggleIntent(
                                        context,
                                        item.id,
                                        4200 + index
                                    )
                                    views.setOnClickPendingIntent(slot.checkId, togglePi)
                                } else if (launchIntent != null) {
                                    views.setOnClickPendingIntent(slot.checkId, launchIntent)
                                }
                            } else {
                                views.setViewVisibility(slot.rowId, View.GONE)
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

    private fun parseAndSortPendingTasks(
        arr: JSONArray,
        sortOrder: String,
        todayStr: String
    ): List<WidgetTaskRow> {
        val list = mutableListOf<WidgetTaskRow>()
        for (i in 0 until arr.length()) {
            try {
                val obj = arr.optJSONObject(i) ?: continue
                val completed = try { obj.optBoolean("completed", false) } catch (_: Throwable) { false }
                if (completed) continue

                val id = safeOptString(obj, "id", "")
                val title = safeOptString(obj, "title", "Untitled Task").ifEmpty { "Untitled Task" }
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
                val isOverdue = (deadline.isNotEmpty() && deadline < todayStr) || explicitOverdue

                list.add(
                    WidgetTaskRow(
                        id = id,
                        title = title,
                        completed = false,
                        isOverdue = isOverdue,
                        meta = meta,
                        deadline = deadline,
                        createdAt = createdAt,
                        points = points,
                        orderIndex = i,
                    )
                )
            } catch (_: Throwable) {
            }
        }

        if (list.size > 1) {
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
        return list
    }

    private fun countPendingInArray(arr: JSONArray): Int {
        var count = 0
        for (i in 0 until arr.length()) {
            val obj = arr.optJSONObject(i) ?: continue
            if (!obj.optBoolean("completed", false)) count++
        }
        return count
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
            diff < 0 -> when (abs(diff)) {
                1 -> 8
                2 -> 6
                else -> 5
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
                fallback.setOnClickPendingIntent(R.id.widget_empty_state, launchIntent)
            }
            fallback.setViewVisibility(R.id.widget_empty_state, View.VISIBLE)
            fallback.setViewVisibility(R.id.widget_tasks_container, View.GONE)
            TASK_SLOTS.forEach { slot ->
                fallback.setViewVisibility(slot.rowId, View.GONE)
            }
            appWidgetManager.updateAppWidget(widgetId, fallback)
        } catch (_: Throwable) {
        }
    }
}
