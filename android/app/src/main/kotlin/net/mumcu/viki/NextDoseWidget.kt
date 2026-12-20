package net.mumcu.viki

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.os.Build
import android.text.format.DateFormat
import android.text.format.DateUtils
import android.widget.RemoteViews

/** Home screen widget with the next medicine. */
class NextDoseWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = refresh(context)

    companion object {
        fun pin(c: Context): Boolean {
            val manager = AppWidgetManager.getInstance(c)
            return Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && manager != null &&
                manager.isRequestPinAppWidgetSupported &&
                manager.requestPinAppWidget(ComponentName(c, NextDoseWidget::class.java), null, null)
        }

        fun refresh(c: Context) {
            val manager = AppWidgetManager.getInstance(c) ?: return
            val widget = ComponentName(c, NextDoseWidget::class.java)
            if (manager.getAppWidgetIds(widget).isEmpty()) return
            val texts = Reminders.settings(c)
            val views = RemoteViews(c.packageName, R.layout.next_dose_widget)
            val next = Reminders.nextDose(c)
            views.setTextViewText(R.id.widget_label, texts.optString("next", c.getString(R.string.widget_label)))
            if (next == null) {
                views.setTextViewText(R.id.widget_time, "–")
                views.setTextViewText(R.id.widget_name, texts.optString("none"))
            } else {
                val (at, name) = next
                val day = if (DateUtils.isToday(at.timeInMillis)) "" else DateFormat.format("EEE ", at).toString()
                views.setTextViewText(R.id.widget_time, day + DateFormat.getTimeFormat(c).format(at.time))
                views.setTextViewText(R.id.widget_name, name)
            }
            views.setOnClickPendingIntent(R.id.widget_root, Reminders.openApp(c))
            manager.updateAppWidget(widget, views)
        }
    }
}
