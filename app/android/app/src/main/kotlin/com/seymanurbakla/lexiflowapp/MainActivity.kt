package com.seymanurbakla.lexiflowapp

import android.speech.tts.TextToSpeech
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity() {
    private var speech: TextToSpeech? = null
    private var isReady = false
    private var waiting: (() -> Unit)? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "lexiflow/speech")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "speak" -> {
                        speak(call.argument<String>("text").orEmpty(), call.argument<String>("accent") ?: "en-US")
                        result.success(null)
                    }
                    "stop" -> {
                        waiting = null
                        speech?.stop()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun speak(text: String, accent: String) {
        val action = {
            speech?.language = Locale.forLanguageTag(accent)
            speech?.setSpeechRate(0.9f)
            speech?.speak(text, TextToSpeech.QUEUE_FLUSH, null, "word")
            Unit
        }
        if (isReady) return action()
        // The engine starts on first use and reads the last requested text once it is ready.
        waiting = action
        if (speech == null) {
            speech = TextToSpeech(applicationContext) { status ->
                runOnUiThread {
                    isReady = status == TextToSpeech.SUCCESS
                    if (isReady) {
                        waiting?.invoke()
                    } else {
                        speech = null
                    }
                    waiting = null
                }
            }
        }
    }

    override fun onDestroy() {
        speech?.shutdown()
        super.onDestroy()
    }
}
