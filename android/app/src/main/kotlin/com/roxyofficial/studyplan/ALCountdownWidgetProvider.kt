package com.roxyofficial.studyplan

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import kotlin.math.floor
import kotlin.math.max

class ALCountdownWidgetProvider : HomeWidgetProvider() {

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
                val ids = mgr.getAppWidgetIds(ComponentName(context, ALCountdownWidgetProvider::class.java))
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
                val raw = widgetData.getString("widget_countdown_json", null)
                if (!raw.isNullOrEmpty()) JSONObject(raw) else JSONObject()
            } catch (_: Throwable) {
                JSONObject()
            }

            val examYear = try {
                val jsonYear = json.optInt("examYear", 0)
                if (jsonYear > 0) jsonYear else widgetData.getInt("exam_year", 0)
            } catch (_: Throwable) {
                0
            }
            val examMonth = try {
                val jsonMonth = json.optInt("examMonth", 0)
                if (jsonMonth > 0) jsonMonth else widgetData.getInt("exam_month", 0)
            } catch (_: Throwable) {
                0
            }
            val examDay = try {
                val jsonDay = json.optInt("examDay", 0)
                if (jsonDay > 0) jsonDay else widgetData.getInt("exam_day", 0)
            } catch (_: Throwable) {
                0
            }
            val examDateIso = try {
                val fromJson = json.optString("examDateIso", "")
                if (fromJson.isNotEmpty()) {
                    fromJson
                } else {
                    widgetData.getString("exam_date_iso", null)
                        ?: (widgetData.getString("widget_exam_date_iso", "") ?: "")
                }
            } catch (_: Throwable) {
                ""
            }
            val examDisplayMode = json.optString("examDisplayMode", "days")
            val computed = computeCountdownTexts(
                examYear = examYear,
                examMonth = examMonth,
                examDay = examDay,
                examDateIso = examDateIso,
                displayMode = examDisplayMode,
                fallbackPrimary = json.optString("primaryText", "Set Exam Date"),
                fallbackSecondary = json.optString("secondaryText", "Tap to configure G.C.E. A/L date")
            )

            val treeStage = try {
                json.optInt(
                    "treeStage",
                    widgetData.getInt("widget_tree_stage", 3)
                ).coerceIn(1, 5)
            } catch (_: Throwable) {
                3
            }
            val treeIsWilted = try {
                json.optBoolean(
                    "treeIsWilted",
                    widgetData.getBoolean("widget_tree_wilted", false)
                )
            } catch (_: Throwable) {
                false
            }
            val treeHealth = try {
                json.optInt(
                    "treeHealth",
                    widgetData.getInt("widget_tree_health", 50)
                )
            } catch (_: Throwable) {
                50
            }
            val treeShortLabel = json.optString("treeShortLabel", "Growing")

            val treeDrawableRes = when {
                treeStage == 1 -> R.drawable.tree_stage_1
                treeStage == 2 -> R.drawable.tree_stage_2
                treeStage == 4 && treeIsWilted -> R.drawable.tree_stage_4_wilted
                treeStage == 4 -> R.drawable.tree_stage_4
                treeStage == 5 -> R.drawable.tree_stage_5
                else -> R.drawable.tree_stage_3
            }

            val dotDrawableRes = when {
                treeIsWilted || treeStage <= 2 -> R.drawable.widget_dot_amber
                treeStage >= 4 -> R.drawable.widget_dot_green
                else -> R.drawable.widget_dot_white
            }

            appWidgetIds.forEach { widgetId ->
                try {
                    val views = RemoteViews(context.packageName, R.layout.widget_al_countdown)
                    if (launchIntent != null) {
                        views.setOnClickPendingIntent(R.id.widget_countdown_root, launchIntent)
                    }

                    views.setImageViewResource(R.id.widget_bg_image, appearance.bgDrawableRes)
                    if (appearance.bgAlpha255 < 250) {
                        try {
                            views.setInt(R.id.widget_bg_image, "setImageAlpha", appearance.bgAlpha255)
                        } catch (_: Throwable) {
                        }
                    }
                    views.setInt(R.id.countdown_tree_card, "setBackgroundResource", appearance.cardDrawableRes)
                    views.setInt(R.id.countdown_tree_pill, "setBackgroundResource", appearance.pillDrawableRes)

                    views.setTextColor(R.id.countdown_badge_label, appearance.accentSoftColor)
                    views.setTextViewText(R.id.countdown_primary, computed.first)
                    views.setTextColor(R.id.countdown_primary, appearance.textPrimary)
                    views.setTextViewText(R.id.countdown_secondary, computed.second)
                    views.setTextColor(R.id.countdown_secondary, appearance.textMuted)
                    views.setTextViewText(
                        R.id.countdown_tree_label,
                        "Study Tree • $treeHealth% ($treeShortLabel)"
                    )
                    views.setTextColor(R.id.countdown_tree_label, appearance.textSecondary)

                    try {
                        views.setImageViewResource(R.id.countdown_tree_dot, dotDrawableRes)
                    } catch (_: Throwable) {
                    }
                    try {
                        views.setImageViewResource(R.id.countdown_tree_image, treeDrawableRes)
                    } catch (_: Throwable) {
                        try {
                            views.setImageViewResource(R.id.countdown_tree_image, R.drawable.tree_stage_3)
                        } catch (_: Throwable) {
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
            val fallback = RemoteViews(context.packageName, R.layout.widget_al_countdown)
            if (launchIntent != null) {
                fallback.setOnClickPendingIntent(R.id.widget_countdown_root, launchIntent)
            }
            fallback.setTextViewText(R.id.countdown_primary, "Set Exam Date")
            fallback.setTextViewText(R.id.countdown_secondary, "Tap to configure G.C.E. A/L date")
            fallback.setTextViewText(R.id.countdown_tree_label, "Study Tree • 50% (Growing)")
            fallback.setImageViewResource(R.id.countdown_tree_dot, R.drawable.widget_dot_amber)
            fallback.setImageViewResource(R.id.countdown_tree_image, R.drawable.tree_stage_3)
            appWidgetManager.updateAppWidget(widgetId, fallback)
        } catch (_: Throwable) {
        }
    }

    private fun computeCountdownTexts(
        examYear: Int,
        examMonth: Int,
        examDay: Int,
        examDateIso: String,
        displayMode: String,
        fallbackPrimary: String,
        fallbackSecondary: String
    ): Pair<String, String> {
        var year = examYear
        var month = examMonth
        var day = examDay

        if ((year <= 0 || month <= 0 || day <= 0) && examDateIso.isNotEmpty()) {
            val parsed = parseIsoDate(examDateIso)
            if (parsed != null) {
                val c = Calendar.getInstance().apply { time = parsed }
                year = c.get(Calendar.YEAR)
                month = c.get(Calendar.MONTH) + 1
                day = c.get(Calendar.DAY_OF_MONTH)
            }
        }

        if (year <= 0 || month !in 1..12 || day !in 1..31) {
            return fallbackPrimary to fallbackSecondary
        }

        val todayNoon = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 12)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val targetNoon = Calendar.getInstance().apply {
            set(Calendar.YEAR, year)
            set(Calendar.MONTH, month - 1)
            set(Calendar.DAY_OF_MONTH, day)
            set(Calendar.HOUR_OF_DAY, 12)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val dateLabel = SimpleDateFormat("MMM d, yyyy", Locale.US).format(targetNoon.time)
        val rawDiffDays = ((targetNoon.timeInMillis - todayNoon.timeInMillis) / 86400000L)
        val remainingDays = rawDiffDays.coerceIn(0L, 99999L)

        if (remainingDays <= 0L) {
            val label = if (rawDiffDays == 0L) "Exam Day!" else "Exam Completed"
            return label to "G.C.E. A/L • $dateLabel"
        }

        val targetMidnight = Calendar.getInstance().apply {
            set(Calendar.YEAR, year)
            set(Calendar.MONTH, month - 1)
            set(Calendar.DAY_OF_MONTH, day)
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val diffFromNowMs = max(0L, targetMidnight.timeInMillis - System.currentTimeMillis())
        val totalMinutes = floor(diffFromNowMs / 60000.0).toLong()
        val totalHours = floor(totalMinutes / 60.0).toLong()
        val exactDays = floor(totalHours / 24.0).toLong()
        val remHours = (totalHours % 24).toInt()
        val remMinutes = (totalMinutes % 60).toInt()

        val primary = when (displayMode) {
            "exact" -> {
                val dd = exactDays.toString().padLeftZero(2)
                val hh = remHours.toString().padLeftZero(2)
                val mm = remMinutes.toString().padLeftZero(2)
                "${dd}d : ${hh}h : ${mm}m"
            }
            "weeks" -> {
                val weeks = remainingDays / 7
                val days = remainingDays % 7
                "$weeks Week${if (weeks != 1L) "s" else ""}, $days Day${if (days != 1L) "s" else ""}"
            }
            "months" -> {
                val months = remainingDays / 30
                val days = remainingDays % 30
                "$months Month${if (months != 1L) "s" else ""}, $days Day${if (days != 1L) "s" else ""}"
            }
            else -> "$remainingDays Day${if (remainingDays != 1L) "s" else ""}"
        }
        return primary to "G.C.E. A/L • $dateLabel"
    }

    private fun parseIsoDate(iso: String): Date? {
        val patterns = arrayOf(
            "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'",
            "yyyy-MM-dd'T'HH:mm:ss'Z'",
            "yyyy-MM-dd'T'HH:mm:ss",
            "yyyy-MM-dd"
        )
        for (p in patterns) {
            try {
                val fmt = SimpleDateFormat(p, Locale.US)
                if (p.endsWith("'Z'")) {
                    fmt.timeZone = TimeZone.getTimeZone("UTC")
                }
                val parsed = fmt.parse(iso)
                if (parsed != null) return parsed
            } catch (_: Throwable) {
            }
        }
        return null
    }

    private fun String.padLeftZero(len: Int): String = padStart(len, '0')
}
