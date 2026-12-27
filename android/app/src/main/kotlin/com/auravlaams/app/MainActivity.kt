package com.auravlaams.app

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.AudioTrack
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.media.PlaybackParams
import android.media.audiofx.AcousticEchoCanceler
import android.media.audiofx.NoiseSuppressor
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.speech.tts.Voice
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.util.Locale
import java.util.UUID
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.atomic.AtomicBoolean
import java.util.zip.ZipInputStream

class MainActivity : FlutterActivity(), TextToSpeech.OnInitListener {
  companion object {
    private const val SPEECH_CHANNEL = "com.auravlaams.app/speech"
    private const val SPEECH_EVENTS_CHANNEL = "com.auravlaams.app/speech_events"
    private const val PCM_MIC_CHANNEL = "com.auravlaams.app/pcm_mic"
    private const val REQUEST_RECORD_AUDIO = 4410
    private const val INPUT_SAMPLE_RATE = 16000
  }

  private val mainHandler = Handler(Looper.getMainLooper())

  private var speechEventSink: EventChannel.EventSink? = null
  private var pcmMicSink: EventChannel.EventSink? = null
  private var pendingPermissionResult: MethodChannel.Result? = null

  private var tts: TextToSpeech? = null
  private var ttsReady = false
  private var activeTtsLocale = "uninitialized"
  private var hasBelgianVoice = false
  private var currentSpeechRate = 0.90f
  private var currentPitch = 1.0f

  private var assetPlayer: MediaPlayer? = null
  private var speechRecognizer: SpeechRecognizer? = null
  private var isSttListening = false

  private var audioRecord: AudioRecord? = null
  private var echoCanceler: AcousticEchoCanceler? = null
  private var noiseSuppressor: NoiseSuppressor? = null
  private val isMicStreaming = AtomicBoolean(false)
  private var micThread: Thread? = null

  private var audioTrack: AudioTrack? = null
  private var currentPlayerSampleRate = 24000
  private val pcmPlayQueue = LinkedBlockingQueue<ByteArray>()
  private val isPlayerRunning = AtomicBoolean(false)
  private var playerThread: Thread? = null

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    tts = TextToSpeech(this, this)

    EventChannel(flutterEngine.dartExecutor.binaryMessenger, SPEECH_EVENTS_CHANNEL)
      .setStreamHandler(object : EventChannel.StreamHandler {
        override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
          speechEventSink = events
        }

        override fun onCancel(arguments: Any?) {
          speechEventSink = null
        }
      })

    EventChannel(flutterEngine.dartExecutor.binaryMessenger, PCM_MIC_CHANNEL)
      .setStreamHandler(object : EventChannel.StreamHandler {
        override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
          pcmMicSink = events
        }

        override fun onCancel(arguments: Any?) {
          pcmMicSink = null
          stopPcmMic()
        }
      })

    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SPEECH_CHANNEL)
      .setMethodCallHandler { call: MethodCall, result: MethodChannel.Result ->
        when (call.method) {
          "getCapabilities" -> result.success(getCapabilitiesMap())
          "hasMicPermission" -> result.success(hasMicPermission())
          "requestMicPermission" -> requestMicPermission(result)
          "prepareModels" -> prepareModelsAsync(result)
          "playAssetAudio" -> {
            val assetPath = call.argument<String>("assetPath") ?: ""
            val rate = (call.argument<Double>("rate") ?: 1.0).toFloat()
            val id = call.argument<String>("utteranceId") ?: UUID.randomUUID().toString()
            playAssetAudio(assetPath, rate, id, result)
          }
          "speak" -> {
            val text = call.argument<String>("text") ?: ""
            val rate = (call.argument<Double>("rate") ?: 0.90).toFloat()
            val pitch = (call.argument<Double>("pitch") ?: 1.0).toFloat()
            val id = call.argument<String>("utteranceId") ?: UUID.randomUUID().toString()
            speakText(text, rate, pitch, id, result)
          }
          "stopSpeak" -> {
            stopAllPlayback()
            result.success(true)
          }
          "startListening" -> {
            val locale = call.argument<String>("locale") ?: "nl-BE"
            startSttListening(locale, result)
          }
          "stopListening" -> {
            stopSttListening()
            result.success(true)
          }
          "startPcmMic" -> {
            val ok = startPcmMic()
            result.success(ok)
          }
          "stopPcmMic" -> {
            stopPcmMic()
            result.success(true)
          }
          "startPcmPlayer" -> {
            val sampleRate = call.argument<Int>("sampleRate") ?: 24000
            startPcmPlayer(sampleRate)
            result.success(true)
          }
          "playPcmChunk" -> {
            val bytes = call.argument<ByteArray>("bytes")
            val sampleRate = call.argument<Int>("sampleRate") ?: currentPlayerSampleRate
            val utteranceId = call.argument<String>("utteranceId") ?: "pcm"
            if (bytes != null && bytes.isNotEmpty()) {
              if (!isPlayerRunning.get() || currentPlayerSampleRate != sampleRate) {
                stopPcmPlayer()
                startPcmPlayer(sampleRate)
              }
              emitSpeechEvent(mapOf("type" to "tts_start", "id" to utteranceId))
              pcmPlayQueue.offer(bytes)
            }
            result.success(true)
          }
          "playCompletePcm" -> {
            val bytes = call.argument<ByteArray>("bytes")
            val sampleRate = call.argument<Int>("sampleRate") ?: 22050
            val utteranceId = call.argument<String>("utteranceId") ?: "sherpa"
            playCompletePcm(bytes, sampleRate, utteranceId, result)
          }
          "flushPcmPlayer" -> {
            flushPcmPlayer()
            result.success(true)
          }
          "stopPcmPlayer" -> {
            stopPcmPlayer()
            result.success(true)
          }
          "openTtsSettings" -> {
            openTtsSettings()
            result.success(true)
          }
          else -> result.notImplemented()
        }
      }
  }

  private fun prepareModelsAsync(result: MethodChannel.Result) {
    Thread {
      try {
        val baseDir = File(filesDir, "aura_models_v2")
        if (!baseDir.exists()) baseDir.mkdirs()

        val flagFile = File(baseDir, "ready.flag")
        val assetPrefix = "flutter_assets/assets/models"
        val assetList = try {
          assets.list(assetPrefix) ?: emptyArray()
        } catch (_: Exception) {
          emptyArray()
        }

        if (!flagFile.exists() && assetList.isNotEmpty()) {
          val buffer = ByteArray(65536)
          for (name in assetList) {
            val fullAssetPath = "$assetPrefix/$name"
            if (name == "espeak-ng-data.zip") {
              val espeakOut = File(baseDir, "espeak-ng-data")
              if (!espeakOut.exists()) espeakOut.mkdirs()
              assets.open(fullAssetPath).use { raw ->
                ZipInputStream(raw).use { zis ->
                  var entry = zis.nextEntry
                  while (entry != null) {
                    val outFile = File(espeakOut, entry.name)
                    if (outFile.canonicalPath.startsWith(espeakOut.canonicalPath)) {
                      if (entry.isDirectory) {
                        outFile.mkdirs()
                      } else {
                        outFile.parentFile?.mkdirs()
                        FileOutputStream(outFile).use { fos ->
                          var len: Int
                          while (zis.read(buffer).also { len = it } > 0) {
                            fos.write(buffer, 0, len)
                          }
                        }
                      }
                    }
                    zis.closeEntry()
                    entry = zis.nextEntry
                  }
                }
              }
            } else {
              val outFile = File(baseDir, name)
              if (!outFile.exists() || outFile.length() == 0L) {
                assets.open(fullAssetPath).use { inp ->
                  FileOutputStream(outFile).use { fos ->
                    var len: Int
                    while (inp.read(buffer).also { len = it } > 0) {
                      fos.write(buffer, 0, len)
                    }
                  }
                }
              }
            }
          }
          if (File(baseDir, "nl_BE-nathalie-medium.onnx").exists() ||
            File(baseDir, "nl_BE-rdh-medium.onnx").exists()
          ) {
            flagFile.writeText("ok")
          }
        }

        val info = mapOf(
          "dir" to baseDir.absolutePath,
          "nathalieModel" to File(baseDir, "nl_BE-nathalie-medium.onnx").absolutePath,
          "nathalieTokens" to File(baseDir, "nl_BE-nathalie-medium.tokens.txt").absolutePath,
          "rdhModel" to File(baseDir, "nl_BE-rdh-medium.onnx").absolutePath,
          "rdhTokens" to File(baseDir, "nl_BE-rdh-medium.tokens.txt").absolutePath,
          "espeakDir" to File(baseDir, "espeak-ng-data").absolutePath,
          "whisperEncoder" to File(baseDir, "tiny-encoder.int8.onnx").absolutePath,
          "whisperDecoder" to File(baseDir, "tiny-decoder.int8.onnx").absolutePath,
          "whisperTokens" to File(baseDir, "tiny-tokens.txt").absolutePath,
          "hasNathalie" to File(baseDir, "nl_BE-nathalie-medium.onnx").exists(),
          "hasRdh" to File(baseDir, "nl_BE-rdh-medium.onnx").exists(),
          "hasWhisper" to File(baseDir, "tiny-encoder.int8.onnx").exists(),
          "hasEspeak" to File(baseDir, "espeak-ng-data").exists()
        )
        mainHandler.post { result.success(info) }
      } catch (e: Exception) {
        mainHandler.post {
          result.success(mapOf("error" to (e.message ?: "extract failed"), "hasNathalie" to false))
        }
      }
    }.start()
  }

  private fun playAssetAudio(
    assetPath: String,
    rate: Float,
    utteranceId: String,
    result: MethodChannel.Result
  ) {
    if (assetPath.isEmpty()) {
      result.success(false)
      return
    }
    stopAllPlayback()
    try {
      val afd = assets.openFd("flutter_assets/$assetPath")
      val player = MediaPlayer().apply {
        setAudioAttributes(
          AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
            .build()
        )
        setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
        afd.close()
        setOnPreparedListener { mp ->
          try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
              val safeRate = rate.coerceIn(0.60f, 1.30f)
              if (safeRate != 1.0f) {
                mp.playbackParams = PlaybackParams().setSpeed(safeRate)
              }
            }
          } catch (_: Exception) {}
          emitSpeechEvent(mapOf("type" to "tts_start", "id" to utteranceId))
          mp.start()
        }
        setOnCompletionListener { mp ->
          emitSpeechEvent(mapOf("type" to "tts_done", "id" to utteranceId))
          mp.release()
          if (assetPlayer === mp) assetPlayer = null
        }
        setOnErrorListener { mp, _, _ ->
          emitSpeechEvent(mapOf("type" to "tts_error", "id" to utteranceId))
          mp.release()
          if (assetPlayer === mp) assetPlayer = null
          true
        }
        prepareAsync()
      }
      assetPlayer = player
      result.success(true)
    } catch (_: Exception) {
      result.success(false)
    }
  }

  private fun playCompletePcm(
    bytes: ByteArray?,
    sampleRate: Int,
    utteranceId: String,
    result: MethodChannel.Result
  ) {
    if (bytes == null || bytes.isEmpty()) {
      result.success(false)
      return
    }
    stopAllPlayback()
    result.success(true)
    Thread {
      var track: AudioTrack? = null
      try {
        val minBuf = AudioTrack.getMinBufferSize(
          sampleRate,
          AudioFormat.CHANNEL_OUT_MONO,
          AudioFormat.ENCODING_PCM_16BIT
        ).coerceAtLeast(4096)

        track = AudioTrack.Builder()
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

        audioTrack = track
        emitSpeechEvent(mapOf("type" to "tts_start", "id" to utteranceId))
        track.play()

        var offset = 0
        val chunkSize = 4096
        while (offset < bytes.size && audioTrack === track) {
          val len = minOf(chunkSize, bytes.size - offset)
          track.write(bytes, offset, len)
          offset += len
        }
        emitSpeechEvent(mapOf("type" to "tts_done", "id" to utteranceId))
      } catch (_: Exception) {
        emitSpeechEvent(mapOf("type" to "tts_error", "id" to utteranceId))
      } finally {
        try {
          track?.stop()
          track?.release()
        } catch (_: Exception) {}
        if (audioTrack === track) audioTrack = null
      }
    }.start()
  }

  private fun stopAllPlayback() {
    try {
      tts?.stop()
    } catch (_: Exception) {}
    try {
      assetPlayer?.stop()
      assetPlayer?.release()
    } catch (_: Exception) {}
    assetPlayer = null
    stopPcmPlayer()
  }

  override fun onInit(status: Int) {
    if (status != TextToSpeech.SUCCESS) {
      ttsReady = false
      activeTtsLocale = "error"
      emitSpeechEvent(mapOf("type" to "tts_init", "ready" to false, "hasBelgianVoice" to false))
      return
    }
    val engine = tts ?: return
    val beLocale = Locale("nl", "BE")
    val nlLocale = Locale("nl", "NL")
    val beSupport = engine.isLanguageAvailable(beLocale)
    val voices = try {
      engine.voices?.toList().orEmpty()
    } catch (_: Exception) {
      emptyList<Voice>()
    }

    val belgianVoices = voices.filter {
      it.locale.language.equals("nl", ignoreCase = true) &&
        it.locale.country.equals("BE", ignoreCase = true)
    }

    if (beSupport >= TextToSpeech.LANG_AVAILABLE || belgianVoices.isNotEmpty()) {
      engine.language = beLocale
      val preferredVoice = belgianVoices
        .sortedWith(compareBy<Voice> { it.isNetworkConnectionRequired }.thenByDescending { it.quality })
        .firstOrNull()
      if (preferredVoice != null) {
        engine.voice = preferredVoice
      }
      hasBelgianVoice = true
      activeTtsLocale = "nl-BE"
    } else if (engine.isLanguageAvailable(nlLocale) >= TextToSpeech.LANG_AVAILABLE) {
      engine.language = nlLocale
      hasBelgianVoice = false
      activeTtsLocale = "nl-NL"
    } else {
      hasBelgianVoice = false
      activeTtsLocale = "unsupported"
    }

    engine.setSpeechRate(currentSpeechRate)
    engine.setPitch(currentPitch)
    engine.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
      override fun onStart(utteranceId: String?) {
        emitSpeechEvent(mapOf("type" to "tts_start", "id" to (utteranceId ?: "")))
      }

      override fun onRangeStart(utteranceId: String?, start: Int, end: Int, frame: Int) {
        super.onRangeStart(utteranceId, start, end, frame)
        emitSpeechEvent(
          mapOf(
            "type" to "tts_range",
            "id" to (utteranceId ?: ""),
            "start" to start,
            "end" to end
          )
        )
      }

      override fun onDone(utteranceId: String?) {
        emitSpeechEvent(mapOf("type" to "tts_done", "id" to (utteranceId ?: "")))
      }

      @Deprecated("Deprecated in Java")
      override fun onError(utteranceId: String?) {
        emitSpeechEvent(mapOf("type" to "tts_error", "id" to (utteranceId ?: "")))
      }

      override fun onError(utteranceId: String?, errorCode: Int) {
        emitSpeechEvent(
          mapOf(
            "type" to "tts_error",
            "id" to (utteranceId ?: ""),
            "code" to errorCode
          )
        )
      }
    })

    ttsReady = activeTtsLocale != "unsupported"
    emitSpeechEvent(
      mapOf(
        "type" to "tts_init",
        "ready" to ttsReady,
        "hasBelgianVoice" to hasBelgianVoice,
        "activeLocale" to activeTtsLocale
      )
    )
  }

  private fun getCapabilitiesMap(): Map<String, Any> {
    val sttAvailable = SpeechRecognizer.isRecognitionAvailable(this)
    val voices = try {
      tts?.voices?.filter { it.locale.language.equals("nl", ignoreCase = true) }?.map {
        "${it.locale.toLanguageTag()}:${it.name}"
      } ?: emptyList()
    } catch (_: Exception) {
      emptyList<String>()
    }
    return mapOf(
      "ttsReady" to ttsReady,
      "hasBelgianVoice" to hasBelgianVoice,
      "activeLocale" to activeTtsLocale,
      "sttAvailable" to sttAvailable,
      "aecAvailable" to AcousticEchoCanceler.isAvailable(),
      "hasMicPermission" to hasMicPermission(),
      "dutchVoices" to voices
    )
  }

  private fun hasMicPermission(): Boolean {
    return ContextCompat.checkSelfPermission(
      this,
      Manifest.permission.RECORD_AUDIO
    ) == PackageManager.PERMISSION_GRANTED
  }

  private fun requestMicPermission(result: MethodChannel.Result) {
    if (hasMicPermission()) {
      result.success(true)
      return
    }
    pendingPermissionResult?.success(false)
    pendingPermissionResult = result
    ActivityCompat.requestPermissions(
      this,
      arrayOf(Manifest.permission.RECORD_AUDIO),
      REQUEST_RECORD_AUDIO
    )
  }

  override fun onRequestPermissionsResult(
    requestCode: Int,
    permissions: Array<out String>,
    grantResults: IntArray
  ) {
    super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    if (requestCode == REQUEST_RECORD_AUDIO) {
      val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
      pendingPermissionResult?.success(granted)
      pendingPermissionResult = null
    }
  }

  private fun speakText(
    text: String,
    rate: Float,
    pitch: Float,
    utteranceId: String,
    result: MethodChannel.Result
  ) {
    val engine = tts
    if (!ttsReady || engine == null) {
      result.success(false)
      return
    }
    stopAllPlayback()
    stopSttListening()
    currentSpeechRate = rate.coerceIn(0.55f, 1.35f)
    currentPitch = pitch.coerceIn(0.8f, 1.2f)
    engine.setSpeechRate(currentSpeechRate)
    engine.setPitch(currentPitch)
    val params = Bundle().apply {
      putString(TextToSpeech.Engine.KEY_PARAM_UTTERANCE_ID, utteranceId)
    }
    val code = engine.speak(text, TextToSpeech.QUEUE_FLUSH, params, utteranceId)
    result.success(code == TextToSpeech.SUCCESS)
  }

  private fun startSttListening(locale: String, result: MethodChannel.Result) {
    if (!hasMicPermission()) {
      result.success(false)
      emitSpeechEvent(mapOf("type" to "stt_error", "code" to -1, "message" to "Mic permission missing"))
      return
    }
    if (!SpeechRecognizer.isRecognitionAvailable(this)) {
      result.success(false)
      emitSpeechEvent(mapOf("type" to "stt_error", "code" to -2, "message" to "Speech recognition unavailable"))
      return
    }
    stopAllPlayback()
    if (speechRecognizer == null) {
      speechRecognizer = SpeechRecognizer.createSpeechRecognizer(this).apply {
        setRecognitionListener(object : RecognitionListener {
          override fun onReadyForSpeech(params: Bundle?) {
            isSttListening = true
            emitSpeechEvent(mapOf("type" to "stt_ready"))
          }

          override fun onBeginningOfSpeech() {}

          override fun onRmsChanged(rmsdB: Float) {
            emitSpeechEvent(mapOf("type" to "stt_rms", "rms" to rmsdB.toDouble()))
          }

          override fun onBufferReceived(buffer: ByteArray?) {}

          override fun onEndOfSpeech() {
            isSttListening = false
            emitSpeechEvent(mapOf("type" to "stt_end"))
          }

          override fun onError(error: Int) {
            isSttListening = false
            emitSpeechEvent(mapOf("type" to "stt_error", "code" to error))
          }

          override fun onResults(results: Bundle?) {
            isSttListening = false
            val matches = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
            val text = matches?.firstOrNull().orEmpty()
            emitSpeechEvent(mapOf("type" to "stt_result", "text" to text))
          }

          override fun onPartialResults(partialResults: Bundle?) {
            val matches = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
            val text = matches?.firstOrNull().orEmpty()
            if (text.isNotEmpty()) {
              emitSpeechEvent(mapOf("type" to "stt_partial", "text" to text))
            }
          }

          override fun onEvent(eventType: Int, params: Bundle?) {}
        })
      }
    }

    val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
      putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
      putExtra(RecognizerIntent.EXTRA_LANGUAGE, locale)
      putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, locale)
      putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
      putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
      putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS, 1800L)
    }
    try {
      speechRecognizer?.startListening(intent)
      result.success(true)
    } catch (e: Exception) {
      result.success(false)
      emitSpeechEvent(mapOf("type" to "stt_error", "code" to -3, "message" to (e.message ?: "error")))
    }
  }

  private fun stopSttListening() {
    if (isSttListening) {
      try {
        speechRecognizer?.stopListening()
      } catch (_: Exception) {}
      isSttListening = false
    }
  }

  private fun startPcmMic(): Boolean {
    if (!hasMicPermission()) return false
    if (isMicStreaming.get()) return true

    val minBuf = AudioRecord.getMinBufferSize(
      INPUT_SAMPLE_RATE,
      AudioFormat.CHANNEL_IN_MONO,
      AudioFormat.ENCODING_PCM_16BIT
    ).coerceAtLeast(3200)

    return try {
      val record = AudioRecord(
        MediaRecorder.AudioSource.VOICE_COMMUNICATION,
        INPUT_SAMPLE_RATE,
        AudioFormat.CHANNEL_IN_MONO,
        AudioFormat.ENCODING_PCM_16BIT,
        minBuf * 2
      )
      if (record.state != AudioRecord.STATE_INITIALIZED) {
        record.release()
        return false
      }
      val sessionId = record.audioSessionId
      if (AcousticEchoCanceler.isAvailable()) {
        echoCanceler = AcousticEchoCanceler.create(sessionId)?.apply { enabled = true }
      }
      if (NoiseSuppressor.isAvailable()) {
        noiseSuppressor = NoiseSuppressor.create(sessionId)?.apply { enabled = true }
      }
      audioRecord = record
      record.startRecording()
      isMicStreaming.set(true)

      micThread = Thread {
        val buf = ByteArray(1280)
        while (isMicStreaming.get()) {
          val read = record.read(buf, 0, buf.size)
          if (read > 0) {
            val copy = buf.copyOf(read)
            mainHandler.post { pcmMicSink?.success(copy) }
          }
        }
      }.apply {
        name = "AuraPcmMicThread"
        start()
      }
      true
    } catch (_: SecurityException) {
      false
    } catch (_: Exception) {
      false
    }
  }

  private fun stopPcmMic() {
    isMicStreaming.set(false)
    try {
      micThread?.join(250)
    } catch (_: InterruptedException) {}
    micThread = null
    try {
      echoCanceler?.release()
      noiseSuppressor?.release()
      audioRecord?.stop()
      audioRecord?.release()
    } catch (_: Exception) {}
    echoCanceler = null
    noiseSuppressor = null
    audioRecord = null
  }

  private fun startPcmPlayer(sampleRate: Int) {
    if (isPlayerRunning.get()) return
    currentPlayerSampleRate = sampleRate
    val minBuf = AudioTrack.getMinBufferSize(
      sampleRate,
      AudioFormat.CHANNEL_OUT_MONO,
      AudioFormat.ENCODING_PCM_16BIT
    ).coerceAtLeast(4800)

    val track = AudioTrack.Builder()
      .setAudioAttributes(
        AudioAttributes.Builder()
          .setUsage(AudioAttributes.USAGE_VOICE_COMMUNICATION)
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

    audioTrack = track
    track.play()
    isPlayerRunning.set(true)

    playerThread = Thread {
      while (isPlayerRunning.get()) {
        try {
          val chunk = pcmPlayQueue.take()
          if (chunk.isEmpty()) continue
          audioTrack?.write(chunk, 0, chunk.size)
        } catch (_: InterruptedException) {
          break
        } catch (_: Exception) {}
      }
    }.apply {
      name = "AuraPcmPlayerThread"
      start()
    }
  }

  private fun flushPcmPlayer() {
    pcmPlayQueue.clear()
    try {
      audioTrack?.pause()
      audioTrack?.flush()
      audioTrack?.play()
    } catch (_: Exception) {}
  }

  private fun stopPcmPlayer() {
    isPlayerRunning.set(false)
    pcmPlayQueue.clear()
    pcmPlayQueue.offer(ByteArray(0))
    try {
      playerThread?.join(250)
    } catch (_: InterruptedException) {}
    playerThread = null
    try {
      audioTrack?.stop()
      audioTrack?.release()
    } catch (_: Exception) {}
    audioTrack = null
  }

  private fun openTtsSettings() {
    try {
      val intent = Intent("com.android.settings.TTS_SETTINGS").apply {
        flags = Intent.FLAG_ACTIVITY_NEW_TASK
      }
      startActivity(intent)
    } catch (_: Exception) {}
  }

  private fun emitSpeechEvent(payload: Map<String, Any>) {
    mainHandler.post {
      speechEventSink?.success(payload)
    }
  }

  override fun onDestroy() {
    stopPcmMic()
    stopAllPlayback()
    try {
      speechRecognizer?.destroy()
      tts?.stop()
      tts?.shutdown()
    } catch (_: Exception) {}
    speechRecognizer = null
    tts = null
    super.onDestroy()
  }
}
