package com.roxyofficial.studyplan

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject

class ALCountdownWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val raw = widgetData.getString("widget_countdown_json", null)
        val json = try {
            if (!raw.isNullOrEmpty()) JSONObject(raw) else JSONObject()
        } catch (_: Exception) {
            JSONObject()
        }

        val primaryText = json.optString("primaryText", "Set Exam Date")
        val secondaryText = json.optString("secondaryText", "Tap to configure G.C.E. A/L date")
        val treeStage = json.optInt("treeStage", 3)
        val treeHealth = json.optInt("treeHealth", 50)
        val treeShortLabel = json.optString("treeShortLabel", "Sapling")
        val treeColorHex = json.optString("treeColor", "#3B82F6")

        val treeColor = try {
            Color.parseColor(treeColorHex)
        } catch (_: Exception) {
            Color.parseColor("#3B82F6")
        }

        val dotBmp = drawDotBitmap(treeColor)
        val treeBmp = drawStudyTreeBitmap(treeStage)

        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.widget_al_countdown)
            val launchIntent = HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java)
            views.setOnClickPendingIntent(R.id.widget_countdown_root, launchIntent)

            views.setTextViewText(R.id.countdown_primary, primaryText)
            views.setTextViewText(R.id.countdown_secondary, secondaryText)
            views.setTextViewText(
                R.id.countdown_tree_label,
                "Study Tree • $treeHealth% ($treeShortLabel)"
            )
            views.setImageViewBitmap(R.id.countdown_tree_dot, dotBmp)
            views.setImageViewBitmap(R.id.countdown_tree_image, treeBmp)

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    private fun drawDotBitmap(color: Int): Bitmap {
        val bmp = Bitmap.createBitmap(20, 20, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color }
        canvas.drawCircle(10f, 10f, 9f, paint)
        return bmp
    }

    private fun drawStudyTreeBitmap(stage: Int): Bitmap {
        val size = 200
        val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)
        val s = size / 100f
        canvas.scale(s, s)

        val p = Paint(Paint.ANTI_ALIAS_FLAG)

        // Ground mound
        p.style = Paint.Style.FILL
        p.color = Color.parseColor("#1E293B")
        canvas.drawOval(RectF(16f, 82f, 84f, 94f), p)
        p.color = Color.parseColor("#334155")
        canvas.drawOval(RectF(22f, 81.5f, 78f, 90.5f), p)

        when (stage) {
            5 -> {
                val trunk = Path().apply {
                    moveTo(45f, 86f); lineTo(46f, 56f); lineTo(36f, 44f); lineTo(40f, 41f)
                    lineTo(47f, 50f); lineTo(47f, 40f); lineTo(53f, 40f); lineTo(53f, 50f)
                    lineTo(60f, 41f); lineTo(64f, 44f); lineTo(54f, 56f); lineTo(55f, 86f); close()
                }
                p.color = Color.parseColor("#78350F")
                canvas.drawPath(trunk, p)

                p.color = Color.parseColor("#059669"); canvas.drawCircle(50f, 36f, 24f, p)
                p.color = Color.parseColor("#10B981"); canvas.drawCircle(33f, 44f, 15f, p)
                canvas.drawCircle(67f, 44f, 15f, p)
                p.color = Color.parseColor("#34D399"); canvas.drawCircle(50f, 26f, 17f, p)
                canvas.drawCircle(39f, 34f, 11f, p)
                canvas.drawCircle(61f, 34f, 11f, p)

                p.color = Color.parseColor("#F472B6")
                canvas.drawCircle(38f, 29f, 3.2f, p)
                canvas.drawCircle(50f, 18f, 3.2f, p)
                canvas.drawCircle(69f, 42f, 2.8f, p)
                p.color = Color.parseColor("#FBBF24")
                canvas.drawCircle(60f, 26f, 3.0f, p)
                canvas.drawCircle(30f, 43f, 2.8f, p)
                p.color = Color.parseColor("#FDE68A")
                canvas.drawCircle(50f, 38f, 2.6f, p)
            }
            4 -> {
                val trunk = Path().apply {
                    moveTo(46f, 86f); lineTo(47f, 54f); lineTo(38f, 44f); lineTo(41f, 42f)
                    lineTo(48f, 49f); lineTo(48f, 40f); lineTo(52f, 40f); lineTo(52f, 49f)
                    lineTo(59f, 42f); lineTo(62f, 44f); lineTo(53f, 54f); lineTo(54f, 86f); close()
                }
                p.color = Color.parseColor("#78350F")
                canvas.drawPath(trunk, p)

                p.color = Color.parseColor("#16A34A"); canvas.drawCircle(50f, 40f, 21f, p)
                p.color = Color.parseColor("#22C55E"); canvas.drawCircle(35f, 46f, 13f, p)
                canvas.drawCircle(65f, 46f, 13f, p)
                p.color = Color.parseColor("#4ADE80"); canvas.drawCircle(50f, 28f, 15f, p)
                canvas.drawCircle(43f, 35f, 9f, p)
            }
            2 -> {
                val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = Color.parseColor("#78350F")
                    style = Paint.Style.STROKE
                    strokeCap = Paint.Cap.ROUND
                    strokeWidth = 5f
                }
                val p1 = Path().apply {
                    moveTo(47f, 86f); quadTo(48f, 64f, 51f, 50f); quadTo(44f, 46f, 35f, 50f)
                }
                canvas.drawPath(p1, strokePaint)
                strokePaint.strokeWidth = 3.5f
                val p2 = Path().apply {
                    moveTo(51f, 54f); quadTo(60f, 50f, 67f, 56f)
                }
                canvas.drawPath(p2, strokePaint)

                drawRotatedOval(canvas, 34f, 54f, 20f, 14f, -24f, Color.parseColor("#D97706"), p)
                drawRotatedOval(canvas, 50f, 44f, 24f, 16f, 14f, Color.parseColor("#F59E0B"), p)
                drawRotatedOval(canvas, 66f, 59f, 18f, 13f, 28f, Color.parseColor("#FB923C"), p)
                p.color = Color.parseColor("#D97706"); canvas.drawOval(RectF(34f, 82f, 42f, 86f), p)
                p.color = Color.parseColor("#B45309"); canvas.drawOval(RectF(58.5f, 83.2f, 65.5f, 86.8f), p)
            }
            1 -> {
                val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = Color.parseColor("#573B26")
                    style = Paint.Style.STROKE
                    strokeCap = Paint.Cap.ROUND
                    strokeWidth = 4f
                }
                val b1 = Path().apply {
                    moveTo(48f, 86f); lineTo(49f, 52f); lineTo(37f, 38f)
                    moveTo(49f, 56f); lineTo(62f, 41f)
                    moveTo(49f, 46f); lineTo(44f, 31f)
                    moveTo(56f, 48f); lineTo(67f, 45f)
                }
                canvas.drawPath(b1, strokePaint)
                strokePaint.strokeWidth = 2.5f
                val b2 = Path().apply {
                    moveTo(37f, 38f); lineTo(31f, 35f)
                    moveTo(62f, 41f); lineTo(68f, 36f)
                }
                canvas.drawPath(b2, strokePaint)

                drawRotatedOval(canvas, 34f, 84f, 9f, 4f, -10f, Color.parseColor("#92400E"), p)
                drawRotatedOval(canvas, 63f, 84f, 8f, 4f, 15f, Color.parseColor("#78350F"), p)
                p.color = Color.parseColor("#B45309"); canvas.drawOval(RectF(51.5f, 84.4f, 58.5f, 87.6f), p)
            }
            else -> {
                val stemPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = Color.parseColor("#78350F")
                    style = Paint.Style.STROKE
                    strokeWidth = 4.5f
                    strokeCap = Paint.Cap.ROUND
                }
                canvas.drawLine(50f, 86f, 50f, 50f, stemPaint)
                p.color = Color.parseColor("#22C55E")
                canvas.drawPath(Path().apply {
                    moveTo(50f, 64f); quadTo(36f, 58f, 34f, 47f); quadTo(46f, 47f, 50f, 60f); close()
                }, p)
                p.color = Color.parseColor("#4ADE80")
                canvas.drawPath(Path().apply {
                    moveTo(50f, 56f); quadTo(64f, 50f, 66f, 39f); quadTo(54f, 39f, 50f, 52f); close()
                }, p)
                p.color = Color.parseColor("#10B981")
                canvas.drawPath(Path().apply {
                    moveTo(50f, 50f); quadTo(42f, 36f, 50f, 26f); quadTo(58f, 36f, 50f, 50f); close()
                }, p)
                p.color = Color.parseColor("#60A5FA")
                canvas.drawCircle(50f, 36f, 2.2f, p)
            }
        }
        return bmp
    }

    private fun drawRotatedOval(
        canvas: Canvas,
        cx: Float,
        cy: Float,
        w: Float,
        h: Float,
        deg: Float,
        color: Int,
        paint: Paint
    ) {
        canvas.save()
        canvas.translate(cx, cy)
        canvas.rotate(deg)
        paint.color = color
        canvas.drawOval(RectF(-w / 2f, -h / 2f, w / 2f, h / 2f), paint)
        canvas.restore()
    }
}
