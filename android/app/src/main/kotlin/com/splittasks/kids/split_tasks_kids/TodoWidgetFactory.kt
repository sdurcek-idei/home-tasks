package com.splittasks.kids.split_tasks_kids

import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import org.json.JSONArray
import org.json.JSONObject
import es.antonborri.home_widget.HomeWidgetPlugin
import android.net.Uri

class TodoWidgetFactory(private val context: Context) : RemoteViewsService.RemoteViewsFactory {
    private var tasksList: List<TodoItem> = ArrayList()

    data class TodoItem(
        val id: String = "",
        val title: String,
        val points: Int = 0,
        val childName: String = "",
        val status: String = "",
        val type: String = "",
        val isHeader: Boolean = false,
        val dueDate: String = "",
        val priority: String = "medium",
        val priorityText: String = "",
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
        
        val duties = ArrayList<TodoItem>()
        val chores = ArrayList<TodoItem>()
        
        try {
            val jsonArray = JSONArray(tasksJsonStr)
            for (i in 0 until jsonArray.length()) {
                val obj = jsonArray.getJSONObject(i)
                val taskType = obj.optString("type", "chore")
                val item = TodoItem(
                    id = obj.optString("id", ""),
                    title = obj.optString("title", ""),
                    points = obj.optInt("points", 0),
                    childName = obj.optString("childName", ""),
                    status = obj.optString("status", ""),
                    type = taskType,
                    isHeader = false,
                    dueDate = obj.optString("dueDate", ""),
                    priority = obj.optString("priority", "medium"),
                    priorityText = obj.optString("priorityText", ""),
                    iconKey = obj.optString("iconKey", ""),
                    themeIndex = obj.optInt("themeIndex", 5)
                )
                if (taskType == "duty") {
                    duties.add(item)
                } else {
                    chores.add(item)
                }
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }

        val newList = ArrayList<TodoItem>()
        if (duties.isNotEmpty()) {
            newList.add(TodoItem(title = "DOMÁCA VÝPOMOC", isHeader = true))
            newList.addAll(duties)
        }
        if (chores.isNotEmpty()) {
            newList.add(TodoItem(title = "DOMÁCE PRÁCE A ÚLOHY", isHeader = true))
            newList.addAll(chores)
        }
        tasksList = newList
    }

    override fun onDestroy() {}

    override fun getCount(): Int = tasksList.size

    override fun getViewAt(position: Int): RemoteViews {
        if (position >= tasksList.size) {
            return RemoteViews(context.packageName, R.layout.widget_todo_item)
        }
        val task = tasksList[position]

        if (task.isHeader) {
            val views = RemoteViews(context.packageName, R.layout.widget_todo_header)
            views.setTextViewText(R.id.header_title, task.title)
            return views
        }

        val prefs: SharedPreferences = HomeWidgetPlugin.getData(context)
        val bgType = prefs.getString("widget_background_type", "transparent") ?: "transparent"
        val isDarkGlass = bgType != "white"

        val views = RemoteViews(context.packageName, R.layout.widget_todo_item)
        val emoji = getIconEmoji(task.iconKey, task.title)
        views.setTextViewText(R.id.item_title, "$emoji  ${task.title}")
        views.setTextColor(
            R.id.item_title,
            if (isDarkGlass) android.graphics.Color.parseColor("#FFFFFF") else android.graphics.Color.parseColor("#1E293B")
        )

        // Set rich subtext
        val infoText = if (task.type == "duty") {
            "${task.childName} • +${task.points} ⭐ • Služba"
        } else {
            val priorityPart = if (task.priorityText.isNotEmpty()) " • ${task.priorityText} pr." else ""
            val duePart = if (task.dueDate.isNotEmpty()) " • ${task.dueDate}" else ""
            "${task.childName} • +${task.points} ⭐$duePart$priorityPart"
        }
        views.setTextViewText(R.id.item_info, infoText)
        views.setTextColor(
            R.id.item_info,
            if (isDarkGlass) android.graphics.Color.parseColor("#94A3B8") else android.graphics.Color.parseColor("#64748B")
        )

        // Dynamic background shape and left accent bar drawable
        var bgRes = if (isDarkGlass) R.drawable.widget_item_bg_dark else R.drawable.widget_item_bg_white
        var barBgRes = when (task.themeIndex) {
            0 -> R.drawable.widget_tab_theme_0
            1 -> R.drawable.widget_tab_theme_1
            2 -> R.drawable.widget_tab_theme_2
            3 -> R.drawable.widget_tab_theme_3
            4 -> R.drawable.widget_tab_theme_4
            else -> R.drawable.widget_tab_theme_5
        }

        if (!isDarkGlass) {
            if (task.type == "duty") {
                bgRes = R.drawable.widget_item_bg_duty
            } else {
                when (task.priority) {
                    "high" -> bgRes = R.drawable.widget_item_bg_high
                    "medium" -> bgRes = R.drawable.widget_item_bg_medium
                    else -> bgRes = R.drawable.widget_item_bg_white
                }
            }
        }

        views.setInt(R.id.widget_item_root, "setBackgroundResource", bgRes)
        views.setInt(R.id.item_priority_bar, "setBackgroundResource", barBgRes)

        // Set button state
        if (task.status == "completed" || task.status == "approved") {
            views.setTextViewText(R.id.item_button, "✓ HOTOVO")
            views.setTextColor(R.id.item_button, android.graphics.Color.parseColor("#10B981"))
            views.setInt(R.id.item_button, "setBackgroundResource", R.drawable.widget_button_done)
        } else {
            views.setTextViewText(R.id.item_button, "MÁM TO 💪")
            views.setTextColor(R.id.item_button, android.graphics.Color.parseColor("#FFFFFF"))
            views.setInt(R.id.item_button, "setBackgroundResource", barBgRes)
        }

        // Click handler via fill-in intent template
        val fillInIntent = Intent().apply {
            data = Uri.parse("homeWidgetTodo://completeTask?id=${task.id}")
        }
        views.setOnClickFillInIntent(R.id.widget_item_root, fillInIntent)

        return views
    }

    override fun getLoadingView(): RemoteViews? = null

    override fun getViewTypeCount(): Int = 2

    override fun getItemId(position: Int): Long = position.toLong()

    override fun hasStableIds(): Boolean = true
}
