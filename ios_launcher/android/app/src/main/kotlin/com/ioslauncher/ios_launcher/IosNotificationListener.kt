package com.ioslauncher.ios_launcher

import android.app.Notification
import android.app.PendingIntent
import android.content.pm.PackageManager
import android.os.Build
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import java.util.concurrent.CopyOnWriteArrayList

typealias NotifPayload = HashMap<String, Any>

class IosNotificationListener : NotificationListenerService() {

    companion object {
        @Volatile
        var instance: IosNotificationListener? = null

        private val cachedNotifications = CopyOnWriteArrayList<NotifPayload>()
        private val pendingIntents = HashMap<String, PendingIntent>()
        private val listeners = CopyOnWriteArrayList<() -> Unit>()

        fun addUpdateListener(cb: () -> Unit) {
            if (!listeners.contains(cb)) listeners.add(cb)
        }

        fun removeUpdateListener(cb: () -> Unit) {
            listeners.remove(cb)
        }

        fun getSnapshot(): List<NotifPayload> {
            return ArrayList(cachedNotifications)
        }

        fun getBadgeCounts(): HashMap<String, Int> {
            val counts = HashMap<String, Int>()
            for (item in cachedNotifications) {
                val pkg = item["packageName"] as? String ?: continue
                counts[pkg] = (counts[pkg] ?: 0) + 1
            }
            return counts
        }

        fun openNotificationByKey(key: String): Boolean {
            val pi = synchronized(pendingIntents) { pendingIntents[key] } ?: return false
            return try {
                pi.send()
                true
            } catch (_: Exception) {
                false
            }
        }

        fun dismissByKey(key: String) {
            try {
                instance?.cancelNotification(key)
            } catch (_: Exception) {}
        }

        fun dismissAll() {
            try {
                instance?.cancelAllNotifications()
            } catch (_: Exception) {}
        }

        private fun notifyAllListeners() {
            for (cb in listeners) {
                try {
                    cb()
                } catch (_: Exception) {}
            }
        }
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        instance = this
        refreshFromSystem()
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        if (instance == this) instance = null
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        refreshFromSystem()
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        refreshFromSystem()
    }

    fun refreshFromSystem() {
        try {
            val active = activeNotifications ?: emptyArray()
            val pm = packageManager
            val nextList = ArrayList<NotifPayload>()
            val nextIntents = HashMap<String, PendingIntent>()

            for (sbn in active) {
                if (sbn.packageName == packageName) continue
                val notif = sbn.notification ?: continue
                val flags = notif.flags
                val isGroupSummary = (flags and Notification.FLAG_GROUP_SUMMARY) != 0
                if (isGroupSummary) continue

                val extras = notif.extras
                val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim().orEmpty()
                val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim()
                    ?: extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()?.trim().orEmpty()

                if (title.isEmpty() && text.isEmpty()) continue

                val appName = try {
                    val ai = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        pm.getApplicationInfo(sbn.packageName, PackageManager.ApplicationInfoFlags.of(0))
                    } else {
                        @Suppress("DEPRECATION")
                        pm.getApplicationInfo(sbn.packageName, 0)
                    }
                    pm.getApplicationLabel(ai).toString()
                } catch (_: Exception) {
                    sbn.packageName
                }

                val map = NotifPayload()
                map["key"] = sbn.key
                map["packageName"] = sbn.packageName
                map["appName"] = appName
                map["title"] = if (title.isNotEmpty()) title else appName
                map["text"] = text
                map["timestamp"] = sbn.postTime
                map["isClearable"] = sbn.isClearable
                nextList.add(map)

                notif.contentIntent?.let { pi ->
                    nextIntents[sbn.key] = pi
                }
            }

            nextList.sortByDescending { (it["timestamp"] as? Long) ?: 0L }

            cachedNotifications.clear()
            cachedNotifications.addAll(nextList)
            synchronized(pendingIntents) {
                pendingIntents.clear()
                pendingIntents.putAll(nextIntents)
            }
            notifyAllListeners()
        } catch (_: Exception) {}
    }
}
