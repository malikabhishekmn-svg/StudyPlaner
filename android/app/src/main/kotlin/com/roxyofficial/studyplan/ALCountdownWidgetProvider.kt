package com.roxyofficial.studyplan

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject

class ALCountdownWidgetProvider : HomeWidgetProvider() {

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
            val raw = widgetData.getString("widget_countdown_json", null)
            if (!raw.isNullOrEmpty()) JSONObject(raw) else JSONObject()
        } catch (_: Exception) {
            JSONObject()
        }

        val primaryText = json.optString("primaryText", "Set Exam Date")
        val secondaryText = json.optString("secondaryText", "Tap to configure G.C.E. A/L date")
        val treeStage = json.optInt("treeStage", 3).coerceIn(1, 5)
        val treeHealth = json.optInt("treeHealth", 50)
        val treeShortLabel = json.optString("treeShortLabel", "Sapling")
        val treeColorHex = json.optString("treeColor", "#3B82F6")

        val treeColor = try {
            Color.parseColor(treeColorHex)
        } catch (_: Exception) {
            appearance.accentColor
        }

        val treeDrawableRes = when (treeStage) {
            1 -> R.drawable.tree_stage_1
            2 -> R.drawable.tree_stage_2
            4 -> R.drawable.tree_stage_4
            5 -> R.drawable.tree_stage_5
            else -> R.drawable.tree_stage_3
        }

        val dotBmp = try {
            drawDotBitmap(treeColor)
        } catch (_: Exception) {
            null
        }

        val launchIntent = WidgetAppearanceHelper.buildLaunchPendingIntent(context)

        appWidgetIds.forEach { widgetId ->
            try {
                val views = RemoteViews(context.packageName, R.layout.widget_al_countdown)
                views.setOnClickPendingIntent(R.id.widget_countdown_root, launchIntent)

                views.setImageViewResource(R.id.widget_bg_image, appearance.bgDrawableRes)
                if (appearance.bgAlpha255 < 245) {
                    views.setInt(R.id.widget_bg_image, "setImageAlpha", appearance.bgAlpha255)
                } else {
                    views.setInt(R.id.widget_bg_image, "setImageAlpha", 255)
                }
                views.setInt(R.id.countdown_tree_card, "setBackgroundResource", appearance.cardDrawableRes)
                views.setInt(R.id.countdown_tree_pill, "setBackgroundResource", appearance.pillDrawableRes)

                views.setTextColor(R.id.countdown_badge_label, appearance.accentSoftColor)
                views.setTextViewText(R.id.countdown_primary, primaryText)
                views.setTextColor(R.id.countdown_primary, appearance.textPrimary)
                views.setTextViewText(R.id.countdown_secondary, secondaryText)
                views.setTextColor(R.id.countdown_secondary, appearance.textMuted)
                views.setTextViewText(
                    R.id.countdown_tree_label,
                    "Study Tree • $treeHealth% ($treeShortLabel)"
                )
                views.setTextColor(R.id.countdown_tree_label, appearance.textSecondary)
                if (dotBmp != null) {
                    views.setImageViewBitmap(R.id.countdown_tree_dot, dotBmp)
                }
                views.setImageViewResource(R.id.countdown_tree_image, treeDrawableRes)

                appWidgetManager.updateAppWidget(widgetId, views)
            } catch (_: Exception) {
                try {
                    val fallback = RemoteViews(context.packageName, R.layout.widget_al_countdown)
                    fallback.setOnClickPendingIntent(R.id.widget_countdown_root, launchIntent)
                    fallback.setTextViewText(R.id.countdown_primary, "Set Exam Date")
                    fallback.setTextViewText(R.id.countdown_secondary, "Tap to configure G.C.E. A/L date")
                    fallback.setImageViewResource(R.id.countdown_tree_image, R.drawable.tree_stage_3)
                    appWidgetManager.updateAppWidget(widgetId, fallback)
                } catch (_: Exception) {}
            }
        }
    }

    private fun drawDotBitmap(color: Int): Bitmap {
        val bmp = Bitmap.createBitmap(16, 16, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color }
        canvas.drawCircle(8f, 8f, 7f, paint)
        return bmp
    }
}
