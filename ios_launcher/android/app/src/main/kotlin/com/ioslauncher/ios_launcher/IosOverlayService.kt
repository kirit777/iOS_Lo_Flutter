package com.ioslauncher.ios_launcher

import android.app.Service
import android.content.Intent
import android.os.IBinder

// Disabled intentionally: launcher operates natively as the Android Home app without overlay hijacking.
class IosOverlayService : Service() {
    companion object {
        const val EXTRA_CONTROL_CENTER = "controlCenter"
        const val EXTRA_NOTIFICATION_CENTER = "notificationCenter"
        const val EXTRA_DYNAMIC_ISLAND = "dynamicIsland"
        const val EXTRA_LOCK_SCREEN = "lockScreen"
        const val EXTRA_OPEN_SHADE = "openShade"

        @Volatile
        var isRunning: Boolean = false
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        isRunning = false
        stopSelf()
        return START_NOT_STICKY
    }
}
