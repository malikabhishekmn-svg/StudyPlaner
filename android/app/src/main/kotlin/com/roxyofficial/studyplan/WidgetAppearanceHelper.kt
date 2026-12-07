package com.roxyofficial.studyplan

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.os.Build
import es.antonborri.home_widget.HomeWidgetBackgroundReceiver
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import org.json.JSONObject

data class WidgetAppearanceConfig(
    val theme: String,
    val opacity: Int,
    val accent: String,
    val style: String,
    val isLight: Boolean,
    val bgDrawableRes: Int,
    val cardDrawableRes: Int,
    val overdueCardDrawableRes: Int,
    val pillDrawableRes: Int,
    val textPrimary: Int,
    val textSecondary: Int,
    val textMuted: Int,
    val accentColor: Int,
    val accentSoftColor: Int,
    val bgAlpha255: Int,
)

object WidgetAppearanceHelper {

    fun load(widgetData: SharedPreferences?): WidgetAppearanceConfig {
        val raw = try {
            widgetData?.getString("widget_appearance_json", null)
        } catch (_: Exception) {
            null
        }
        val json = try {
            if (!raw.isNullOrEmpty()) JSONObject(raw) else JSONObject()
        } catch (_: Exception) {
            JSONObject()
        }

        val fallbackTheme = try {
            val mode = widgetData?.getString("widget_theme_mode", null)
            if (mode == "light") "light" else "amoled"
        } catch (_: Exception) {
            "amoled"
        }
        val theme = json.optString("theme", fallbackTheme).let {
            if (it.isNullOrEmpty()) fallbackTheme else it
        }
        val opacity = json.optInt("opacity", 96).coerceIn(35, 100)
        val accent = json.optString("accent", "blue")
        val style = json.optString("style", "modern")

        val isLight = theme == "light"
        val bgDrawableRes = when (theme) {
            "slate" -> R.drawable.widget_bg_slate
            "glass" -> R.drawable.widget_bg_glass
            "light" -> R.drawable.widget_bg_light
            else -> R.drawable.widget_bg_amoled
        }

        val cardDrawableRes = if (isLight) {
            R.drawable.widget_card_bg_light
        } else {
            R.drawable.widget_card_bg
        }

        val overdueCardDrawableRes = if (isLight) {
            R.drawable.widget_card_overdue_bg_light
        } else {
            R.drawable.widget_card_overdue_bg
        }

        val pillDrawableRes = if (isLight) {
            R.drawable.widget_badge_pill_light
        } else {
            R.drawable.widget_badge_pill
        }

        val textPrimary = Color.parseColor(if (isLight) "#09090B" else "#FAFAFA")
        val textSecondary = Color.parseColor(if (isLight) "#3F3F46" else "#D4D4D8")
        val textMuted = Color.parseColor(if (isLight) "#71717A" else "#9CA3AF")

        val (accentHex, accentSoftHex) = when (accent) {
            "emerald" -> "#10B981" to (if (isLight) "#047857" else "#6EE7B7")
            "purple" -> "#8B5CF6" to (if (isLight) "#6D28D9" else "#C4B5FD")
            "gold" -> "#F59E0B" to (if (isLight) "#B45309" else "#FDE68A")
            else -> "#3B82F6" to (if (isLight) "#1D4ED8" else "#93C5FD")
        }

        val effectiveOpacity = if (theme == "glass") minOf(opacity, 82) else opacity
        val bgAlpha255 = (effectiveOpacity * 255) / 100

        return WidgetAppearanceConfig(
            theme = theme,
            opacity = opacity,
            accent = accent,
            style = style,
            isLight = isLight,
            bgDrawableRes = bgDrawableRes,
            cardDrawableRes = cardDrawableRes,
            overdueCardDrawableRes = overdueCardDrawableRes,
            pillDrawableRes = pillDrawableRes,
            textPrimary = textPrimary,
            textSecondary = textSecondary,
            textMuted = textMuted,
            accentColor = Color.parseColor(accentHex),
            accentSoftColor = Color.parseColor(accentSoftHex),
            bgAlpha255 = bgAlpha255,
        )
    }

    fun buildLaunchPendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            action = HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val piFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getActivity(context, 0, intent, piFlags)
    }

    fun buildBackgroundToggleIntent(
        context: Context,
        taskId: String,
        requestCode: Int
    ): PendingIntent {
        val intent = Intent(context, HomeWidgetBackgroundReceiver::class.java).apply {
            action = "es.antonborri.home_widget.action.BACKGROUND"
            data = Uri.parse("studyplan://toggle_task?taskId=${Uri.encode(taskId)}")
        }
        val piFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getBroadcast(context, requestCode, intent, piFlags)
    }

    fun buildBackgroundToggleTemplateIntent(context: Context): PendingIntent {
        val intent = Intent(context, HomeWidgetBackgroundReceiver::class.java).apply {
            action = "es.antonborri.home_widget.action.BACKGROUND"
        }
        val piFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getBroadcast(context, 4100, intent, piFlags)
    }
}
