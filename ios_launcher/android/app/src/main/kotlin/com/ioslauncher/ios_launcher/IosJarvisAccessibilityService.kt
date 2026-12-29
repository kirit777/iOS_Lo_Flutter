package com.ioslauncher.ios_launcher

import android.accessibilityservice.AccessibilityService
import android.os.Build
import android.view.accessibility.AccessibilityEvent

class IosJarvisAccessibilityService : AccessibilityService() {

    companion object {
        @Volatile
        var instance: IosJarvisAccessibilityService? = null

        fun isConnected(): Boolean = instance != null

        fun performAction(action: String): Boolean {
            val svc = instance ?: return false
            return when (action) {
                "lock" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                        svc.performGlobalAction(GLOBAL_ACTION_LOCK_SCREEN)
                    } else {
                        false
                    }
                }
                "screenshot" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                        svc.performGlobalAction(GLOBAL_ACTION_TAKE_SCREENSHOT)
                    } else {
                        false
                    }
                }
                "home" -> svc.performGlobalAction(GLOBAL_ACTION_HOME)
                "back" -> svc.performGlobalAction(GLOBAL_ACTION_BACK)
                "recents" -> svc.performGlobalAction(GLOBAL_ACTION_RECENTS)
                "notifications" -> svc.performGlobalAction(GLOBAL_ACTION_NOTIFICATIONS)
                "quick_settings" -> svc.performGlobalAction(GLOBAL_ACTION_QUICK_SETTINGS)
                else -> false
            }
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        // Used strictly for on-demand voice-triggered global system actions.
    }

    override fun onInterrupt() {}

    override fun onDestroy() {
        if (instance == this) instance = null
        super.onDestroy()
    }
}
