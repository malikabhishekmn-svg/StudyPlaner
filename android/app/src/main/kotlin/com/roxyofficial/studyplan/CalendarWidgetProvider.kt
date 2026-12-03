package com.roxyofficial.studyplan

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

class CalendarWidgetProvider : HomeWidgetProvider() {

    private data class DayCell(
        val day: Int,
        val otherMonth: Boolean,
        val isToday: Boolean,
        val isExamDay: Boolean,
        val dotKey: String // "", "red", "green", "amber"
    )

    companion object {
        private val CAL_DAY_IDS = intArrayOf(
            R.id.cal_day_0, R.id.cal_day_1, R.id.cal_day_2, R.id.cal_day_3, R.id.cal_day_4, R.id.cal_day_5, R.id.cal_day_6,
            R.id.cal_day_7, R.id.cal_day_8, R.id.cal_day_9, R.id.cal_day_10, R.id.cal_day_11, R.id.cal_day_12, R.id.cal_day_13,
            R.id.cal_day_14, R.id.cal_day_15, R.id.cal_day_16, R.id.cal_day_17, R.id.cal_day_18, R.id.cal_day_19, R.id.cal_day_20,
            R.id.cal_day_21, R.id.cal_day_22, R.id.cal_day_23, R.id.cal_day_24, R.id.cal_day_25, R.id.cal_day_26, R.id.cal_day_27,
            R.id.cal_day_28, R.id.cal_day_29, R.id.cal_day_30, R.id.cal_day_31, R.id.cal_day_32, R.id.cal_day_33, R.id.cal_day_34,
            R.id.cal_day_35, R.id.cal_day_36, R.id.cal_day_37, R.id.cal_day_38, R.id.cal_day_39, R.id.cal_day_40, R.id.cal_day_41
        )
        private val CAL_DOT_IDS = intArrayOf(
            R.id.cal_dot_0, R.id.cal_dot_1, R.id.cal_dot_2, R.id.cal_dot_3, R.id.cal_dot_4, R.id.cal_dot_5, R.id.cal_dot_6,
            R.id.cal_dot_7, R.id.cal_dot_8, R.id.cal_dot_9, R.id.cal_dot_10, R.id.cal_dot_11, R.id.cal_dot_12, R.id.cal_dot_13,
            R.id.cal_dot_14, R.id.cal_dot_15, R.id.cal_dot_16, R.id.cal_dot_17, R.id.cal_dot_18, R.id.cal_dot_19, R.id.cal_dot_20,
            R.id.cal_dot_21, R.id.cal_dot_22, R.id.cal_dot_23, R.id.cal_dot_24, R.id.cal_dot_25, R.id.cal_dot_26, R.id.cal_dot_27,
            R.id.cal_dot_28, R.id.cal_dot_29, R.id.cal_dot_30, R.id.cal_dot_31, R.id.cal_dot_32, R.id.cal_dot_33, R.id.cal_dot_34,
            R.id.cal_dot_35, R.id.cal_dot_36, R.id.cal_dot_37, R.id.cal_dot_38, R.id.cal_dot_39, R.id.cal_dot_40, R.id.cal_dot_41
        )
    }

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
                val ids = mgr.getAppWidgetIds(ComponentName(context, CalendarWidgetProvider::class.java))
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

        val cal = Calendar.getInstance()
        val monthTitle = SimpleDateFormat("MMMM yyyy", Locale.US).format(cal.time)
        val todayPillText = SimpleDateFormat("EEE, MMM d", Locale.US).format(cal.time)

        try {
            WidgetRefreshScheduler.schedule(context)

            val appearance = try {
                WidgetAppearanceHelper.load(widgetData)
            } catch (_: Throwable) {
                WidgetAppearanceHelper.load(null)
            }

            val json = try {
                val raw = widgetData.getString("widget_calendar_json", null)
                if (!raw.isNullOrEmpty()) JSONObject(raw) else JSONObject()
            } catch (_: Throwable) {
                JSONObject()
            }

            val taskDatesObj = json.optJSONObject("taskDates") ?: try {
                val rawDates = widgetData.getString("widget_task_dates_json", null)
                if (!rawDates.isNullOrEmpty()) JSONObject(rawDates) else JSONObject()
            } catch (_: Throwable) {
                JSONObject()
            }
            val examDateStr = try {
                json.optString("examDateStr", "").let { raw ->
                    if (raw.isNotEmpty()) raw
                    else (widgetData.getString("widget_exam_date_iso", "") ?: "").take(10)
                }
            } catch (_: Throwable) {
                ""
            }

            val year = cal.get(Calendar.YEAR)
            val month = cal.get(Calendar.MONTH)
            val todayDay = cal.get(Calendar.DAY_OF_MONTH)
            val todayStr = String.format(Locale.US, "%04d-%02d-%02d", year, month + 1, todayDay)
            val todayDot = taskDatesObj.optString(todayStr, "")

            val cells = buildMondayFirstCells(year, month, todayDay, todayStr, taskDatesObj, examDateStr)
            val numRows = (cells.size / 7).coerceIn(5, 6)

            val rowIds = intArrayOf(
                R.id.cal_row_0, R.id.cal_row_1, R.id.cal_row_2,
                R.id.cal_row_3, R.id.cal_row_4, R.id.cal_row_5
            )
            val weekdayIds = intArrayOf(
                R.id.cal_w_0, R.id.cal_w_1, R.id.cal_w_2,
                R.id.cal_w_3, R.id.cal_w_4, R.id.cal_w_5, R.id.cal_w_6
            )

            val todayBgRes = when (appearance.accent) {
                "emerald" -> R.drawable.widget_cal_today_emerald
                "purple" -> R.drawable.widget_cal_today_purple
                "gold" -> R.drawable.widget_cal_today_gold
                else -> R.drawable.widget_cal_today_blue
            }
            val otherMonthColor = Color.parseColor(if (appearance.isLight) "#A1A1AA" else "#52525B")

            appWidgetIds.forEach { widgetId ->
                try {
                    val views = RemoteViews(context.packageName, R.layout.widget_calendar)
                    if (launchIntent != null) {
                        views.setOnClickPendingIntent(R.id.widget_calendar_root, launchIntent)
                    }

                    views.setImageViewResource(R.id.widget_bg_image, appearance.bgDrawableRes)
                    if (appearance.bgAlpha255 < 250) {
                        try {
                            views.setInt(R.id.widget_bg_image, "setImageAlpha", appearance.bgAlpha255)
                        } catch (_: Throwable) {
                        }
                    }
                    views.setInt(R.id.calendar_grid_card, "setBackgroundResource", appearance.cardDrawableRes)

                    views.setTextViewText(R.id.calendar_month_title, monthTitle)
                    views.setTextColor(R.id.calendar_month_title, appearance.textPrimary)
                    views.setTextViewText(
                        R.id.calendar_today_pill,
                        if (todayDot.isNotEmpty()) "$todayPillText • Tasks" else todayPillText
                    )

                    for (wid in weekdayIds) {
                        views.setTextColor(wid, appearance.textMuted)
                    }

                    for (r in 0 until 6) {
                        views.setViewVisibility(rowIds[r], if (r < numRows) View.VISIBLE else View.GONE)
                    }

                    for (i in 0 until minOf(42, cells.size)) {
                        val cell = cells[i]
                        val dayResId = CAL_DAY_IDS[i]
                        val dotResId = CAL_DOT_IDS[i]

                        views.setTextViewText(dayResId, cell.day.toString())
                        when {
                            cell.otherMonth -> {
                                views.setInt(dayResId, "setBackgroundResource", android.R.color.transparent)
                                views.setTextColor(dayResId, otherMonthColor)
                            }
                            cell.isToday -> {
                                views.setInt(dayResId, "setBackgroundResource", todayBgRes)
                                views.setTextColor(dayResId, Color.WHITE)
                            }
                            cell.isExamDay -> {
                                views.setInt(dayResId, "setBackgroundResource", R.drawable.widget_cal_exam_ring)
                                views.setTextColor(dayResId, appearance.textPrimary)
                            }
                            else -> {
                                views.setInt(dayResId, "setBackgroundResource", android.R.color.transparent)
                                views.setTextColor(dayResId, appearance.textPrimary)
                            }
                        }

                        if (!cell.otherMonth && (cell.dotKey.isNotEmpty() || cell.isExamDay)) {
                            val dotDrawable = when {
                                cell.isToday -> R.drawable.widget_dot_white
                                cell.dotKey == "red" -> R.drawable.widget_dot_red
                                cell.dotKey == "green" -> R.drawable.widget_dot_green
                                else -> R.drawable.widget_dot_amber
                            }
                            views.setImageViewResource(dotResId, dotDrawable)
                            views.setViewVisibility(dotResId, View.VISIBLE)
                        } else {
                            views.setViewVisibility(dotResId, View.INVISIBLE)
                        }
                    }

                    appWidgetManager.updateAppWidget(widgetId, views)
                } catch (_: Throwable) {
                    pushSafeFallback(context, appWidgetManager, widgetId, monthTitle, todayPillText, launchIntent)
                }
            }
        } catch (_: Throwable) {
            appWidgetIds.forEach { widgetId ->
                pushSafeFallback(context, appWidgetManager, widgetId, monthTitle, todayPillText, launchIntent)
            }
        }
    }

    private fun pushSafeFallback(
        context: Context,
        appWidgetManager: AppWidgetManager,
        widgetId: Int,
        monthTitle: String,
        todayPillText: String,
        launchIntent: android.app.PendingIntent?
    ) {
        try {
            val fallback = RemoteViews(context.packageName, R.layout.widget_calendar)
            if (launchIntent != null) {
                fallback.setOnClickPendingIntent(R.id.widget_calendar_root, launchIntent)
            }
            fallback.setTextViewText(R.id.calendar_month_title, monthTitle)
            fallback.setTextViewText(R.id.calendar_today_pill, todayPillText)
            appWidgetManager.updateAppWidget(widgetId, fallback)
        } catch (_: Throwable) {
        }
    }

    private fun buildMondayFirstCells(
        year: Int,
        month: Int,
        todayDay: Int,
        todayStr: String,
        taskDatesObj: JSONObject,
        examDateStr: String
    ): List<DayCell> {
        val firstCal = Calendar.getInstance().apply { set(year, month, 1) }
        val firstDow = (firstCal.get(Calendar.DAY_OF_WEEK) + 5) % 7
        val daysInMonth = firstCal.getActualMaximum(Calendar.DAY_OF_MONTH)

        val prevCal = Calendar.getInstance().apply { set(year, month - 1, 1) }
        val daysInPrev = prevCal.getActualMaximum(Calendar.DAY_OF_MONTH)

        val cells = mutableListOf<DayCell>()
        for (i in firstDow - 1 downTo 0) {
            cells.add(DayCell(daysInPrev - i, otherMonth = true, isToday = false, isExamDay = false, dotKey = ""))
        }

        for (d in 1..daysInMonth) {
            val dateStr = String.format(Locale.US, "%04d-%02d-%02d", year, month + 1, d)
            val rawDot = taskDatesObj.optString(dateStr, "")
            val resolvedDot = when {
                rawDot == "red" -> "red"
                rawDot == "green" -> "green"
                rawDot == "amber" -> if (dateStr < todayStr) "red" else "amber"
                else -> ""
            }
            cells.add(
                DayCell(
                    day = d,
                    otherMonth = false,
                    isToday = d == todayDay,
                    isExamDay = examDateStr == dateStr,
                    dotKey = resolvedDot
                )
            )
        }

        val rem = (7 - (cells.size % 7)) % 7
        for (i in 1..rem) {
            cells.add(DayCell(i, otherMonth = true, isToday = false, isExamDay = false, dotKey = ""))
        }
        return cells
    }
}
