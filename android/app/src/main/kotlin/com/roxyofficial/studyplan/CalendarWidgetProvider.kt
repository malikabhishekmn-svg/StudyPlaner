package com.roxyofficial.studyplan

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

class CalendarWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val appearance = try {
            WidgetAppearanceHelper.load(widgetData)
        } catch (_: Exception) {
            WidgetAppearanceHelper.load(null)
        }

        val json = try {
            val raw = widgetData.getString("widget_calendar_json", null)
            if (!raw.isNullOrEmpty()) JSONObject(raw) else buildFallbackCalendar()
        } catch (_: Exception) {
            buildFallbackCalendar()
        }

        val monthTitle = json.optString("monthTitle", "Calendar")
        val todayDayLabel = json.optString("todayDayLabel", "Today")
        val weeksArr = json.optJSONArray("weeks") ?: JSONArray()

        val gridBitmap = try {
            drawCalendarBitmap(weeksArr, appearance)
        } catch (_: Exception) {
            null
        }
        val weekdayIds = intArrayOf(
            R.id.cal_w_0, R.id.cal_w_1, R.id.cal_w_2,
            R.id.cal_w_3, R.id.cal_w_4, R.id.cal_w_5, R.id.cal_w_6
        )

        val launchIntent = WidgetAppearanceHelper.buildLaunchPendingIntent(context)

        appWidgetIds.forEach { widgetId ->
            try {
                val views = RemoteViews(context.packageName, R.layout.widget_calendar)
                views.setOnClickPendingIntent(R.id.widget_calendar_root, launchIntent)

                views.setImageViewResource(R.id.widget_bg_image, appearance.bgDrawableRes)
                if (appearance.bgAlpha255 < 245) {
                    views.setInt(R.id.widget_bg_image, "setImageAlpha", appearance.bgAlpha255)
                } else {
                    views.setInt(R.id.widget_bg_image, "setImageAlpha", 255)
                }
                views.setInt(R.id.calendar_grid_card, "setBackgroundResource", appearance.cardDrawableRes)

                views.setTextViewText(R.id.calendar_month_title, monthTitle)
                views.setTextColor(R.id.calendar_month_title, appearance.textPrimary)
                views.setTextViewText(R.id.calendar_today_pill, todayDayLabel)
                for (wid in weekdayIds) {
                    views.setTextColor(wid, appearance.textMuted)
                }
                if (gridBitmap != null) {
                    views.setImageViewBitmap(R.id.calendar_grid_image, gridBitmap)
                }

                appWidgetManager.updateAppWidget(widgetId, views)
            } catch (_: Exception) {
                try {
                    val fallback = RemoteViews(context.packageName, R.layout.widget_calendar)
                    fallback.setOnClickPendingIntent(R.id.widget_calendar_root, launchIntent)
                    fallback.setTextViewText(R.id.calendar_month_title, "Calendar")
                    fallback.setTextViewText(R.id.calendar_today_pill, "Today")
                    appWidgetManager.updateAppWidget(widgetId, fallback)
                } catch (_: Exception) {}
            }
        }
    }

    private fun buildFallbackCalendar(): JSONObject {
        val cal = Calendar.getInstance()
        val year = cal.get(Calendar.YEAR)
        val month = cal.get(Calendar.MONTH)
        val todayDay = cal.get(Calendar.DAY_OF_MONTH)

        val monthFmt = SimpleDateFormat("MMMM yyyy", Locale.US)
        val dayFmt = SimpleDateFormat("EEE d", Locale.US)

        val firstCal = Calendar.getInstance().apply { set(year, month, 1) }
        val firstDayOfWeek = firstCal.get(Calendar.DAY_OF_WEEK) - 1
        val daysInMonth = firstCal.getActualMaximum(Calendar.DAY_OF_MONTH)
        val prevCal = Calendar.getInstance().apply { set(year, month - 1, 1) }
        val daysInPrev = prevCal.getActualMaximum(Calendar.DAY_OF_MONTH)

        val cells = mutableListOf<JSONObject>()
        for (i in firstDayOfWeek - 1 downTo 0) {
            cells.add(JSONObject().apply {
                put("day", daysInPrev - i)
                put("otherMonth", true)
            })
        }
        for (d in 1..daysInMonth) {
            cells.add(JSONObject().apply {
                put("day", d)
                put("otherMonth", false)
                put("isToday", d == todayDay)
            })
        }
        val rem = (7 - (cells.size % 7)) % 7
        for (i in 1..rem) {
            cells.add(JSONObject().apply {
                put("day", i)
                put("otherMonth", true)
            })
        }

        val weeks = JSONArray()
        for (i in cells.indices step 7) {
            val row = JSONArray()
            for (j in 0 until 7) {
                if (i + j < cells.size) row.put(cells[i + j])
            }
            weeks.put(row)
        }

        return JSONObject().apply {
            put("monthTitle", monthFmt.format(cal.time))
            put("todayDayLabel", dayFmt.format(cal.time))
            put("weeks", weeks)
        }
    }

    private fun drawCalendarBitmap(
        weeksArr: JSONArray,
        appearance: WidgetAppearanceConfig
    ): Bitmap {
        val width = 420
        val numWeeks = maxOf(1, weeksArr.length())
        val height = 280
        val bmp = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)

        val colW = width / 7f
        val rowH = height / numWeeks.toFloat()

        val boldTypeface = Typeface.create("sans-serif", Typeface.BOLD)
        val regularTypeface = Typeface.create("sans-serif", Typeface.NORMAL)

        val textPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            textAlign = Paint.Align.CENTER
            textSize = 16f
        }
        val bgPaint = Paint(Paint.ANTI_ALIAS_FLAG)
        val dotPaint = Paint(Paint.ANTI_ALIAS_FLAG)

        val otherMonthColor = Color.parseColor(if (appearance.isLight) "#A1A1AA" else "#52525B")
        val dayColor = Color.parseColor(if (appearance.isLight) "#18181B" else "#F4F4F5")

        for (w in 0 until weeksArr.length()) {
            val week = weeksArr.optJSONArray(w) ?: continue
            for (c in 0 until minOf(7, week.length())) {
                val cell = week.optJSONObject(c) ?: continue
                val day = cell.optInt("day", 0)
                val otherMonth = cell.optBoolean("otherMonth", false)
                val isToday = cell.optBoolean("isToday", false)
                val dotColorStr = if (cell.isNull("dotColor")) "" else cell.optString("dotColor", "")

                val cx = c * colW + colW / 2f
                val cy = w * rowH + rowH / 2f

                if (otherMonth) {
                    textPaint.color = otherMonthColor
                    textPaint.typeface = regularTypeface
                    textPaint.textSize = 14f
                    canvas.drawText(if (day > 0) day.toString() else "", cx, cy + 5f, textPaint)
                } else {
                    if (isToday) {
                        bgPaint.color = appearance.accentColor
                        val rect = RectF(
                            c * colW + 3f,
                            w * rowH + 3f,
                            (c + 1) * colW - 3f,
                            (w + 1) * rowH - 3f
                        )
                        canvas.drawRoundRect(rect, 11f, 11f, bgPaint)
                    }

                    textPaint.color = if (isToday) Color.WHITE else dayColor
                    textPaint.typeface = if (isToday) boldTypeface else regularTypeface
                    textPaint.textSize = 16f
                    val textY = if (dotColorStr.isNotEmpty()) cy + 2f else cy + 5f
                    canvas.drawText(day.toString(), cx, textY, textPaint)

                    if (dotColorStr.isNotEmpty()) {
                        dotPaint.color = if (isToday) {
                            Color.WHITE
                        } else {
                            try {
                                Color.parseColor(dotColorStr)
                            } catch (_: Exception) {
                                Color.parseColor("#F59E0B")
                            }
                        }
                        canvas.drawCircle(cx, cy + 13.5f, 3.5f, dotPaint)
                    }
                }
            }
        }
        return bmp
    }
}
