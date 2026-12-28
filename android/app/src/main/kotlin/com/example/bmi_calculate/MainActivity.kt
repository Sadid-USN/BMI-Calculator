package com.example.bmi_calculate

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.SoundPool
import android.os.Build
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pool: SoundPool? = null
    private val samples = mutableMapOf<String, Int>()
    private var current = 0
    private var channel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bmi/sounds")
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "prepare" -> {
                    releaseSounds()
                    if (Build.VERSION.SDK_INT >= 21) {
                        val sounds = SoundPool.Builder().setMaxStreams(2)
                            .setAudioAttributes(AudioAttributes.Builder()
                                .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                                .build())
                            .build()
                        pool = sounds
                        for (name in (call.arguments as? List<*>)?.filterIsInstance<String>().orEmpty()) {
                            val path = FlutterInjector.instance().flutterLoader()
                                .getLookupKeyForAsset("assets/sounds/$name.wav")
                            try {
                                assets.openFd(path).use { samples[name] = sounds.load(it, 1) }
                            } catch (_: java.io.IOException) {
                                // A missing optional effect must not block the diary.
                            }
                        }
                    }
                }
                "play" -> {
                    val name = call.arguments as? String
                    val sample = samples[name]
                    val sounds = pool
                    if (sounds != null && sample != null && audio.ringerMode == AudioManager.RINGER_MODE_NORMAL) {
                        if (name != "achievement" && current != 0) sounds.stop(current)
                        val stream = sounds.play(sample, 0.13f, 0.13f, 1, 0, 1f)
                        if (name != "achievement") current = stream
                    }
                }
                "stop" -> releaseSounds()
                else -> {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
            }
            result.success(null)
        }
    }

    private fun releaseSounds() {
        pool?.release()
        pool = null
        samples.clear()
        current = 0
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        channel?.setMethodCallHandler(null)
        channel = null
        releaseSounds()
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
