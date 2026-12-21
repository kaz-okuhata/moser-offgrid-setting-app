package com.moseroffgrid.moser_offgrid_mobile

import android.app.Activity
import android.content.Intent
import android.speech.RecognizerIntent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "moser/voice"
    private val speechRequestCode = 7412
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startListening" -> {
                        val locale = call.argument<String>("locale") ?: "ja-JP"
                        startSpeechIntent(locale, result)
                    }
                    "stopListening" -> {
                        pendingResult?.success("")
                        pendingResult = null
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun startSpeechIntent(locale: String, result: MethodChannel.Result) {
        pendingResult?.success("")
        pendingResult = result
        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, locale)
        }
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, speechRequestCode)
        } catch (e: Exception) {
            pendingResult = null
            result.error("UNAVAILABLE", e.message, null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == speechRequestCode && pendingResult != null) {
            val cb = pendingResult
            pendingResult = null
            if (resultCode == Activity.RESULT_OK) {
                val matches = data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)
                cb?.success(matches?.firstOrNull() ?: "")
            } else {
                cb?.success("")
            }
        }
    }
}
