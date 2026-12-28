package com.splittasks.kids.split_tasks_kids

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetPlugin

class TodoWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_todo)

            // Set up ListView service connection
            val intent = Intent(context, TodoWidgetService::class.java).apply {
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                data = Uri.parse(toUri(Intent.URI_INTENT_SCHEME))
            }
            views.setRemoteAdapter(R.id.widget_list, intent)
            views.setEmptyView(R.id.widget_list, R.id.widget_empty)

            // Set up template pending intent directly using HomeWidgetBackgroundIntent.getBroadcast.
            // This is mutable so the fill-in intent can append query parameters (like ?id=xxx).
            val itemClickPendingIntent = HomeWidgetBackgroundIntent.getBroadcast(
                context,
                Uri.parse("homeWidgetTodo://completeTask")
            )
            views.setPendingIntentTemplate(R.id.widget_list, itemClickPendingIntent)

            // Title click to launch app
            val appIntent = Intent(context, MainActivity::class.java)
            val appPendingIntent = PendingIntent.getActivity(
                context,
                0,
                appIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_title_container, appPendingIntent)

            // Read the dynamic background preference
            val prefs = HomeWidgetPlugin.getData(context)
            val bgType = prefs.getString("widget_background_type", "transparent") ?: "transparent"
            val isDarkGlass = bgType != "white"
            views.setTextColor(
                R.id.widget_title,
                if (isDarkGlass) android.graphics.Color.parseColor("#FFFFFF") else android.graphics.Color.parseColor("#1E293B")
            )
            views.setTextColor(
                R.id.widget_empty,
                if (isDarkGlass) android.graphics.Color.parseColor("#94A3B8") else android.graphics.Color.parseColor("#64748B")
            )
            if (bgType == "white") {
                views.setInt(R.id.widget_root_container, "setBackgroundResource", R.drawable.widget_background_white)
            } else if (bgType == "dark") {
                views.setInt(R.id.widget_root_container, "setBackgroundResource", R.drawable.widget_background_dark)
            } else {
                views.setInt(R.id.widget_root_container, "setBackgroundResource", R.drawable.widget_background_transparent)
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
            appWidgetManager.notifyAppWidgetViewDataChanged(appWidgetId, R.id.widget_list)
        }
        super.onUpdate(context, appWidgetManager, appWidgetIds)
    }
}
