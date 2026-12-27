import 'dart:async';

import 'package:flutter/services.dart';

class SpeechCapabilities {
  const SpeechCapabilities({
    required this.ttsReady,
    required this.hasBelgianVoice,
    required this.activeLocale,
    required this.sttAvailable,
    required this.aecAvailable,
    required this.hasMicPermission,
    required this.dutchVoices,
  });

  factory SpeechCapabilities.fallback() => const SpeechCapabilities(
        ttsReady: false,
        hasBelgianVoice: false,
        activeLocale: 'offline-preview',
        sttAvailable: false,
        aecAvailable: false,
        hasMicPermission: false,
        dutchVoices: [],
      );

  factory SpeechCapabilities.fromMap(Map<Object?, Object?> map) {
    final rawVoices = map['dutchVoices'];
    final voices = rawVoices is List
        ? rawVoices.map((e) => e.toString()).toList()
        : <String>[];
    return SpeechCapabilities(
      ttsReady: map['ttsReady'] == true,
      hasBelgianVoice: map['hasBelgianVoice'] == true,
      activeLocale: map['activeLocale']?.toString() ?? 'unknown',
      sttAvailable: map['sttAvailable'] == true,
      aecAvailable: map['aecAvailable'] == true,
      hasMicPermission: map['hasMicPermission'] == true,
      dutchVoices: voices,
    );
  }

  final bool ttsReady;
  final bool hasBelgianVoice;
  final String activeLocale;
  final bool sttAvailable;
  final bool aecAvailable;
  final bool hasMicPermission;
  final List<String> dutchVoices;
}

class ModelPathsInfo {
  const ModelPathsInfo({
    required this.dir,
    required this.nathalieModel,
    required this.nathalieTokens,
    required this.rdhModel,
    required this.rdhTokens,
    required this.espeakDir,
    required this.whisperEncoder,
    required this.whisperDecoder,
    required this.whisperTokens,
    required this.hasNathalie,
    required this.hasRdh,
    required this.hasWhisper,
    required this.hasEspeak,
  });

  factory ModelPathsInfo.empty() => const ModelPathsInfo(
        dir: '',
        nathalieModel: '',
        nathalieTokens: '',
        rdhModel: '',
        rdhTokens: '',
        espeakDir: '',
        whisperEncoder: '',
        whisperDecoder: '',
        whisperTokens: '',
        hasNathalie: false,
        hasRdh: false,
        hasWhisper: false,
        hasEspeak: false,
      );

  factory ModelPathsInfo.fromMap(Map<Object?, Object?> map) {
    return ModelPathsInfo(
      dir: map['dir']?.toString() ?? '',
      nathalieModel: map['nathalieModel']?.toString() ?? '',
      nathalieTokens: map['nathalieTokens']?.toString() ?? '',
      rdhModel: map['rdhModel']?.toString() ?? '',
      rdhTokens: map['rdhTokens']?.toString() ?? '',
      espeakDir: map['espeakDir']?.toString() ?? '',
      whisperEncoder: map['whisperEncoder']?.toString() ?? '',
      whisperDecoder: map['whisperDecoder']?.toString() ?? '',
      whisperTokens: map['whisperTokens']?.toString() ?? '',
      hasNathalie: map['hasNathalie'] == true,
      hasRdh: map['hasRdh'] == true,
      hasWhisper: map['hasWhisper'] == true,
      hasEspeak: map['hasEspeak'] == true,
    );
  }

  final String dir;
  final String nathalieModel;
  final String nathalieTokens;
  final String rdhModel;
  final String rdhTokens;
  final String espeakDir;
  final String whisperEncoder;
  final String whisperDecoder;
  final String whisperTokens;
  final bool hasNathalie;
  final bool hasRdh;
  final bool hasWhisper;
  final bool hasEspeak;
}

class SpeechBridgeEvent {
  const SpeechBridgeEvent({
    required this.type,
    this.text = '',
    this.start = 0,
    this.end = 0,
    this.rms = 0.0,
    this.code = 0,
    this.utteranceId = '',
  });

  final String type;
  final String text;
  final int start;
  final int end;
  final double rms;
  final int code;
  final String utteranceId;
}

/// Platform bridge connecting Flutter UI to native Android MediaPlayer (bundled
/// nl-BE MP3 clips), AudioTrack (Sherpa-ONNX Belgian Piper PCM + Gemini Live),
/// TextToSpeech, SpeechRecognizer, and 16kHz PCM Mic capture.
class VlaamsAudioBridge {
  static const MethodChannel _method =
      MethodChannel('com.auravlaams.app/speech');
  static const EventChannel _speechEvents =
      EventChannel('com.auravlaams.app/speech_events');
  static const EventChannel _pcmMic =
      EventChannel('com.auravlaams.app/pcm_mic');

  StreamSubscription<dynamic>? _eventsSub;
  StreamSubscription<dynamic>? _micSub;

  final StreamController<SpeechBridgeEvent> _eventController =
      StreamController<SpeechBridgeEvent>.broadcast();
  final StreamController<Uint8List> _pcmMicController =
      StreamController<Uint8List>.broadcast();

  Stream<SpeechBridgeEvent> get events => _eventController.stream;
  Stream<Uint8List> get pcmMicStream => _pcmMicController.stream;

  bool _initialized = false;

  void initListeners() {
    if (_initialized) return;
    _initialized = true;
    try {
      _eventsSub = _speechEvents.receiveBroadcastStream().listen(
        (dynamic raw) {
          if (raw is! Map) return;
          final type = raw['type']?.toString() ?? '';
          _eventController.add(
            SpeechBridgeEvent(
              type: type,
              text: raw['text']?.toString() ?? '',
              start: (raw['start'] as num?)?.toInt() ?? 0,
              end: (raw['end'] as num?)?.toInt() ?? 0,
              rms: (raw['rms'] as num?)?.toDouble() ?? 0.0,
              code: (raw['code'] as num?)?.toInt() ?? 0,
              utteranceId: raw['id']?.toString() ?? '',
            ),
          );
        },
        onError: (_) {},
      );
    } catch (_) {
      // Safe no-op in widget tests or non-Android previews
    }
  }

  Future<SpeechCapabilities> getCapabilities() async {
    try {
      final res = await _method.invokeMethod<Map<Object?, Object?>>(
        'getCapabilities',
      );
      if (res != null) return SpeechCapabilities.fromMap(res);
    } catch (_) {}
    return SpeechCapabilities.fallback();
  }

  Future<ModelPathsInfo> prepareModels() async {
    try {
      final res = await _method.invokeMethod<Map<Object?, Object?>>(
        'prepareModels',
      );
      if (res != null) return ModelPathsInfo.fromMap(res);
    } catch (_) {}
    return ModelPathsInfo.empty();
  }

  Future<bool> ensureMicPermission() async {
    try {
      final granted = await _method.invokeMethod<bool>('requestMicPermission');
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> playAssetAudio(
    String assetPath, {
    double rate = 1.0,
    String utteranceId = 'asset',
  }) async {
    try {
      final ok = await _method.invokeMethod<bool>('playAssetAudio', {
        'assetPath': assetPath,
        'rate': rate,
        'utteranceId': utteranceId,
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> playCompletePcm(
    Uint8List pcmBytes, {
    required int sampleRate,
    String utteranceId = 'sherpa',
  }) async {
    try {
      final ok = await _method.invokeMethod<bool>('playCompletePcm', {
        'bytes': pcmBytes,
        'sampleRate': sampleRate,
        'utteranceId': utteranceId,
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> speak(
    String text, {
    double rate = 0.90,
    double pitch = 1.0,
    String utteranceId = 'aura_utt',
  }) async {
    try {
      final ok = await _method.invokeMethod<bool>('speak', {
        'text': text,
        'rate': rate,
        'pitch': pitch,
        'utteranceId': utteranceId,
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> stopSpeak() async {
    try {
      await _method.invokeMethod<bool>('stopSpeak');
    } catch (_) {}
  }

  Future<bool> startListening({String locale = 'nl-BE'}) async {
    try {
      final ok = await _method.invokeMethod<bool>('startListening', {
        'locale': locale,
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> stopListening() async {
    try {
      await _method.invokeMethod<bool>('stopListening');
    } catch (_) {}
  }

  Future<bool> startPcmStreaming() async {
    try {
      _micSub ??= _pcmMic.receiveBroadcastStream().listen(
        (dynamic chunk) {
          if (chunk is Uint8List) {
            _pcmMicController.add(chunk);
          }
        },
        onError: (_) {},
      );
      final ok = await _method.invokeMethod<bool>('startPcmMic');
      await _method.invokeMethod<bool>('startPcmPlayer', {'sampleRate': 24000});
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> startPcmMicOnly() async {
    try {
      _micSub ??= _pcmMic.receiveBroadcastStream().listen(
        (dynamic chunk) {
          if (chunk is Uint8List) {
            _pcmMicController.add(chunk);
          }
        },
        onError: (_) {},
      );
      final ok = await _method.invokeMethod<bool>('startPcmMic');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> stopPcmMicOnly() async {
    try {
      await _method.invokeMethod<bool>('stopPcmMic');
    } catch (_) {}
  }

  Future<void> stopPcmStreaming() async {
    try {
      await _method.invokeMethod<bool>('stopPcmMic');
      await _method.invokeMethod<bool>('stopPcmPlayer');
    } catch (_) {}
  }

  Future<void> playPcmChunk(Uint8List bytes) async {
    try {
      await _method.invokeMethod<bool>('playPcmChunk', {
        'bytes': bytes,
        'sampleRate': 24000,
      });
    } catch (_) {}
  }

  Future<void> flushPcmPlayer() async {
    try {
      await _method.invokeMethod<bool>('flushPcmPlayer');
    } catch (_) {}
  }

  Future<void> openTtsSettings() async {
    try {
      await _method.invokeMethod<bool>('openTtsSettings');
    } catch (_) {}
  }

  Future<void> dispose() async {
    await _eventsSub?.cancel();
    await _micSub?.cancel();
    await _eventController.close();
    await _pcmMicController.close();
  }
}
