package com.ioslauncher.ios_launcher

import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.media.AudioManager
import android.media.MediaMetadata
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.media.session.PlaybackState
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.KeyEvent
import java.io.ByteArrayOutputStream
import java.util.concurrent.CopyOnWriteArrayList

typealias MediaMap = HashMap<String, Any>

class IosMediaSessionBridge(private val context: Context) {

    companion object {
        @Volatile
        private var sharedInstance: IosMediaSessionBridge? = null

        fun get(context: Context): IosMediaSessionBridge {
            return sharedInstance ?: synchronized(this) {
                sharedInstance ?: IosMediaSessionBridge(context.applicationContext).also {
                    sharedInstance = it
                }
            }
        }
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val listeners = CopyOnWriteArrayList<(MediaMap) -> Unit>()
    private var mediaSessionManager: MediaSessionManager? = null
    private var trackedController: MediaController? = null
    private var sessionsRegistered = false
    private var lastArtworkBytes: ByteArray = ByteArray(0)
    private var lastTrackSig: String = ""

    private val controllerCallback = object : MediaController.Callback() {
        override fun onMetadataChanged(metadata: MediaMetadata?) {
            emitCurrentState()
        }

        override fun onPlaybackStateChanged(state: PlaybackState?) {
            emitCurrentState()
        }

        override fun onSessionDestroyed() {
            refreshActiveSession()
        }
    }

    private val activeSessionsListener =
        MediaSessionManager.OnActiveSessionsChangedListener { controllers ->
            attachBestController(controllers ?: emptyList())
        }

    fun addListener(cb: (MediaMap) -> Unit) {
        if (!listeners.contains(cb)) listeners.add(cb)
        start()
        cb(buildStateSnapshot())
    }

    fun removeListener(cb: (MediaMap) -> Unit) {
        listeners.remove(cb)
    }

    fun start() {
        if (mediaSessionManager == null) {
            mediaSessionManager =
                context.getSystemService(Context.MEDIA_SESSION_SERVICE) as? MediaSessionManager
        }
        val msm = mediaSessionManager ?: return
        val comp = ComponentName(context, IosNotificationListener::class.java)
        try {
            if (!sessionsRegistered) {
                msm.addOnActiveSessionsChangedListener(activeSessionsListener, comp, mainHandler)
                sessionsRegistered = true
            }
            val list = msm.getActiveSessions(comp)
            attachBestController(list)
        } catch (_: SecurityException) {
            // Notification Access not granted yet
        } catch (_: Exception) {}
    }

    fun refreshActiveSession() {
        val msm = mediaSessionManager
            ?: (context.getSystemService(Context.MEDIA_SESSION_SERVICE) as? MediaSessionManager)
            ?: return
        val comp = ComponentName(context, IosNotificationListener::class.java)
        try {
            attachBestController(msm.getActiveSessions(comp))
        } catch (_: Exception) {
            emitCurrentState()
        }
    }

    private fun attachBestController(controllers: List<MediaController>) {
        val best = controllers.firstOrNull { c ->
            c.playbackState?.state == PlaybackState.STATE_PLAYING
        } ?: controllers.firstOrNull { c ->
            val title = c.metadata?.getString(MediaMetadata.METADATA_KEY_TITLE)
            !title.isNullOrBlank()
        } ?: controllers.firstOrNull()

        if (trackedController?.sessionToken != best?.sessionToken) {
            try {
                trackedController?.unregisterCallback(controllerCallback)
            } catch (_: Exception) {}
            trackedController = best
            try {
                trackedController?.registerCallback(controllerCallback, mainHandler)
            } catch (_: Exception) {}
        }
        emitCurrentState()
    }

    fun buildStateSnapshot(): MediaMap {
        val map = MediaMap()
        val ctrl = trackedController
        val meta = ctrl?.metadata
        val pb = ctrl?.playbackState

        val title = meta?.getString(MediaMetadata.METADATA_KEY_TITLE)?.trim()
            ?: meta?.getString(MediaMetadata.METADATA_KEY_DISPLAY_TITLE)?.trim()
            ?: ""
        val artist = meta?.getString(MediaMetadata.METADATA_KEY_ARTIST)?.trim()
            ?: meta?.getString(MediaMetadata.METADATA_KEY_ALBUM_ARTIST)?.trim()
            ?: meta?.getString(MediaMetadata.METADATA_KEY_DISPLAY_SUBTITLE)?.trim()
            ?: ""
        val pkg = ctrl?.packageName.orEmpty()
        val appName = resolveAppLabel(pkg)
        val isPlaying = pb?.state == PlaybackState.STATE_PLAYING
        val durationMs = meta?.getLong(MediaMetadata.METADATA_KEY_DURATION) ?: 0L
        val positionMs = pb?.position ?: 0L
        val hasActive = ctrl != null && (title.isNotEmpty() || isPlaying)

        val sig = "$pkg|$title|$artist"
        if (sig != lastTrackSig) {
            lastTrackSig = sig
            val bmp = meta?.getBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART)
                ?: meta?.getBitmap(MediaMetadata.METADATA_KEY_ART)
                ?: meta?.getBitmap(MediaMetadata.METADATA_KEY_DISPLAY_ICON)
            lastArtworkBytes = if (bmp != null) bitmapToBytes(bmp) else ByteArray(0)
        }

        map["hasActive"] = hasActive
        map["isPlaying"] = isPlaying
        map["title"] = title
        map["artist"] = if (artist.isNotEmpty()) artist else appName
        map["packageName"] = pkg
        map["appName"] = appName
        map["durationMs"] = durationMs
        map["positionMs"] = positionMs
        map["artwork"] = lastArtworkBytes
        return map
    }

    private fun resolveAppLabel(pkg: String): String {
        if (pkg.isEmpty()) return ""
        return try {
            val pm = context.packageManager
            val ai = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getApplicationInfo(pkg, PackageManager.ApplicationInfoFlags.of(0))
            } else {
                @Suppress("DEPRECATION")
                pm.getApplicationInfo(pkg, 0)
            }
            pm.getApplicationLabel(ai).toString()
        } catch (_: Exception) {
            pkg
        }
    }

    private fun bitmapToBytes(source: Bitmap): ByteArray {
        return try {
            val scaled = Bitmap.createScaledBitmap(source, 160, 160, true)
            val stream = ByteArrayOutputStream()
            scaled.compress(Bitmap.CompressFormat.PNG, 88, stream)
            if (scaled != source) scaled.recycle()
            stream.toByteArray()
        } catch (_: Exception) {
            ByteArray(0)
        }
    }

    private fun emitCurrentState() {
        val snap = buildStateSnapshot()
        mainHandler.post {
            for (cb in listeners) {
                try {
                    cb(snap)
                } catch (_: Exception) {}
            }
        }
    }

    fun playPause(): Boolean {
        val ctrl = trackedController
        if (ctrl != null) {
            return try {
                val state = ctrl.playbackState?.state
                if (state == PlaybackState.STATE_PLAYING) {
                    ctrl.transportControls.pause()
                } else {
                    ctrl.transportControls.play()
                }
                mainHandler.postDelayed({ emitCurrentState() }, 180)
                true
            } catch (_: Exception) {
                fallbackMediaKey(KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE)
            }
        }
        return fallbackMediaKey(KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE)
    }

    fun next(): Boolean {
        val ctrl = trackedController
        if (ctrl != null) {
            return try {
                ctrl.transportControls.skipToNext()
                mainHandler.postDelayed({ emitCurrentState() }, 220)
                true
            } catch (_: Exception) {
                fallbackMediaKey(KeyEvent.KEYCODE_MEDIA_NEXT)
            }
        }
        return fallbackMediaKey(KeyEvent.KEYCODE_MEDIA_NEXT)
    }

    fun previous(): Boolean {
        val ctrl = trackedController
        if (ctrl != null) {
            return try {
                ctrl.transportControls.skipToPrevious()
                mainHandler.postDelayed({ emitCurrentState() }, 220)
                true
            } catch (_: Exception) {
                fallbackMediaKey(KeyEvent.KEYCODE_MEDIA_PREVIOUS)
            }
        }
        return fallbackMediaKey(KeyEvent.KEYCODE_MEDIA_PREVIOUS)
    }

    fun openActiveMediaApp(): Boolean {
        val pkg = trackedController?.packageName ?: return false
        return try {
            val intent = context.packageManager.getLaunchIntentForPackage(pkg) ?: return false
            intent.addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun fallbackMediaKey(keyCode: Int): Boolean {
        return try {
            val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            audio.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_DOWN, keyCode))
            audio.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_UP, keyCode))
            true
        } catch (_: Exception) {
            false
        }
    }
}
