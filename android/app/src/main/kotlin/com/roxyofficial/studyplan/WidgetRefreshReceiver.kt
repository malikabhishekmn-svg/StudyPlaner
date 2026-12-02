package com.roxyofficial.studyplan

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class WidgetRefreshReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent?) {
        WidgetRefreshScheduler.refreshAllWidgets(context)
        WidgetRefreshScheduler.schedule(context)
    }
}
