package com.agnelfrancis.lokal

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioRecord
import android.media.AudioTrack
import android.media.MediaRecorder
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private val channelName = "app.lokal/reverse_audio"
    private val deepLinkChannelName = "com.agnelfrancis.lokal/deep_links"
    private val updaterChannelName = "com.agnelfrancis.lokal/updater"
    private var deepLinkChannel: MethodChannel? = null
    private val sampleRate = 22050
    private val micReqCode = 4041

    private var pendingPermResult: MethodChannel.Result? = null
    private var recorder: AudioRecord? = null
    @Volatile private var isRecording = false
    private var recordThread: Thread? = null
    private val slots = mutableMapOf<String, ByteArray>()
    private var activeTrack: AudioTrack? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        deepLinkChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            deepLinkChannelName
        ).also { ch ->
            ch.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInitialLink" -> result.success(intent?.dataString)
                    "shareText" -> {
                        val text = call.argument<String>("text") ?: ""
                        val sendIntent = Intent(Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(Intent.EXTRA_TEXT, text)
                        }
                        val chooser = Intent.createChooser(sendIntent, "Share LOKAL Room")
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(chooser)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, updaterChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getDeviceAbis" -> result.success(Build.SUPPORTED_ABIS.toList())
                    "getUpdateCacheDir" -> {
                        val dir = File(cacheDir, "updates")
                        if (!dir.exists()) dir.mkdirs()
                        result.success(dir.absolutePath)
                    }
                    "installApk" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrBlank()) {
                            result.error("INVALID_PATH", "Missing APK path", null)
                            return@setMethodCallHandler
                        }
                        val file = File(path)
                        if (!file.exists()) {
                            result.error("NOT_FOUND", "APK file not found", null)
                            return@setMethodCallHandler
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                            !packageManager.canRequestPackageInstalls()
                        ) {
                            val permIntent = Intent(
                                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                Uri.parse("package:$packageName")
                            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(permIntent)
                            result.success("permission_required")
                            return@setMethodCallHandler
                        }
                        val uri = FileProvider.getUriForFile(
                            this,
                            "$packageName.fileprovider",
                            file
                        )
                        val installIntent = Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(uri, "application/vnd.android.package-archive")
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(installIntent)
                        result.success("started")
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestMicPermission" -> {
                        val granted = ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.RECORD_AUDIO
                        ) == PackageManager.PERMISSION_GRANTED
                        if (granted) {
                            result.success(true)
                        } else {
                            pendingPermResult = result
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.RECORD_AUDIO),
                                micReqCode
                            )
                        }
                    }
                    "startRecording" -> {
                        val slot = call.argument<String>("slot") ?: "original"
                        startRec(slot, result)
                    }
                    "stopRecording" -> {
                        val slot = call.argument<String>("slot") ?: "original"
                        stopRec(slot, result)
                    }
                    "playAudio" -> {
                        val slot = call.argument<String>("slot") ?: "original"
                        val reversed = call.argument<Boolean>("reversed") ?: false
                        playSlot(slot, reversed, result)
                    }
                    "stopPlayback" -> {
                        stopPlay()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == micReqCode) {
            val ok = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermResult?.success(ok)
            pendingPermResult = null
        }
    }

    private fun startRec(slot: String, result: MethodChannel.Result) {
        stopPlay()
        if (isRecording) {
            isRecording = false
            try { recordThread?.join(300) } catch (_: Exception) {}
        }
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO)
            != PackageManager.PERMISSION_GRANTED
        ) {
            result.error("NO_MIC_PERM", "Microphone permission denied", null)
            return
        }
        val minBuf = AudioRecord.getMinBufferSize(
            sampleRate,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        ).coerceAtLeast(4096)

        val ar = AudioRecord(
            MediaRecorder.AudioSource.MIC,
            sampleRate,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT,
            minBuf * 2
        )
        if (ar.state != AudioRecord.STATE_INITIALIZED) {
            ar.release()
            result.error("REC_INIT_FAIL", "Could not initialize AudioRecord", null)
            return
        }
        recorder = ar
        isRecording = true
        val out = ByteArrayOutputStream()
        ar.startRecording()
        recordThread = thread(start = true) {
            val buf = ByteArray(minBuf)
            val maxBytes = sampleRate * 2 * 10 // cap at 10s
            while (isRecording && out.size() < maxBytes) {
                val read = ar.read(buf, 0, buf.size)
                if (read > 0) {
                    out.write(buf, 0, read)
                }
            }
            try { ar.stop() } catch (_: Exception) {}
            ar.release()
            synchronized(slots) {
                slots[slot] = out.toByteArray()
            }
        }
        result.success(true)
    }

    private fun stopRec(slot: String, result: MethodChannel.Result) {
        isRecording = false
        try { recordThread?.join(500) } catch (_: Exception) {}
        recorder = null
        recordThread = null
        val bytes = synchronized(slots) { slots[slot]?.size ?: 0 }
        val durationMs = (bytes * 1000L) / (sampleRate * 2L)
        result.success(durationMs.toInt())
    }

    private fun playSlot(slot: String, reversed: Boolean, result: MethodChannel.Result) {
        stopPlay()
        val raw = synchronized(slots) { slots[slot] }
        if (raw == null || raw.size < 4) {
            result.success(0)
            return
        }
        val data = if (reversed) {
            val rev = ByteArray(raw.size - (raw.size % 2))
            var i = 0
            var j = rev.size - 2
            while (j >= 0) {
                rev[i] = raw[j]
                rev[i + 1] = raw[j + 1]
                i += 2
                j -= 2
            }
            rev
        } else {
            raw
        }

        val minBuf = AudioTrack.getMinBufferSize(
            sampleRate,
            AudioFormat.CHANNEL_OUT_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        ).coerceAtLeast(4096)

        @Suppress("DEPRECATION")
        val track = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            AudioTrack.Builder()
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build()
                )
                .setAudioFormat(
                    AudioFormat.Builder()
                        .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                        .setSampleRate(sampleRate)
                        .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                        .build()
                )
                .setBufferSizeInBytes(minBuf * 2)
                .setTransferMode(AudioTrack.MODE_STREAM)
                .build()
        } else {
            AudioTrack(
                AudioManager.STREAM_MUSIC,
                sampleRate,
                AudioFormat.CHANNEL_OUT_MONO,
                AudioFormat.ENCODING_PCM_16BIT,
                minBuf * 2,
                AudioTrack.MODE_STREAM
            )
        }

        activeTrack = track
        track.play()
        val durationMs = (data.size * 1000L) / (sampleRate * 2L)
        thread(start = true) {
            try {
                var offset = 0
                while (offset < data.size && activeTrack === track) {
                    val chunk = (data.size - offset).coerceAtMost(minBuf)
                    val written = track.write(data, offset, chunk)
                    if (written <= 0) break
                    offset += written
                }
                track.stop()
            } catch (_: Exception) {
            } finally {
                try { track.release() } catch (_: Exception) {}
                if (activeTrack === track) activeTrack = null
            }
        }
        result.success(durationMs.toInt())
    }

    private fun stopPlay() {
        val t = activeTrack
        activeTrack = null
        if (t != null) {
            try { t.pause() } catch (_: Exception) {}
            try { t.flush() } catch (_: Exception) {}
            try { t.release() } catch (_: Exception) {}
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val uri = intent.dataString
        if (!uri.isNullOrBlank()) {
            deepLinkChannel?.invokeMethod("onDeepLink", uri)
        }
    }

    override fun onDestroy() {
        isRecording = false
        stopPlay()
        super.onDestroy()
    }
}
