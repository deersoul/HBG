package com.deershop.hbg

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import com.google.firebase.FirebaseApp
import com.google.firebase.messaging.FirebaseMessaging
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage

internal class Letters(private val context: Context) {
    companion object {
        const val TOPIC = "hbg_haebom_letters"
        private const val DAILY_ID = 8610
        private const val PREVIEW_ID = 8611
        private val lock = Any()
    }

    private val prefs = context.getSharedPreferences("haebom_letters", Context.MODE_PRIVATE)
    private val manager = context.getSystemService(NotificationManager::class.java)
    private val configured get() = FirebaseApp.getApps(context).isNotEmpty()
    private val enabled get() = prefs.getBoolean("enabled", true)
    var permissionRequested: Boolean
        get() = prefs.getBoolean("permissionRequested", false)
        set(value) { prefs.edit().putBoolean("permissionRequested", value).apply() }

    init {
        if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(
                NotificationChannel(TOPIC, "해봄이의 편지", NotificationManager.IMPORTANCE_DEFAULT)
            )
        }
    }

    val allowed: Boolean get() = manager.areNotificationsEnabled() &&
        (Build.VERSION.SDK_INT < 33 || context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED) &&
        (Build.VERSION.SDK_INT < 26 || manager.getNotificationChannel(TOPIC)?.importance != NotificationManager.IMPORTANCE_NONE)

    fun status() = mapOf("configured" to configured, "enabled" to enabled, "allowed" to allowed)

    fun subscribeAgain() {
        if (configured && enabled && allowed) {
            val fcm = FirebaseMessaging.getInstance()
            if (!fcm.isAutoInitEnabled) fcm.isAutoInitEnabled = true
            fcm.subscribeToTopic(TOPIC)
        }
    }

    fun setEnabled(value: Boolean) = synchronized(lock) {
        if (!configured || (value && !allowed)) return@synchronized
        prefs.edit().putBoolean("enabled", value).apply()
        val fcm = FirebaseMessaging.getInstance()
        fcm.isAutoInitEnabled = value
        if (value) {
            subscribeAgain()
        } else {
            manager.cancel(DAILY_ID)
            fcm.unsubscribeFromTopic(TOPIC)
        }
    }

    fun receive(message: RemoteMessage) = synchronized(lock) {
        if (!configured || !enabled || !allowed || message.from != "/topics/$TOPIC") return@synchronized
        val data = message.data
        if (data["kind"] != TOPIC) return@synchronized
        val body = data["body"] ?: return@synchronized
        val expires = data["expiresAt"]?.toLongOrNull() ?: return@synchronized
        val now = System.currentTimeMillis()
        if (expires <= now || expires > now + 4 * 3600000L ||
            expires <= prefs.getLong("lastExpiry", 0)) return@synchronized
        if (post(body, DAILY_ID)) {
            // Preserve the delivered wording even when the server's copy changes.
            val key = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).apply {
                timeZone = java.util.TimeZone.getTimeZone("Asia/Seoul")
            }.format(java.util.Date(now))
            val edit = prefs.edit().putLong("lastExpiry", expires).putString("mail:$key", body)
            prefs.all.keys.filter { it.startsWith("mail:") }.sortedDescending()
                .drop(365).forEach { edit.remove(it) }
            edit.apply()
        }
    }

    fun received() = prefs.all.filterKeys { it.startsWith("mail:") }
        .mapKeys { it.key.removePrefix("mail:") }

    fun preview(text: String) = post(text, PREVIEW_ID)

    private fun post(text: String, id: Int): Boolean {
        if (!allowed || text.isBlank() || text.length > 180) return false
        val launch = Intent.makeMainActivity(ComponentName(context, MainActivity::class.java))
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        val open = PendingIntent.getActivity(
            context, id, launch, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        @Suppress("DEPRECATION")
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, TOPIC)
            else Notification.Builder(context)
        val notification = builder
            .setSmallIcon(R.drawable.ic_letter)
            .setColor(0xff056849.toInt())
            .setContentTitle("해봄이의 편지")
            .setContentText(text)
            .setStyle(Notification.BigTextStyle().bigText(text))
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        return try {
            manager.notify(id, notification)
            true
        } catch (_: SecurityException) {
            false
        }
    }
}

class LetterService : FirebaseMessagingService() {
    override fun onMessageReceived(message: RemoteMessage) {
        Letters(this).receive(message)
    }

    override fun onNewToken(token: String) {
        Letters(this).subscribeAgain()
    }
}
