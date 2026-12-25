package com.moseroffgrid.moser_offgrid_mobile

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import androidx.core.app.NotificationCompat

object QuickAlarmNotify {
    const val CHANNEL_ID = "offgrid_quick_alarm"
    const val NOTIFY_ID = 7415
    const val ACTION_FIRE = "com.moseroffgrid.moser_offgrid_mobile.QUICK_ALARM_FIRE"
    private const val PREFS = "offgrid_quick_alarm"
    private const val KEY_TARGET_MS = "target_ms"
    private const val KEY_TITLE = "title"
    private const val KEY_BODY = "body"
    private const val REQ_FIRE = 7415
    private const val REQ_SHOW = 7416

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun schedule(context: Context, targetEpochMs: Long, title: String, body: String): Boolean {
        val delay = targetEpochMs - System.currentTimeMillis()
        if (delay <= 500L) return false
        if (!TravelNotify.notificationsAllowed(context)) return false
        cancel(context, clearDelivered = false)
        prefs(context).edit()
            .putLong(KEY_TARGET_MS, targetEpochMs)
            .putString(KEY_TITLE, title)
            .putString(KEY_BODY, body)
            .apply()
        val armed = arm(context, targetEpochMs)
        if (!armed) {
            prefs(context).edit().clear().apply()
        }
        return armed
    }

    fun cancel(context: Context, clearDelivered: Boolean = true) {
        val alarmManager = context.getSystemService(AlarmManager::class.java)
        alarmManager?.cancel(firePendingIntent(context))
        prefs(context).edit().clear().apply()
        if (clearDelivered) {
            context.getSystemService(NotificationManager::class.java)?.cancel(NOTIFY_ID)
        }
    }

    fun restoreAfterBoot(context: Context) {
        val target = prefs(context).getLong(KEY_TARGET_MS, 0L)
        if (target <= System.currentTimeMillis() + 500L) {
            prefs(context).edit().clear().apply()
            return
        }
        arm(context, target)
    }

    fun show(context: Context) {
        val store = prefs(context)
        val title = store.getString(KEY_TITLE, null) ?: "Off-Grid+ Alarm 2"
        val body = store.getString(KEY_BODY, null) ?: "Quick alarm time reached."
        store.edit().clear().apply()
        if (!TravelNotify.notificationsAllowed(context)) return

        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        if (Build.VERSION.SDK_INT >= 26) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Quick Alarm",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "Quick Alarm 2 phone alert"
                enableVibration(true)
                vibrationPattern = longArrayOf(0, 280, 160, 280)
                setSound(
                    RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION),
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build(),
                )
            }
            manager.createNotificationChannel(channel)
        }
        val launch = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pending = PendingIntent.getActivity(
            context,
            REQ_SHOW,
            launch,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_travel_notify)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setAutoCancel(true)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setDefaults(NotificationCompat.DEFAULT_ALL)
            .setContentIntent(pending)
            .build()
        manager.notify(NOTIFY_ID, notification)
    }

    private fun arm(context: Context, targetEpochMs: Long): Boolean {
        val alarmManager = context.getSystemService(AlarmManager::class.java) ?: return false
        if (Build.VERSION.SDK_INT >= 31 && !alarmManager.canScheduleExactAlarms()) {
            return false
        }
        val show = PendingIntent.getActivity(
            context,
            REQ_SHOW,
            Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return try {
            alarmManager.setAlarmClock(
                AlarmManager.AlarmClockInfo(targetEpochMs, show),
                firePendingIntent(context),
            )
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun firePendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, QuickAlarmReceiver::class.java).setAction(ACTION_FIRE)
        return PendingIntent.getBroadcast(
            context,
            REQ_FIRE,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}

class QuickAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            QuickAlarmNotify.ACTION_FIRE -> QuickAlarmNotify.show(context)
            Intent.ACTION_BOOT_COMPLETED -> QuickAlarmNotify.restoreAfterBoot(context)
        }
    }
}
