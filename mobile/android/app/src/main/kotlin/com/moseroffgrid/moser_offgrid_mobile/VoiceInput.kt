package com.moseroffgrid.moser_offgrid_mobile

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.MethodChannel

class VoiceInput(
    private val activity: Activity,
    private val channel: MethodChannel,
) : RecognitionListener {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var recognizer: SpeechRecognizer? = null
    private var pendingResult: MethodChannel.Result? = null
    private var pendingLocale: String = "ja-JP"
    private var latestTranscript: String = ""
    private var lastLevelAtMs: Long = 0
    private var usingOnDevice = false
    private var fallbackTried = false
    private val silenceTimeout = Runnable { finishListening() }

    fun hasMicPermission(): Boolean {
        return ContextCompat.checkSelfPermission(activity, Manifest.permission.RECORD_AUDIO) ==
            PackageManager.PERMISSION_GRANTED
    }

    fun startListening(locale: String, result: MethodChannel.Result) {
        if (pendingResult != null) {
            finishListening()
        }
        pendingLocale = locale
        pendingResult = result
        latestTranscript = ""
        fallbackTried = false
        if (!hasMicPermission()) {
            ActivityCompat.requestPermissions(
                activity,
                arrayOf(Manifest.permission.RECORD_AUDIO),
                MIC_PERMISSION_CODE,
            )
            return
        }
        beginRecognition()
    }

    fun onMicPermissionResult(granted: Boolean) {
        val result = pendingResult ?: return
        if (!granted) {
            pendingResult = null
            result.error("MIC_DENIED", "Microphone permission denied", null)
            return
        }
        beginRecognition()
    }

    fun stopListening() {
        finishListening()
    }

    fun destroy() {
        finishListening()
        recognizer?.destroy()
        recognizer = null
    }

    private fun beginRecognition(forceDefault: Boolean = false) {
        val result = pendingResult ?: return
        val created = createRecognizer(forceDefault)
        if (created == null) {
            pendingResult = null
            result.error("UNAVAILABLE", "Speech recognizer unavailable", null)
            return
        }
        recognizer?.destroy()
        recognizer = created
        created.setRecognitionListener(this)
        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, pendingLocale)
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
            putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
            putExtra(RecognizerIntent.EXTRA_CALLING_PACKAGE, activity.packageName)
        }
        try {
            created.startListening(intent)
            scheduleSilence(8000)
        } catch (e: Exception) {
            pendingResult = null
            result.error("AUDIO_ERR", e.message, null)
        }
    }

    private fun createRecognizer(forceDefault: Boolean): SpeechRecognizer? {
        val onDeviceAvailable = !forceDefault &&
            Build.VERSION.SDK_INT >= 31 &&
            SpeechRecognizer.isOnDeviceRecognitionAvailable(activity)
        if (onDeviceAvailable) {
            try {
                usingOnDevice = true
                return SpeechRecognizer.createOnDeviceSpeechRecognizer(activity)
            } catch (_: Exception) {
            }
        }
        if (SpeechRecognizer.isRecognitionAvailable(activity)) {
            usingOnDevice = false
            return SpeechRecognizer.createSpeechRecognizer(activity)
        }
        return null
    }

    private fun shouldFallback(error: Int): Boolean {
        return error == SpeechRecognizer.ERROR_LANGUAGE_NOT_SUPPORTED ||
            error == SpeechRecognizer.ERROR_LANGUAGE_UNAVAILABLE ||
            error == SpeechRecognizer.ERROR_SERVER ||
            error == SpeechRecognizer.ERROR_CLIENT
    }

    private fun scheduleSilence(delayMs: Long) {
        mainHandler.removeCallbacks(silenceTimeout)
        mainHandler.postDelayed(silenceTimeout, delayMs)
    }

    private fun finishListening() {
        val result = pendingResult ?: return
        pendingResult = null
        mainHandler.removeCallbacks(silenceTimeout)
        try {
            recognizer?.stopListening()
        } catch (_: Exception) {
        }
        try {
            recognizer?.cancel()
        } catch (_: Exception) {
        }
        result.success(latestTranscript)
    }

    private fun publishTranscript(text: String) {
        if (text.isEmpty()) return
        latestTranscript = text
        channel.invokeMethod("onPartial", text)
        scheduleSilence(1600)
    }

    override fun onReadyForSpeech(params: Bundle?) {}

    override fun onBeginningOfSpeech() {
        scheduleSilence(8000)
    }

    override fun onRmsChanged(rmsdB: Float) {
        val now = System.currentTimeMillis()
        if (now - lastLevelAtMs < 40) return
        lastLevelAtMs = now
        val norm = ((rmsdB + 2f) / 12f).coerceIn(0f, 1f).toDouble()
        channel.invokeMethod("onLevel", norm)
    }

    override fun onBufferReceived(buffer: ByteArray?) {}

    override fun onEndOfSpeech() {
        scheduleSilence(1600)
    }

    override fun onError(error: Int) {
        if (pendingResult == null) return
        if (error == SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS) {
            val result = pendingResult
            pendingResult = null
            mainHandler.removeCallbacks(silenceTimeout)
            result?.error("MIC_DENIED", "Microphone permission denied", null)
            return
        }
        if (!fallbackTried && usingOnDevice && shouldFallback(error)) {
            fallbackTried = true
            beginRecognition(forceDefault = true)
            return
        }
        finishListening()
    }

    override fun onResults(results: Bundle?) {
        val text = results
            ?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
            ?.firstOrNull()
            .orEmpty()
        publishTranscript(text)
        finishListening()
    }

    override fun onPartialResults(partialResults: Bundle?) {
        val text = partialResults
            ?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
            ?.firstOrNull()
            .orEmpty()
        publishTranscript(text)
    }

    override fun onEvent(eventType: Int, params: Bundle?) {}

    companion object {
        const val MIC_PERMISSION_CODE = 7412
    }
}
