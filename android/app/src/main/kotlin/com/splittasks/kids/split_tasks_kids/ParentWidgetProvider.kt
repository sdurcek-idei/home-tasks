package com.splittasks.kids.split_tasks_kids

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray

class ParentWidgetProvider : AppWidgetProvider() {
    companion object {
        const val ACTION_SWITCH_CHILD = "com.splittasks.kids.split_tasks_kids.ACTION_SWITCH_CHILD"
        const val EXTRA_CHILD_NAME = "com.splittasks.kids.split_tasks_kids.EXTRA_CHILD_NAME"
        const val ACTION_SWITCH_CATEGORY = "com.splittasks.kids.split_tasks_kids.ACTION_SWITCH_CATEGORY"
        const val EXTRA_CATEGORY = "com.splittasks.kids.split_tasks_kids.EXTRA_CATEGORY"
    }

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        val prefs = HomeWidgetPlugin.getData(context)
        val childrenJsonStr = prefs.getString("widget_children_names", "[]") ?: "[]"
        val childThemesStr = prefs.getString("widget_children_themes", "{}") ?: "{}"
        val selectedChild = prefs.getString("widget_parent_selected_child", "") ?: ""
        val selectedCategory = prefs.getString("widget_parent_selected_category", "duties") ?: "duties"
        val bgType = prefs.getString("widget_background_type", "transparent") ?: "transparent"
        val parentThemeIdx = prefs.getInt("widget_theme_index", 5)

        val childThemesMap = HashMap<String, Int>()
        try {
            val themeObj = org.json.JSONObject(childThemesStr)
            val keys = themeObj.keys()
            while (keys.hasNext()) {
                val k = keys.next()
                childThemesMap[k] = themeObj.optInt(k, 5)
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }

        val childrenList = ArrayList<String>()
        childrenList.add("Spolu")
        try {
            val arr = JSONArray(childrenJsonStr)
            for (i in 0 until arr.length()) {
                childrenList.add(arr.getString(i))
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }

        // Determine which child is active
        var activeChild = selectedChild
        if (activeChild.isEmpty() && childrenList.isNotEmpty()) {
            activeChild = "Spolu"
            prefs.edit().putString("widget_parent_selected_child", activeChild).apply()
        }

        val isDarkGlass = bgType != "white"
        val inactiveTabBg = if (isDarkGlass) R.drawable.widget_tab_inactive_dark else R.drawable.widget_tab_inactive
        val inactiveTabText = if (isDarkGlass) android.graphics.Color.parseColor("#CBD5E1") else android.graphics.Color.parseColor("#64748B")

        fun getThemeTabRes(idx: Int): Int {
            return when (idx) {
                0 -> R.drawable.widget_tab_theme_0
                1 -> R.drawable.widget_tab_theme_1
                2 -> R.drawable.widget_tab_theme_2
                3 -> R.drawable.widget_tab_theme_3
                4 -> R.drawable.widget_tab_theme_4
                else -> R.drawable.widget_tab_theme_5
            }
        }

        val activeThemeIdx = if (activeChild == "Spolu") parentThemeIdx else (childThemesMap[activeChild] ?: parentThemeIdx)
        val activeCatTabRes = getThemeTabRes(activeThemeIdx)

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_parent)

            // Dynamic Title based on category
            if (selectedCategory == "chores") {
                views.setTextViewText(R.id.widget_parent_title, "⚡ Úlohy detí")
            } else {
                views.setTextViewText(R.id.widget_parent_title, "🧹 Domáca výpomoc")
            }
            views.setTextColor(
                R.id.widget_parent_title,
                if (isDarkGlass) android.graphics.Color.parseColor("#FFFFFF") else android.graphics.Color.parseColor("#1E293B")
            )
            views.setTextColor(
                R.id.widget_parent_empty,
                if (isDarkGlass) android.graphics.Color.parseColor("#94A3B8") else android.graphics.Color.parseColor("#64748B")
            )

            // Set up ListView service connection
            val intent = Intent(context, ParentWidgetService::class.java).apply {
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                data = Uri.parse(toUri(Intent.URI_INTENT_SCHEME))
            }
            views.setRemoteAdapter(R.id.widget_parent_list, intent)
            views.setEmptyView(R.id.widget_parent_list, R.id.widget_parent_empty)

            // Click template targets background callback
            val itemClickPendingIntent = HomeWidgetBackgroundIntent.getBroadcast(
                context,
                Uri.parse("homeWidgetTodo://approveTask")
            )
            views.setPendingIntentTemplate(R.id.widget_parent_list, itemClickPendingIntent)

            // Title click launches app
            val appIntent = Intent(context, MainActivity::class.java)
            val appPendingIntent = PendingIntent.getActivity(
                context,
                0,
                appIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_parent_title_container, appPendingIntent)

            // Set up Child Tabs switcher (up to 5 tabs: Spolu + 4 children)
            val tabIds = arrayOf(
                R.id.parent_tab_0,
                R.id.parent_tab_1,
                R.id.parent_tab_2,
                R.id.parent_tab_3,
                R.id.parent_tab_4
            )

            for (i in 0 until 5) {
                val tabId = tabIds[i]
                if (i < childrenList.size) {
                    val childName = childrenList[i]
                    views.setViewVisibility(tabId, View.VISIBLE)
                    views.setTextViewText(tabId, childName)

                    if (childName == activeChild) {
                        val tabThemeIdx = if (childName == "Spolu") parentThemeIdx else (childThemesMap[childName] ?: parentThemeIdx)
                        views.setTextColor(tabId, android.graphics.Color.parseColor("#FFFFFF"))
                        views.setInt(tabId, "setBackgroundResource", getThemeTabRes(tabThemeIdx))
                    } else {
                        views.setTextColor(tabId, inactiveTabText)
                        views.setInt(tabId, "setBackgroundResource", inactiveTabBg)
                    }

                    // Click intent to switch active child tab
                    val switchIntent = Intent(context, ParentWidgetProvider::class.java).apply {
                        action = ACTION_SWITCH_CHILD
                        putExtra(EXTRA_CHILD_NAME, childName)
                    }
                    val switchPendingIntent = PendingIntent.getBroadcast(
                        context,
                        i, // unique request code per tab
                        switchIntent,
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                    )
                    views.setOnClickPendingIntent(tabId, switchPendingIntent)
                } else {
                    views.setViewVisibility(tabId, View.GONE)
                }
            }

            // Set up Category tabs styling
            if (selectedCategory == "chores") {
                views.setTextColor(R.id.parent_cat_tab_chores, android.graphics.Color.parseColor("#FFFFFF"))
                views.setInt(R.id.parent_cat_tab_chores, "setBackgroundResource", activeCatTabRes)

                views.setTextColor(R.id.parent_cat_tab_duties, inactiveTabText)
                views.setInt(R.id.parent_cat_tab_duties, "setBackgroundResource", inactiveTabBg)
            } else {
                views.setTextColor(R.id.parent_cat_tab_chores, inactiveTabText)
                views.setInt(R.id.parent_cat_tab_chores, "setBackgroundResource", inactiveTabBg)

                views.setTextColor(R.id.parent_cat_tab_duties, android.graphics.Color.parseColor("#FFFFFF"))
                views.setInt(R.id.parent_cat_tab_duties, "setBackgroundResource", activeCatTabRes)
            }

            // Set up Category intents
            val switchChoresIntent = Intent(context, ParentWidgetProvider::class.java).apply {
                action = ACTION_SWITCH_CATEGORY
                putExtra(EXTRA_CATEGORY, "chores")
            }
            val pendingChoresIntent = PendingIntent.getBroadcast(
                context,
                100,
                switchChoresIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.parent_cat_tab_chores, pendingChoresIntent)

            val switchDutiesIntent = Intent(context, ParentWidgetProvider::class.java).apply {
                action = ACTION_SWITCH_CATEGORY
                putExtra(EXTRA_CATEGORY, "duties")
            }
            val pendingDutiesIntent = PendingIntent.getBroadcast(
                context,
                101,
                switchDutiesIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.parent_cat_tab_duties, pendingDutiesIntent)

            // Dynamic background preference
            if (bgType == "white") {
                views.setInt(R.id.widget_parent_root_container, "setBackgroundResource", R.drawable.widget_background_white)
            } else if (bgType == "dark") {
                views.setInt(R.id.widget_parent_root_container, "setBackgroundResource", R.drawable.widget_background_dark)
            } else {
                views.setInt(R.id.widget_parent_root_container, "setBackgroundResource", R.drawable.widget_background_transparent)
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
            appWidgetManager.notifyAppWidgetViewDataChanged(appWidgetId, R.id.widget_parent_list)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_SWITCH_CHILD) {
            val childName = intent.getStringExtra(EXTRA_CHILD_NAME)
            if (childName != null) {
                val prefs = HomeWidgetPlugin.getData(context)
                prefs.edit().putString("widget_parent_selected_child", childName).apply()

                // Request widget update to apply changes
                val appWidgetManager = AppWidgetManager.getInstance(context)
                val componentName = ComponentName(context, ParentWidgetProvider::class.java)
                val appWidgetIds = appWidgetManager.getAppWidgetIds(componentName)
                
                onUpdate(context, appWidgetManager, appWidgetIds)
            }
        } else if (intent.action == ACTION_SWITCH_CATEGORY) {
            val category = intent.getStringExtra(EXTRA_CATEGORY)
            if (category != null) {
                val prefs = HomeWidgetPlugin.getData(context)
                prefs.edit().putString("widget_parent_selected_category", category).apply()

                val appWidgetManager = AppWidgetManager.getInstance(context)
                val componentName = ComponentName(context, ParentWidgetProvider::class.java)
                val appWidgetIds = appWidgetManager.getAppWidgetIds(componentName)

                onUpdate(context, appWidgetManager, appWidgetIds)
            }
        }
        super.onReceive(context, intent)
    }
}
