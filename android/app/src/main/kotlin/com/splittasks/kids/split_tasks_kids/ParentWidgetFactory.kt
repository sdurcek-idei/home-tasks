package com.splittasks.kids.split_tasks_kids

import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import org.json.JSONArray
import org.json.JSONObject
import es.antonborri.home_widget.HomeWidgetPlugin

class ParentWidgetFactory(private val context: Context) : RemoteViewsService.RemoteViewsFactory {
    private var listItems: List<ParentWidgetItem> = ArrayList()

    data class ParentWidgetItem(
        val id: String = "",
        val title: String,
        val points: Int = 0,
        val childName: String = "",
        val status: String = "",
        val iconKey: String = "",
        val themeIndex: Int = 5
    )

    private fun getIconEmoji(iconKey: String, title: String): String {
        val key = if (iconKey.isNotEmpty() && iconKey != "default") iconKey else inferKeyFromTitle(title)
        return when (key) {
            "vacuum" -> "🧹"
            "dishwasher" -> "🍽️"
            "bed" -> "🛏️"
            "book" -> "📚"
            "trash" -> "🗑️"
            "pets" -> "🐾"
            "cleaning" -> "🧼"
            "cooking" -> "🍳"
            "plants" -> "🌸"
            "sports" -> "⚽"
            "study" -> "✏️"
            "clothes" -> "👗"
            else -> "✨"
        }
    }

    private fun inferKeyFromTitle(title: String): String {
        val t = title.lowercase()
        if (t.contains("postel") || t.contains("izb") || t.contains("bed")) return "bed"
        if (t.contains("kvet") || t.contains("plant") || t.contains("polia") || t.contains("voda")) return "plants"
        if (t.contains("vysav") || t.contains("vacuum")) return "vacuum"
        if (t.contains("riad") || t.contains("dish") || t.contains("tanier")) return "dishwasher"
        if (t.contains("kni") || t.contains("cit") || t.contains("read") || t.contains("book")) return "book"
        if (t.contains("sme") || t.contains("trash") || t.contains("kos")) return "trash"
        if (t.contains("pes") || t.contains("zvier") || t.contains("dog") || t.contains("cat") || t.contains("mack")) return "pets"
        if (t.contains("uprat") || t.contains("clean") || t.contains("hrac")) return "cleaning"
        if (t.contains("var") || t.contains("kuch") || t.contains("cook") || t.contains("jedlo")) return "cooking"
        if (t.contains("spor") || t.contains("cvic") || t.contains("fit")) return "sports"
        if (t.contains("ucen") || t.contains("dikt") || t.contains("skol") || t.contains("test")) return "study"
        if (t.contains("oblec") || t.contains("saty") || t.contains("pran")) return "clothes"
        return "default"
    }

    override fun onCreate() {}

    override fun onDataSetChanged() {
        val prefs: SharedPreferences = HomeWidgetPlugin.getData(context)
        val tasksJsonStr = prefs.getString("widget_tasks_json", "[]") ?: "[]"
        val selectedChild = prefs.getString("widget_parent_selected_child", "") ?: ""
        val selectedCategory = prefs.getString("widget_parent_selected_category", "duties") ?: "duties"
        
        val newList = ArrayList<ParentWidgetItem>()
        
        try {
            val jsonArray = JSONArray(tasksJsonStr)
            for (i in 0 until jsonArray.length()) {
                val obj = jsonArray.getJSONObject(i)
                val taskType = obj.optString("type", "chore")
                val matchesCategory = if (selectedCategory == "chores") taskType == "chore" else taskType == "duty"
                
                if (matchesCategory) {
                    val childName = obj.optString("childName", "N/A")
                    val matchesChild = selectedChild == "Spolu" || childName.equals(selectedChild, ignoreCase = true)
                    
                    if (matchesChild) {
                        val item = ParentWidgetItem(
                            id = obj.optString("id", ""),
                            title = obj.optString("title", ""),
                            points = obj.optInt("points", 0),
                            childName = childName,
                            status = obj.optString("status", "pending"),
                            iconKey = obj.optString("iconKey", ""),
                            themeIndex = obj.optInt("themeIndex", 5)
                        )
                        newList.add(item)
                    }
                }
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }

        listItems = newList
    }

    override fun onDestroy() {}

    override fun getCount(): Int = listItems.size

    override fun getViewAt(position: Int): RemoteViews {
        if (position >= listItems.size) {
            return RemoteViews(context.packageName, R.layout.widget_parent_item)
        }
        val item = listItems[position]
        
        val prefs: SharedPreferences = HomeWidgetPlugin.getData(context)
        val selectedChild = prefs.getString("widget_parent_selected_child", "") ?: ""
        val bgType = prefs.getString("widget_background_type", "transparent") ?: "transparent"
        val isDarkGlass = bgType != "white"

        val views = RemoteViews(context.packageName, R.layout.widget_parent_item)
        views.setInt(
            R.id.widget_parent_item_root,
            "setBackgroundResource",
            if (isDarkGlass) R.drawable.widget_item_bg_dark else R.drawable.widget_item_bg_duty
        )
        val barRes = when (item.themeIndex) {
            0 -> R.drawable.widget_tab_theme_0
            1 -> R.drawable.widget_tab_theme_1
            2 -> R.drawable.widget_tab_theme_2
            3 -> R.drawable.widget_tab_theme_3
            4 -> R.drawable.widget_tab_theme_4
            else -> R.drawable.widget_tab_theme_5
        }
        views.setInt(R.id.parent_item_priority_bar, "setBackgroundResource", barRes)

        val emoji = getIconEmoji(item.iconKey, item.title)
        views.setTextViewText(R.id.parent_item_title, "$emoji  ${item.title}")
        views.setTextColor(
            R.id.parent_item_title,
            if (isDarkGlass) android.graphics.Color.parseColor("#FFFFFF") else android.graphics.Color.parseColor("#1E293B")
        )
        
        if (selectedChild == "Spolu") {
            views.setTextViewText(R.id.parent_item_info, "${item.childName} • +${item.points} ⭐")
        } else {
            views.setTextViewText(R.id.parent_item_info, "+${item.points} ⭐")
        }
        views.setTextColor(
            R.id.parent_item_info,
            if (isDarkGlass) android.graphics.Color.parseColor("#94A3B8") else android.graphics.Color.parseColor("#64748B")
        )

        // Set button state on the right
        if (item.status == "approved") {
            views.setTextViewText(R.id.parent_item_status_btn, "✓ SCHVÁLENÉ")
            views.setTextColor(R.id.parent_item_status_btn, android.graphics.Color.parseColor("#10B981"))
            views.setInt(R.id.parent_item_status_btn, "setBackgroundResource", R.drawable.widget_button_approved)
        } else if (item.status == "completed") {
            views.setTextViewText(R.id.parent_item_status_btn, "SCHVÁLIŤ")
            views.setTextColor(R.id.parent_item_status_btn, android.graphics.Color.parseColor("#FFFFFF"))
            views.setInt(R.id.parent_item_status_btn, "setBackgroundResource", R.drawable.widget_button_approve)
            
            // Set fill-in intent template for clicking SCHVÁLIŤ
            val fillInIntent = Intent().apply {
                data = Uri.parse("homeWidgetTodo://approveTask?id=${item.id}")
            }
            views.setOnClickFillInIntent(R.id.widget_parent_item_root, fillInIntent)
        } else {
            views.setTextViewText(R.id.parent_item_status_btn, "⏳ ČAKÁ")
            views.setTextColor(
                R.id.parent_item_status_btn,
                if (isDarkGlass) android.graphics.Color.parseColor("#CBD5E1") else android.graphics.Color.parseColor("#64748B")
            )
            views.setInt(
                R.id.parent_item_status_btn,
                "setBackgroundResource",
                if (isDarkGlass) R.drawable.widget_tab_inactive_dark else R.drawable.widget_button_pending
            )
        }

        return views
    }

    override fun getLoadingView(): RemoteViews? = null

    override fun getViewTypeCount(): Int = 1

    override fun getItemId(position: Int): Long = position.toLong()

    override fun hasStableIds(): Boolean = true
}
