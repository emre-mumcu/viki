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

/**
 * Keeps the medicine schedule and sets one alarm per dose for its next
 * occurrence, plus one for a repeated or snoozed reminder.
 */
object Reminders {
    private const val CHANNEL = "medicines"
    private const val REPEAT_MS = 15 * 60_000L
    private const val MAX_REPEATS = 3

    const val FIRE = "net.mumcu.viki.DOSE"
    const val AGAIN = "net.mumcu.viki.AGAIN"
    const val TAKEN = "net.mumcu.viki.TAKEN"
    const val SNOOZE = "net.mumcu.viki.SNOOZE"

    private fun prefs(c: Context) = c.getSharedPreferences("reminders", Context.MODE_PRIVATE)

    private fun items(c: Context): List<JSONObject> {
        val array = JSONArray(prefs(c).getString("items", "[]"))
        return List(array.length()) { array.getJSONObject(it) }
    }

    /** Switches and translated texts. */
    fun settings(c: Context) = JSONObject(prefs(c).getString("settings", "{}")!!)
    private fun isOn(c: Context) = settings(c).optBoolean("on", true)

    private fun notifications(c: Context) = c.getSystemService(NotificationManager::class.java)
    private fun alarms(c: Context) = c.getSystemService(AlarmManager::class.java)

    fun canBeExact(c: Context) =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarms(c).canScheduleExactAlarms()

    fun replaceAll(c: Context, json: String, settings: String) {
        val old = items(c)
        prefs(c).edit().putString("items", json).putString("settings", settings).apply()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            notifications(c).createNotificationChannel(
                NotificationChannel(CHANNEL, settings(c).getString("channel"), NotificationManager.IMPORTANCE_HIGH)
            )
        }
        // Drop alarms and notifications of removed doses and of those already taken.
        val open = if (!isOn(c)) emptySet() else
            items(c).filter { it.getLong("notBefore") == 0L }.map { it.getString("id") }.toSet()
        for (item in old) {
            val id = item.getString("id")
            alarms(c).cancel(pending(c, FIRE, id))
            if (id !in open) dismiss(c, id)
        }
        scheduleAll(c)
        NextDoseWidget.refresh(c)
    }

    fun scheduleAll(c: Context) = items(c).forEach { schedule(c, it) }

    private fun dismiss(c: Context, id: String) {
        alarms(c).cancel(pending(c, AGAIN, id))
        notifications(c).cancel(id, 0)
    }

    private fun pending(c: Context, action: String, id: String, day: String = "", count: Int = 0): PendingIntent =
        PendingIntent.getBroadcast(
            c, 0,
            // The data URI makes every dose a distinct intent.
            Intent(action, Uri.parse("viki:" + Uri.encode(id)), c, ReminderReceiver::class.java)
                .putExtra("day", day).putExtra("count", count),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

    private fun setAlarm(c: Context, at: Long, intent: PendingIntent) {
        if (canBeExact(c)) {
            alarms(c).setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
        } else {
            alarms(c).setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
        }
    }

    private fun schedule(c: Context, item: JSONObject) {
        if (!isOn(c)) return
        val at = next(item) ?: return
        setAlarm(c, at.timeInMillis, pending(c, FIRE, item.getString("id"), dayKey(at)))
    }

    private fun dayKey(at: Calendar) = String.format(
        java.util.Locale.ROOT, "%04d-%02d-%02d",
        at.get(Calendar.YEAR), at.get(Calendar.MONTH) + 1, at.get(Calendar.DAY_OF_MONTH)
    )

    /** Days since 1970-01-01 in local time. */
    private fun epochDay(at: Calendar) = Math.floorDiv(
        at.timeInMillis + at.get(Calendar.ZONE_OFFSET) + at.get(Calendar.DST_OFFSET), 86_400_000L
    ).toInt()

    /** The time of a dose [offset] days from now, or null if it is not due that day. */
    private fun doseOn(item: JSONObject, offset: Int): Calendar? {
        val minutes = item.getInt("minutes")
        val at = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, minutes / 60)
            set(Calendar.MINUTE, minutes % 60)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            add(Calendar.DAY_OF_MONTH, offset)
        }
        val day = epochDay(at)
        // Calendar counts from Sunday = 1, the app from Monday = 1.
        val weekday = (at.get(Calendar.DAY_OF_WEEK) + 5) % 7 + 1
        val days = item.getJSONArray("days")
        val due = day >= item.optInt("from", 0) && day <= item.optInt("until", Int.MAX_VALUE) &&
            Math.floorMod(day - item.optInt("anchor", 0), item.optInt("every", 1)) == 0 &&
            (0 until days.length()).any { days.getInt(it) == weekday }
        return if (due) at else null
    }

    private fun next(item: JSONObject): Calendar? {
        val after = maxOf(System.currentTimeMillis(), item.getLong("notBefore") - 1)
        val wait = maxOf(0, item.optInt("from", 0) - epochDay(Calendar.getInstance()))
        for (offset in wait..wait + maxOf(8, item.optInt("every", 1) + 1)) {
            val at = doseOn(item, offset)
            if (at != null && at.timeInMillis > after) return at
        }
        return null
    }

    /** The first open dose of today, even if late, else the next planned one. */
    fun nextDose(c: Context): Pair<Calendar, String>? {
        val now = System.currentTimeMillis()
        return items(c).mapNotNull { item ->
            val today = if (item.getLong("notBefore") <= now) doseOn(item, 0) else null
            (today ?: next(item))?.let { it to item.optString("name", item.getString("title")) }
        }.minByOrNull { it.first.timeInMillis }
    }

    /** Shows a reminder; [count] is above zero when it is repeated. */
    fun fire(c: Context, id: String, day: String, count: Int) {
        val item = items(c).find { it.getString("id") == id } ?: return
        if (!isOn(c)) return
        val texts = settings(c)
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(c, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(c).setPriority(Notification.PRIORITY_HIGH).setDefaults(Notification.DEFAULT_ALL)
        }
        fun action(name: String, text: String) = Notification.Action.Builder(
            null, texts.optString(text), pending(c, name, id, day)
        ).build()
        builder.setSmallIcon(R.drawable.ic_dose)
            .setColor(0xFF1C4F91.toInt())
            .setContentTitle(item.getString("title"))
            .setContentText(item.getString("body"))
            .setCategory(Notification.CATEGORY_REMINDER)
            .setContentIntent(openApp(c))
            .setAutoCancel(true)
        if (texts.has("taken")) {
            builder.addAction(action(TAKEN, "taken")).addAction(action(SNOOZE, "snooze"))
        }
        notifications(c).notify(id, 0, builder.build())
        if (texts.optBoolean("repeat") && count < MAX_REPEATS) again(c, id, day, count + 1)
        if (count == 0) schedule(c, item)
        NextDoseWidget.refresh(c)
    }

    private fun again(c: Context, id: String, day: String, count: Int) =
        setAlarm(c, System.currentTimeMillis() + REPEAT_MS, pending(c, AGAIN, id, day, count))

    fun snooze(c: Context, id: String, day: String) {
        dismiss(c, id)
        again(c, id, day, 1)
    }

    /** Notes a confirmed dose until the app records it. */
    fun taken(c: Context, id: String, day: String) {
        dismiss(c, id)
        val entry = JSONObject().put("id", id).put("day", day).put("at", System.currentTimeMillis())
        val items = JSONArray()
        for (item in items(c)) {
            if (item.getString("id") == id) item.put("notBefore", startOfNextDay(day))
            items.put(item)
        }
        prefs(c).edit().putString("inbox", inbox(c).put(entry).toString())
            .putString("items", items.toString()).commit()
        MainActivity.channel?.invokeMethod("inbox", null)
        NextDoseWidget.refresh(c)
    }

    private fun startOfNextDay(day: String): Long {
        val (y, m, d) = day.split("-").map { it.toInt() }
        return Calendar.getInstance().apply {
            clear()
            set(y, m - 1, d + 1)
        }.timeInMillis
    }

    fun inbox(c: Context) = JSONArray(prefs(c).getString("inbox", "[]"))

    fun clearInbox(c: Context, count: Int) {
        val all = inbox(c)
        val rest = JSONArray()
        for (i in count until all.length()) rest.put(all.get(i))
        prefs(c).edit().putString("inbox", rest.toString()).commit()
    }

    fun openApp(c: Context): PendingIntent = PendingIntent.getActivity(
        c, 0,
        Intent(c, MainActivity::class.java).setAction(Intent.ACTION_MAIN)
            .addCategory(Intent.CATEGORY_LAUNCHER).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        PendingIntent.FLAG_IMMUTABLE
    )
}

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.data?.schemeSpecificPart ?: ""
        val day = intent.getStringExtra("day") ?: ""
        when (intent.action) {
            Reminders.FIRE -> Reminders.fire(context, id, day, 0)
            Reminders.AGAIN -> Reminders.fire(context, id, day, intent.getIntExtra("count", 1))
            Reminders.TAKEN -> Reminders.taken(context, id, day)
            Reminders.SNOOZE -> Reminders.snooze(context, id, day)
            // Restart, app update, clock or permission change: alarms must be set again.
            else -> {
                Reminders.scheduleAll(context)
                NextDoseWidget.refresh(context)
            }
        }
    }
}
