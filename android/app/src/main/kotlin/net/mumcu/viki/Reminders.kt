package net.mumcu.viki

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

/** Keeps the medicine schedule and sets one alarm per dose for its next occurrence. */
object Reminders {
    private const val CHANNEL = "medicines"
    const val FIRE = "net.mumcu.viki.DOSE"

    private fun prefs(c: Context) = c.getSharedPreferences("reminders", Context.MODE_PRIVATE)

    private fun items(c: Context): List<JSONObject> {
        val array = JSONArray(prefs(c).getString("items", "[]"))
        return List(array.length()) { array.getJSONObject(it) }
    }

    private fun notifications(c: Context) = c.getSystemService(NotificationManager::class.java)
    private fun alarms(c: Context) = c.getSystemService(AlarmManager::class.java)

    fun canBeExact(c: Context) =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarms(c).canScheduleExactAlarms()

    fun replaceAll(c: Context, channelName: String, json: String) {
        val old = items(c)
        prefs(c).edit().putString("items", json).apply()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            notifications(c).createNotificationChannel(
                NotificationChannel(CHANNEL, channelName, NotificationManager.IMPORTANCE_HIGH)
            )
        }
        val new = items(c)
        // Drop alarms and notifications of removed doses and of those already taken.
        val open = new.filter { it.getLong("notBefore") == 0L }.map { it.getString("id") }.toSet()
        for (item in old) {
            alarms(c).cancel(pending(c, item))
            val id = item.getString("id")
            if (id !in open) notifications(c).cancel(id, 0)
        }
        new.forEach { schedule(c, it) }
    }

    fun scheduleAll(c: Context) = items(c).forEach { schedule(c, it) }

    private fun pending(c: Context, item: JSONObject): PendingIntent =
        PendingIntent.getBroadcast(
            c, 0,
            // The data URI makes every dose a distinct intent.
            Intent(FIRE, Uri.parse("viki:" + Uri.encode(item.getString("id"))), c, ReminderReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

    private fun schedule(c: Context, item: JSONObject) {
        val at = next(item) ?: return
        val intent = pending(c, item)
        if (canBeExact(c)) {
            alarms(c).setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
        } else {
            alarms(c).setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
        }
    }

    private fun next(item: JSONObject): Long? {
        val days = item.getJSONArray("days").let { a -> List(a.length()) { a.getInt(it) } }
        val minutes = item.getInt("minutes")
        val after = maxOf(System.currentTimeMillis(), item.getLong("notBefore") - 1)
        for (offset in 0..8) {
            val at = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_MONTH, offset)
                set(Calendar.HOUR_OF_DAY, minutes / 60)
                set(Calendar.MINUTE, minutes % 60)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            // Calendar counts from Sunday = 1, the app from Monday = 1.
            val weekday = (at.get(Calendar.DAY_OF_WEEK) + 5) % 7 + 1
            if (weekday in days && at.timeInMillis > after) return at.timeInMillis
        }
        return null
    }

    fun fire(c: Context, id: String) {
        val item = items(c).find { it.getString("id") == id } ?: return
        val open = PendingIntent.getActivity(
            c, 0, Intent(c, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(c, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(c).setPriority(Notification.PRIORITY_HIGH).setDefaults(Notification.DEFAULT_ALL)
        }
        notifications(c).notify(
            id, 0,
            builder.setSmallIcon(R.drawable.ic_dose)
                .setColor(0xFF0B8F87.toInt())
                .setContentTitle(item.getString("title"))
                .setContentText(item.getString("body"))
                .setCategory(Notification.CATEGORY_REMINDER)
                .setContentIntent(open)
                .setAutoCancel(true)
                .build()
        )
        schedule(c, item)
    }
}

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Reminders.FIRE) {
            Reminders.fire(context, intent.data!!.schemeSpecificPart)
        } else {
            // Restart, app update, clock or permission change: alarms must be set again.
            Reminders.scheduleAll(context)
        }
    }
}
