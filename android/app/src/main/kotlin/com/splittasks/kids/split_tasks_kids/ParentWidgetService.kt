package com.splittasks.kids.split_tasks_kids

import android.content.Intent
import android.widget.RemoteViewsService

class ParentWidgetService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        return ParentWidgetFactory(this.applicationContext)
    }
}
