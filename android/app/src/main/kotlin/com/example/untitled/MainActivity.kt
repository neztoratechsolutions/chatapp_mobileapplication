package com.example.midnight_anbe

import android.media.AudioAttributes
import android.media.Ringtone
import android.media.RingtoneManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var incomingRingtone: Ringtone? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.example.midnight_anbe/incoming_ringtone",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    try {
                        startIncomingRingtone()
                        result.success(null)
                    } catch (error: Exception) {
                        result.error(
                            "RINGTONE_START_FAILED",
                            "Could not play the device ringtone.",
                            error.message,
                        )
                    }
                }
                "stop" -> {
                    stopIncomingRingtone()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun startIncomingRingtone() {
        if (incomingRingtone?.isPlaying == true) return

        val ringtoneUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            ?: throw IllegalStateException("No default ringtone is configured.")
        val ringtone = RingtoneManager.getRingtone(this, ringtoneUri)
            ?: throw IllegalStateException("The default ringtone could not be loaded.")

        ringtone.audioAttributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_NOTIFICATION_RINGTONE)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            ringtone.isLooping = true
        }
        ringtone.play()
        incomingRingtone = ringtone
    }

    private fun stopIncomingRingtone() {
        incomingRingtone?.stop()
        incomingRingtone = null
    }

    override fun onDestroy() {
        stopIncomingRingtone()
        super.onDestroy()
    }
}
