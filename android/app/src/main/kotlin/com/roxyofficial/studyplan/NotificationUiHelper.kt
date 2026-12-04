package com.roxyofficial.studyplan

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import androidx.core.content.ContextCompat

/**
 * Shared notification styling constants and bitmap helpers so all native
 * StudyPlaner notifications display the full-color app icon and brand blue accent.
 */
object NotificationUiHelper {
    const val ACCENT_COLOR: Int = 0xFF3B82F6.toInt()
    const val TICKER_TEXT: String = "Study Planner"

    fun loadAppLargeIcon(context: Context): Bitmap? {
        try {
            BitmapFactory.decodeResource(context.resources, R.drawable.ic_launcher_notif)?.let {
                return it
            }
        } catch (_: Throwable) {
        }

        return try {
            val drawable = ContextCompat.getDrawable(context, R.mipmap.ic_launcher) ?: return null
            if (drawable is BitmapDrawable && drawable.bitmap != null) {
                return drawable.bitmap
            }
            val size = 192
            val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)
            drawable.setBounds(0, 0, canvas.width, canvas.height)
            drawable.draw(canvas)
            bitmap
        } catch (_: Throwable) {
            null
        }
    }
}
