package com.example.mobile

import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.net.Uri
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger
import kotlin.concurrent.thread
import kotlin.math.PI
import kotlin.math.sin

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.solvzie.fess/instagram_story"
        private const val SENSOR_CHANNEL = "com.solvzie.fess/game_sensor"
        private const val AUDIO_CHANNEL = "com.solvzie.fess/game_audio"
        private const val INSTAGRAM_PACKAGE = "com.instagram.android"
        private const val ADD_TO_STORY_ACTION = "com.instagram.share.ADD_TO_STORY"
        private const val SAMPLE_RATE = 22050
    }

    private var sensorManager: SensorManager? = null
    private var sensorListener: SensorEventListener? = null

    private val musicPlaying = AtomicBoolean(false)
    private val musicPhase = AtomicInteger(1)
    private var musicThread: Thread? = null
    private var musicTrack: AudioTrack? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        MethodChannel(messenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "shareToInstagramStory") {
                    val filePath = call.argument<String>("filePath")
                    val facebookAppId = call.argument<String>("facebookAppId") ?: ""
                    if (filePath.isNullOrBlank()) {
                        result.error("INVALID_ARGS", "Missing story image file path.", null)
                        return@setMethodCallHandler
                    }
                    shareToInstagramStory(filePath, facebookAppId, result)
                } else {
                    result.notImplemented()
                }
            }

        EventChannel(messenger, SENSOR_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    if (events == null) return
                    registerTiltSensor(events)
                }

                override fun onCancel(arguments: Any?) {
                    unregisterTiltSensor()
                }
            },
        )

        MethodChannel(messenger, AUDIO_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startMusic" -> {
                        val phase = call.argument<Int>("phase") ?: 1
                        startLoopMusic(phase)
                        result.success(null)
                    }
                    "setMusicPhase" -> {
                        val phase = call.argument<Int>("phase") ?: 1
                        musicPhase.set(phase.coerceIn(1, 3))
                        result.success(null)
                    }
                    "stopMusic" -> {
                        stopLoopMusic()
                        result.success(null)
                    }
                    "playSfx" -> {
                        val type = call.argument<String>("type") ?: "countdown"
                        playSynthSfx(type)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onPause() {
        super.onPause()
        stopLoopMusic()
    }

    override fun onDestroy() {
        unregisterTiltSensor()
        stopLoopMusic()
        super.onDestroy()
    }

    private fun registerTiltSensor(sink: EventChannel.EventSink) {
        unregisterTiltSensor()
        val manager = getSystemService(Context.SENSOR_SERVICE) as? SensorManager ?: return
        sensorManager = manager
        val gravitySensor = manager.getDefaultSensor(Sensor.TYPE_GRAVITY)
        val accelSensor = manager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        val targetSensor = gravitySensor ?: accelSensor ?: return
        val usingGravity = gravitySensor != null

        val gravity = FloatArray(3)
        var initialized = false

        val listener = object : SensorEventListener {
            override fun onSensorChanged(event: SensorEvent) {
                if (usingGravity) {
                    sink.success(
                        listOf(
                            event.values[0].toDouble(),
                            event.values[1].toDouble(),
                            event.values[2].toDouble(),
                        ),
                    )
                } else {
                    val alpha = 0.82f
                    if (!initialized) {
                        gravity[0] = event.values[0]
                        gravity[1] = event.values[1]
                        gravity[2] = event.values[2]
                        initialized = true
                    } else {
                        gravity[0] = alpha * gravity[0] + (1f - alpha) * event.values[0]
                        gravity[1] = alpha * gravity[1] + (1f - alpha) * event.values[1]
                        gravity[2] = alpha * gravity[2] + (1f - alpha) * event.values[2]
                    }
                    sink.success(
                        listOf(
                            gravity[0].toDouble(),
                            gravity[1].toDouble(),
                            gravity[2].toDouble(),
                        ),
                    )
                }
            }

            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
        }

        sensorListener = listener
        manager.registerListener(listener, targetSensor, SensorManager.SENSOR_DELAY_GAME)
    }

    private fun unregisterTiltSensor() {
        val listener = sensorListener ?: return
        sensorManager?.unregisterListener(listener)
        sensorListener = null
    }

    @Synchronized
    private fun startLoopMusic(phase: Int) {
        musicPhase.set(phase.coerceIn(1, 3))
        if (musicPlaying.getAndSet(true)) {
            return
        }
        musicThread = thread(isDaemon = true, name = "solvzie-game-music") {
            val minBuf = AudioTrack.getMinBufferSize(
                SAMPLE_RATE,
                AudioFormat.CHANNEL_OUT_MONO,
                AudioFormat.ENCODING_PCM_16BIT,
            ).coerceAtLeast(2048)

            val track = try {
                AudioTrack.Builder()
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_GAME)
                            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                            .build(),
                    )
                    .setAudioFormat(
                        AudioFormat.Builder()
                            .setSampleRate(SAMPLE_RATE)
                            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                            .build(),
                    )
                    .setTransferMode(AudioTrack.MODE_STREAM)
                    .setBufferSizeInBytes(minBuf * 2)
                    .build()
            } catch (_: Throwable) {
                musicPlaying.set(false)
                return@thread
            }

            musicTrack = track
            try {
                track.play()
                val notesPhase1 = doubleArrayOf(523.25, 659.25, 783.99, 880.0, 783.99, 659.25, 587.33, 659.25)
                val notesPhase2 = doubleArrayOf(587.33, 698.46, 830.61, 987.77, 830.61, 698.46)
                val notesPhase3 = doubleArrayOf(880.0, 1046.5, 1318.51, 1567.98)

                var step = 0
                var sampleIndex = 0L
                while (musicPlaying.get()) {
                    val currentPhase = musicPhase.get()
                    val notes = when (currentPhase) {
                        3 -> notesPhase3
                        2 -> notesPhase2
                        else -> notesPhase1
                    }
                    val stepMs = when (currentPhase) {
                        3 -> 115
                        2 -> 155
                        else -> 210
                    }
                    val freq = notes[step % notes.size]
                    val bassFreq = freq * 0.25
                    val count = (SAMPLE_RATE * stepMs) / 1000
                    val buf = ShortArray(count)
                    for (i in 0 until count) {
                        val t = (sampleIndex + i).toDouble() / SAMPLE_RATE
                        val env = (1.0 - (i.toDouble() / count) * 0.72)
                        val lead = sin(2.0 * PI * freq * t)
                        val bass = sin(2.0 * PI * bassFreq * t)
                        val sample = ((lead * 0.55 + bass * 0.35) * env * 4200.0).toInt()
                        buf[i] = sample.coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
                    }
                    sampleIndex += count
                    step++
                    if (!musicPlaying.get()) break
                    track.write(buf, 0, buf.size)
                }
            } catch (_: Throwable) {
            } finally {
                try {
                    track.pause()
                    track.flush()
                    track.release()
                } catch (_: Throwable) {
                }
                if (musicTrack === track) {
                    musicTrack = null
                }
            }
        }
    }

    @Synchronized
    private fun stopLoopMusic() {
        musicPlaying.set(false)
        try {
            musicTrack?.pause()
            musicTrack?.flush()
        } catch (_: Throwable) {
        }
        musicThread = null
    }

    private fun playSynthSfx(type: String) {
        thread(isDaemon = true, name = "solvzie-game-sfx") {
            val tones: List<Pair<Double, Int>> = when (type) {
                "correct" -> listOf(523.25 to 70, 783.99 to 110)
                "skip" -> listOf(415.30 to 70, 293.66 to 100)
                "go" -> listOf(523.25 to 60, 659.25 to 60, 1046.50 to 130)
                "timeout" -> listOf(440.0 to 100, 349.23 to 100, 261.63 to 180)
                "urgentTick" -> listOf(987.77 to 45)
                else -> listOf(659.25 to 70) // countdown
            }

            val totalSamples = tones.sumOf { (SAMPLE_RATE * it.second) / 1000 }
            val pcm = ShortArray(totalSamples)
            var offset = 0
            for ((freq, ms) in tones) {
                val len = (SAMPLE_RATE * ms) / 1000
                for (i in 0 until len) {
                    val env = 1.0 - (i.toDouble() / len) * 0.65
                    val v = (sin(2.0 * PI * freq * i / SAMPLE_RATE) * env * 9000.0).toInt()
                    pcm[offset + i] = v.coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
                }
                offset += len
            }

            var track: AudioTrack? = null
            try {
                track = AudioTrack.Builder()
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_GAME)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build(),
                    )
                    .setAudioFormat(
                        AudioFormat.Builder()
                            .setSampleRate(SAMPLE_RATE)
                            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                            .build(),
                    )
                    .setTransferMode(AudioTrack.MODE_STATIC)
                    .setBufferSizeInBytes(pcm.size * 2)
                    .build()
                track.write(pcm, 0, pcm.size)
                track.play()
                val durationMs = tones.sumOf { it.second }.toLong() + 40L
                Thread.sleep(durationMs)
            } catch (_: Throwable) {
            } finally {
                try {
                    track?.stop()
                    track?.release()
                } catch (_: Throwable) {
                }
            }
        }
    }

    private fun shareToInstagramStory(
        filePath: String,
        facebookAppId: String,
        result: MethodChannel.Result,
    ) {
        if (!isInstagramInstalled()) {
            result.error("INSTAGRAM_NOT_INSTALLED", "Instagram belum terpasang.", null)
            return
        }

        val imageFile = File(filePath)
        if (!imageFile.exists()) {
            result.error("FILE_NOT_FOUND", "File gambar story tidak ditemukan.", null)
            return
        }

        val backgroundUri: Uri = FileProvider.getUriForFile(
            this,
            "${applicationContext.packageName}.fileprovider",
            imageFile,
        )

        val intent = Intent(ADD_TO_STORY_ACTION).apply {
            setPackage(INSTAGRAM_PACKAGE)
            setDataAndType(backgroundUri, "image/png")
            putExtra("background_asset_uri", backgroundUri)
            putExtra("source_application", facebookAppId)
            clipData = ClipData.newRawUri("story_background", backgroundUri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }

        grantUriPermission(
            INSTAGRAM_PACKAGE,
            backgroundUri,
            Intent.FLAG_GRANT_READ_URI_PERMISSION,
        )

        val resolved = packageManager.resolveActivity(intent, PackageManager.MATCH_DEFAULT_ONLY)
        if (resolved == null) {
            result.error("INSTAGRAM_NOT_INSTALLED", "Instagram Story tidak tersedia.", null)
            return
        }

        startActivity(intent)
        result.success(true)
    }

    private fun isInstagramInstalled(): Boolean {
        return try {
            packageManager.getPackageInfo(INSTAGRAM_PACKAGE, 0)
            true
        } catch (_: PackageManager.NameNotFoundException) {
            false
        }
    }
}
