package com.ioslauncher.ios_launcher

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import androidx.core.content.ContextCompat
import java.util.Locale

typealias VoiceEventMap = HashMap<String, Any>

class IosVoiceEngine(
    private val context: Context,
    private val onEvent: (VoiceEventMap) -> Unit
) {
    enum class Mode { IDLE, STANDBY_WAKE, ACTIVE_COMMAND }

    private val mainHandler = Handler(Looper.getMainLooper())
    private var recognizer: SpeechRecognizer? = null
    private var tts: TextToSpeech? = null
    private var ttsReady = false

    private var mode: Mode = Mode.IDLE
    private var wakeWord: String = "siri"
    private var alwaysListen: Boolean = false
    private var speechRate: Float = 1.04f
    private var speechPitch: Float = 1.0f
    private var isSpeaking: Boolean = false
    private var isListening: Boolean = false
    private var listenAfterSpeak: Boolean = false
    private var handledInPartial: Boolean = false
    private var pendingSpeakText: String? = null
    private var mutedBeep: Boolean = false

    private val restartRunnable = Runnable {
        if (!isSpeaking && mode != Mode.IDLE) {
            beginRecognitionInternal()
        }
    }

    private val restoreBeepRunnable = Runnable {
        restoreSystemBeep()
    }

    init {
        mainHandler.post { initTts() }
    }

    private fun initTts() {
        try {
            tts = TextToSpeech(context.applicationContext) { status ->
                if (status == TextToSpeech.SUCCESS) {
                    ttsReady = true
                    tts?.language = Locale.getDefault()
                    tts?.setSpeechRate(speechRate)
                    tts?.setPitch(speechPitch)
                    tts?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                        override fun onStart(utteranceId: String?) {
                            mainHandler.post {
                                isSpeaking = true
                                emitState("speaking")
                            }
                        }

                        override fun onDone(utteranceId: String?) {
                            mainHandler.post {
                                isSpeaking = false
                                val shouldFollowUp = listenAfterSpeak
                                listenAfterSpeak = false
                                if (shouldFollowUp) {
                                    startActiveCommand()
                                } else if (alwaysListen) {
                                    enterStandbyWake()
                                } else {
                                    mode = Mode.IDLE
                                    destroyRecognizerInternal()
                                    emitState("idle")
                                }
                            }
                        }

                        @Deprecated("Deprecated in Java")
                        override fun onError(utteranceId: String?) {
                            mainHandler.post {
                                isSpeaking = false
                                listenAfterSpeak = false
                                if (alwaysListen) {
                                    enterStandbyWake()
                                } else {
                                    mode = Mode.IDLE
                                    destroyRecognizerInternal()
                                    emitState("idle")
                                }
                            }
                        }
                    })
                    val queued = pendingSpeakText
                    if (queued != null) {
                        pendingSpeakText = null
                        speak(queued, listenAfterSpeak)
                    }
                }
            }
        } catch (_: Exception) {}
    }

    fun configure(
        wakeWord: String,
        alwaysListen: Boolean,
        speechRate: Float,
        pitch: Float
    ) {
        mainHandler.post {
            this.wakeWord = wakeWord.trim().lowercase().ifEmpty { "siri" }
            this.alwaysListen = alwaysListen
            this.speechRate = speechRate.coerceIn(0.6f, 1.8f)
            this.speechPitch = pitch.coerceIn(0.6f, 1.6f)
            if (ttsReady) {
                tts?.setSpeechRate(this.speechRate)
                tts?.setPitch(this.speechPitch)
            }
            if (!this.alwaysListen) {
                if (mode == Mode.STANDBY_WAKE) {
                    mode = Mode.IDLE
                    mainHandler.removeCallbacks(restartRunnable)
                    destroyRecognizerInternal()
                    emitState("idle")
                }
            } else if (mode == Mode.IDLE && !isSpeaking && hasMicPermission()) {
                enterStandbyWake()
            }
        }
    }

    fun enterStandbyWake() {
        mainHandler.post {
            if (!hasMicPermission() || !alwaysListen) {
                mode = Mode.IDLE
                destroyRecognizerInternal()
                emitState("idle")
                return@post
            }
            if (isSpeaking) return@post
            mode = Mode.STANDBY_WAKE
            emitState("standby")
            scheduleRecognition(900)
        }
    }

    fun startActiveCommand() {
        mainHandler.post {
            if (!hasMicPermission()) {
                emitError("Microphone permission is required for voice commands.")
                return@post
            }
            stopSpeakingInternal()
            mode = Mode.ACTIVE_COMMAND
            emitState("listening")
            scheduleRecognition(80)
        }
    }

    fun stopAllListening() {
        mainHandler.post {
            mainHandler.removeCallbacks(restartRunnable)
            listenAfterSpeak = false
            restoreSystemBeep()
            if (alwaysListen && !isSpeaking && hasMicPermission()) {
                mode = Mode.STANDBY_WAKE
                cancelRecognizerInternal()
                emitState("standby")
                scheduleRecognition(1200)
            } else {
                mode = Mode.IDLE
                destroyRecognizerInternal()
                emitState("idle")
            }
        }
    }

    fun pauseForBackground() {
        mainHandler.post {
            mainHandler.removeCallbacks(restartRunnable)
            restoreSystemBeep()
            destroyRecognizerInternal()
        }
    }

    fun resumeFromBackground() {
        mainHandler.post {
            if (alwaysListen && !isSpeaking && mode != Mode.ACTIVE_COMMAND && hasMicPermission()) {
                enterStandbyWake()
            }
        }
    }

    fun speak(text: String, listenAfter: Boolean) {
        mainHandler.post {
            val clean = text.trim()
            if (clean.isEmpty()) return@post
            mainHandler.removeCallbacks(restartRunnable)
            cancelRecognizerInternal()
            restoreSystemBeep()
            listenAfterSpeak = listenAfter
            if (!ttsReady) {
                pendingSpeakText = clean
                return@post
            }
            isSpeaking = true
            emitState("speaking")
            val params = Bundle()
            tts?.speak(clean, TextToSpeech.QUEUE_FLUSH, params, "jarvis_${System.currentTimeMillis()}")
        }
    }

    fun stopSpeaking() {
        mainHandler.post {
            stopSpeakingInternal()
            if (alwaysListen && hasMicPermission()) {
                enterStandbyWake()
            } else {
                mode = Mode.IDLE
                destroyRecognizerInternal()
                emitState("idle")
            }
        }
    }

    private fun stopSpeakingInternal() {
        listenAfterSpeak = false
        isSpeaking = false
        try {
            tts?.stop()
        } catch (_: Exception) {}
    }

    fun destroy() {
        mainHandler.post {
            mainHandler.removeCallbacksAndMessages(null)
            restoreSystemBeep()
            destroyRecognizerInternal()
            try {
                tts?.stop()
                tts?.shutdown()
            } catch (_: Exception) {}
            tts = null
        }
    }

    private fun hasMicPermission(): Boolean {
        return ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.RECORD_AUDIO
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun suppressSystemBeepBriefly() {
        if (mutedBeep) return
        try {
            val audio = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                audio.adjustStreamVolume(AudioManager.STREAM_NOTIFICATION, AudioManager.ADJUST_MUTE, 0)
                audio.adjustStreamVolume(AudioManager.STREAM_SYSTEM, AudioManager.ADJUST_MUTE, 0)
                mutedBeep = true
                mainHandler.removeCallbacks(restoreBeepRunnable)
                mainHandler.postDelayed(restoreBeepRunnable, 450)
            }
        } catch (_: Exception) {}
    }

    private fun restoreSystemBeep() {
        if (!mutedBeep) return
        try {
            val audio = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            if (audio != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                audio.adjustStreamVolume(AudioManager.STREAM_NOTIFICATION, AudioManager.ADJUST_UNMUTE, 0)
                audio.adjustStreamVolume(AudioManager.STREAM_SYSTEM, AudioManager.ADJUST_UNMUTE, 0)
            }
        } catch (_: Exception) {}
        mutedBeep = false
    }

    private fun scheduleRecognition(delayMs: Long) {
        mainHandler.removeCallbacks(restartRunnable)
        mainHandler.postDelayed(restartRunnable, delayMs)
    }

    private fun cancelRecognizerInternal() {
        isListening = false
        try {
            recognizer?.stopListening()
            recognizer?.cancel()
        } catch (_: Exception) {}
    }

    private fun destroyRecognizerInternal() {
        cancelRecognizerInternal()
        try {
            recognizer?.destroy()
        } catch (_: Exception) {}
        recognizer = null
    }

    private fun ensureRecognizer(): SpeechRecognizer? {
        if (!SpeechRecognizer.isRecognitionAvailable(context)) {
            emitError("Speech recognition service not available on this device.")
            return null
        }
        if (recognizer == null) {
            recognizer = SpeechRecognizer.createSpeechRecognizer(context.applicationContext)
            recognizer?.setRecognitionListener(recognitionListener)
        }
        return recognizer
    }

    private fun beginRecognitionInternal() {
        if (!hasMicPermission() || isSpeaking || mode == Mode.IDLE) return
        val rec = ensureRecognizer() ?: return
        cancelRecognizerInternal()
        handledInPartial = false

        if (mode == Mode.STANDBY_WAKE) {
            suppressSystemBeepBriefly()
        }

        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(
                RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                RecognizerIntent.LANGUAGE_MODEL_FREE_FORM
            )
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, Locale.getDefault())
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
            putExtra(
                RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS,
                if (mode == Mode.ACTIVE_COMMAND) 1800L else 1400L
            )
            putExtra(
                RecognizerIntent.EXTRA_SPEECH_INPUT_POSSIBLY_COMPLETE_SILENCE_LENGTH_MILLIS,
                if (mode == Mode.ACTIVE_COMMAND) 1500L else 1100L
            )
        }

        try {
            isListening = true
            rec.startListening(intent)
        } catch (_: Exception) {
            isListening = false
            destroyRecognizerInternal()
            if (mode == Mode.STANDBY_WAKE && alwaysListen) {
                scheduleRecognition(3000)
            }
        }
    }

    private fun matchWakeWord(spokenRaw: String): Pair<Boolean, String> {
        val lower = spokenRaw.trim().lowercase()
        if (lower.isEmpty()) return Pair(false, "")

        val candidates = ArrayList<String>()
        candidates.add("hey $wakeWord")
        candidates.add("ok $wakeWord")
        candidates.add("okay $wakeWord")
        candidates.add("hi $wakeWord")
        candidates.add("hello $wakeWord")
        candidates.add(wakeWord)

        if (wakeWord == "siri") {
            candidates.addAll(listOf("hey series", "series", "seeri", "shiri", "siree"))
        } else if (wakeWord == "jarvis") {
            candidates.addAll(listOf("hey jarvis", "jarvish", "jervis", "jarves"))
        }

        for (phrase in candidates) {
            val idx = lower.indexOf(phrase)
            if (idx != -1) {
                val after = lower.substring(idx + phrase.length)
                    .trim()
                    .trimStart(',', '.', '!', '?')
                    .trim()
                return Pair(true, after)
            }
        }
        return Pair(false, "")
    }

    private val recognitionListener = object : RecognitionListener {
        override fun onReadyForSpeech(params: Bundle?) {
            if (mode == Mode.ACTIVE_COMMAND) emitState("listening")
        }

        override fun onBeginningOfSpeech() {}

        override fun onRmsChanged(rmsdB: Float) {
            if (mode == Mode.ACTIVE_COMMAND) {
                val normalized = ((rmsdB + 2f) / 12f).coerceIn(0f, 1f)
                val ev = VoiceEventMap()
                ev["type"] = "rms"
                ev["value"] = normalized.toDouble()
                onEvent(ev)
            }
        }

        override fun onBufferReceived(buffer: ByteArray?) {}

        override fun onEndOfSpeech() {
            isListening = false
        }

        override fun onError(error: Int) {
            isListening = false
            if (isSpeaking) return

            if (mode == Mode.STANDBY_WAKE && alwaysListen) {
                val delay = when (error) {
                    SpeechRecognizer.ERROR_RECOGNIZER_BUSY,
                    SpeechRecognizer.ERROR_CLIENT,
                    SpeechRecognizer.ERROR_AUDIO -> {
                        destroyRecognizerInternal()
                        3500L
                    }
                    else -> 2200L
                }
                scheduleRecognition(delay)
            } else if (mode == Mode.ACTIVE_COMMAND) {
                if (error == SpeechRecognizer.ERROR_NO_MATCH ||
                    error == SpeechRecognizer.ERROR_SPEECH_TIMEOUT
                ) {
                    emitEvent("timeout", "")
                } else {
                    emitError("Didn't catch that. Tap the orb to try again.")
                }
                if (alwaysListen) {
                    enterStandbyWake()
                } else {
                    mode = Mode.IDLE
                    destroyRecognizerInternal()
                    emitState("idle")
                }
            }
        }

        override fun onResults(results: Bundle?) {
            isListening = false
            if (handledInPartial) return
            val matches = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
            val best = matches?.firstOrNull()?.trim().orEmpty()

            if (mode == Mode.STANDBY_WAKE) {
                val (matched, inlineCmd) = matchWakeWord(best)
                if (matched) {
                    if (inlineCmd.isNotEmpty()) {
                        mode = Mode.ACTIVE_COMMAND
                        emitEvent("wake_with_command", inlineCmd)
                    } else {
                        emitEvent("wake", wakeWord)
                        startActiveCommand()
                    }
                } else if (alwaysListen) {
                    scheduleRecognition(1600)
                } else {
                    mode = Mode.IDLE
                    destroyRecognizerInternal()
                }
            } else if (mode == Mode.ACTIVE_COMMAND) {
                if (best.isNotEmpty()) {
                    emitEvent("command", best)
                } else {
                    emitEvent("timeout", "")
                }
                if (!alwaysListen) {
                    mode = Mode.IDLE
                    destroyRecognizerInternal()
                } else {
                    mode = Mode.STANDBY_WAKE
                }
            }
        }

        override fun onPartialResults(partialResults: Bundle?) {
            val matches = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
            val partial = matches?.firstOrNull()?.trim().orEmpty()
            if (partial.isEmpty()) return

            if (mode == Mode.ACTIVE_COMMAND) {
                emitEvent("partial", partial)
            } else if (mode == Mode.STANDBY_WAKE && alwaysListen && !handledInPartial) {
                val (matched, inlineCmd) = matchWakeWord(partial)
                if (matched && inlineCmd.isEmpty()) {
                    handledInPartial = true
                    cancelRecognizerInternal()
                    emitEvent("wake", wakeWord)
                    startActiveCommand()
                }
            }
        }

        override fun onEvent(eventType: Int, params: Bundle?) {}
    }

    private fun emitState(state: String) {
        val ev = VoiceEventMap()
        ev["type"] = "state"
        ev["value"] = state
        onEvent(ev)
    }

    private fun emitEvent(type: String, text: String) {
        val ev = VoiceEventMap()
        ev["type"] = type
        ev["text"] = text
        onEvent(ev)
    }

    private fun emitError(message: String) {
        val ev = VoiceEventMap()
        ev["type"] = "error"
        ev["text"] = message
        onEvent(ev)
    }
}
