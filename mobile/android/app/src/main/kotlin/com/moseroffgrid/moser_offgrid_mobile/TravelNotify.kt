package com.moseroffgrid.moser_offgrid_mobile

import android.app.ActivityManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import java.util.TimeZone

object TravelNotify {
    private const val PREFS = "offgrid_travel_notify"
    private const val KEY_ENABLED = "enabled"
    private const val KEY_LANG = "lang"
    private const val KEY_CITY = "city"
    private const val KEY_TZ = "tz"
    private const val KEY_LAST_OFFSET_MS = "last_offset_ms"
    const val CHANNEL_ID = "offgrid_travel_tz"
    private const val NOTIFY_ID = 7414

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun notificationsAllowed(context: Context): Boolean {
        val manager = context.getSystemService(NotificationManager::class.java) ?: return false
        if (!manager.areNotificationsEnabled()) return false
        if (Build.VERSION.SDK_INT >= 33) {
            return context.checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) ==
                android.content.pm.PackageManager.PERMISSION_GRANTED
        }
        return true
    }

    fun saveConfig(context: Context, enabled: Boolean, lang: String) {
        val editor = prefs(context).edit()
            .putBoolean(KEY_ENABLED, enabled)
            .putString(KEY_LANG, lang)
        if (!enabled) {
            editor.remove(KEY_LAST_OFFSET_MS)
        }
        editor.apply()
        if (!enabled) {
            context.getSystemService(NotificationManager::class.java)?.cancel(NOTIFY_ID)
        }
    }

    fun saveCity(context: Context, name: String, tz: String) {
        if (name.isEmpty() || tz.isEmpty()) return
        prefs(context).edit()
            .putString(KEY_CITY, name)
            .putString(KEY_TZ, tz)
            .apply()
    }

    fun checkAndNotify(context: Context, zoneId: String?) {
        val store = prefs(context)
        if (!store.getBoolean(KEY_ENABLED, false)) return
        if (isAppInForeground(context)) return
        if (!notificationsAllowed(context)) return

        val city = store.getString(KEY_CITY, null) ?: return
        val watchTzId = store.getString(KEY_TZ, null) ?: return
        val watchTz = TimeZone.getTimeZone(watchTzId)
        if (watchTz.id == "GMT" && watchTzId != "GMT" && watchTzId != "UTC" && watchTzId != "Etc/UTC") {
            return
        }

        val now = System.currentTimeMillis()
        val deviceTz = if (!zoneId.isNullOrEmpty()) TimeZone.getTimeZone(zoneId) else TimeZone.getDefault()
        val deviceOffset = deviceTz.getOffset(now)
        val watchOffset = watchTz.getOffset(now)
        if (deviceOffset == watchOffset) return
        if (store.contains(KEY_LAST_OFFSET_MS) && store.getInt(KEY_LAST_OFFSET_MS, Int.MIN_VALUE) == deviceOffset) {
            return
        }
        store.edit().putInt(KEY_LAST_OFFSET_MS, deviceOffset).apply()

        val lang = (store.getString(KEY_LANG, "en") ?: "en").lowercase()
        val offsetLabel = formatOffset(deviceOffset)
        val (title, body) = copyFor(lang, city, offsetLabel)
        show(context, title, body)
    }

    private fun isAppInForeground(context: Context): Boolean {
        val manager = context.getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager ?: return false
        val pkg = context.packageName
        return manager.runningAppProcesses?.any {
            it.processName == pkg &&
                it.importance == ActivityManager.RunningAppProcessInfo.IMPORTANCE_FOREGROUND
        } == true
    }

    private fun formatOffset(offsetMs: Int): String {
        val sign = if (offsetMs < 0) "-" else "+"
        val absMin = kotlin.math.abs(offsetMs) / 60000
        val hours = absMin / 60
        val minutes = absMin % 60
        return if (minutes == 0) "UTC$sign$hours" else "UTC$sign$hours:${minutes.toString().padStart(2, '0')}"
    }

    private fun copyFor(lang: String, city: String, offset: String): Pair<String, String> {
        return when (lang) {
            "ja" -> "Off-Grid+ · タイムゾーン変更を検知" to
                "現在地（$offset）に合わせて時計のホーム都市（$city）を切り替えますか？"
            "fr" -> "Off-Grid+ · Fuseau horaire détecté" to
                "Mettre à jour la ville d’origine ($city) vers $offset ?"
            "de" -> "Off-Grid+ · Zeitzone erkannt" to
                "Heimatstadt ($city) auf $offset umstellen?"
            "it" -> "Off-Grid+ · Fuso orario rilevato" to
                "Aggiornare la città Home ($city) a $offset?"
            "es" -> "Off-Grid+ · Zona horaria detectada" to
                "¿Cambiar la ciudad local ($city) a $offset?"
            else -> "Off-Grid+ · Travel Detected" to
                "Switch watch Home City ($city) to $offset?"
        }
    }

    private fun show(context: Context, title: String, body: String) {
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        if (Build.VERSION.SDK_INT >= 26) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Timezone Change Alert",
                NotificationManager.IMPORTANCE_DEFAULT,
            )
            manager.createNotificationChannel(channel)
        }
        val launch = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pending = PendingIntent.getActivity(
            context,
            0,
            launch,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_travel_notify)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setAutoCancel(true)
            .setContentIntent(pending)
            .build()
        manager.notify(NOTIFY_ID, notification)
    }
}

class TravelTimezoneReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_TIMEZONE_CHANGED) return
        val zoneId = intent.getStringExtra("time-zone")
        TravelNotify.checkAndNotify(context, zoneId)
    }
}
