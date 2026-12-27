import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa_onnx;

import 'vlaams_audio_bridge.dart';

enum BelgianVoiceProfile { nathalieFemale, rdhMale }

/// Manages bundled Belgian Flemish MP3 clips (assets/audio/manifest.json) plus
/// on-device Sherpa-ONNX Belgian Piper neural TTS (Nathalie & RDH) and
/// on-device Whisper Dutch speech recognition fallback.
class SherpaSpeechEngine {
  SherpaSpeechEngine(this._bridge);

  final VlaamsAudioBridge _bridge;

  Map<String, ({String? normal, String? slow})> _audioManifest = const {};
  ModelPathsInfo _paths = ModelPathsInfo.empty();

  bool _bindingsInitialized = false;
  bool _isPreparing = false;
  BelgianVoiceProfile _activeVoice = BelgianVoiceProfile.nathalieFemale;
  sherpa_onnx.OfflineTts? _tts;
  sherpa_onnx.OfflineRecognizer? _whisper;

  bool get hasBundledManifest => _audioManifest.isNotEmpty;
  bool get hasNeuralTts => _tts != null;
  bool get hasOfflineWhisper => _paths.hasWhisper;
  BelgianVoiceProfile get activeVoice => _activeVoice;
  ModelPathsInfo get paths => _paths;

  Future<void> initialize() async {
    await _loadAudioManifest();
    if (_isPreparing) return;
    _isPreparing = true;
    try {
      _paths = await _bridge.prepareModels();
      if (_paths.hasNathalie || _paths.hasRdh || _paths.hasWhisper) {
        try {
          sherpa_onnx.initBindings();
          _bindingsInitialized = true;
        } catch (_) {
          _bindingsInitialized = false;
        }
      }
      if (_bindingsInitialized) {
        _initActiveTts(_activeVoice);
      }
    } catch (_) {
      // Safe fallback on non-Android or test environments
    } finally {
      _isPreparing = false;
    }
  }

  Future<void> _loadAudioManifest() async {
    try {
      final raw = await rootBundle.loadString('assets/audio/manifest.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _audioManifest = {
        for (final entry in decoded.entries)
          if (entry.value is Map)
            entry.key.trim(): (
              normal: (entry.value as Map)['normal']?.toString(),
              slow: (entry.value as Map)['slow']?.toString(),
            ),
      };
    } catch (_) {
      _audioManifest = const {};
    }
  }

  void setVoiceProfile(BelgianVoiceProfile profile) {
    if (_activeVoice == profile && _tts != null) return;
    _activeVoice = profile;
    if (_bindingsInitialized) {
      _initActiveTts(profile);
    }
  }

  void _initActiveTts(BelgianVoiceProfile profile) {
    try {
      _tts?.free();
    } catch (_) {}
    _tts = null;

    if (!_paths.hasEspeak) return;
    final useRdh = profile == BelgianVoiceProfile.rdhMale && _paths.hasRdh;
    final modelPath = useRdh
        ? _paths.rdhModel
        : (_paths.hasNathalie ? _paths.nathalieModel : _paths.rdhModel);
    final tokensPath = useRdh
        ? _paths.rdhTokens
        : (_paths.hasNathalie ? _paths.nathalieTokens : _paths.rdhTokens);
    if (modelPath.isEmpty || tokensPath.isEmpty) return;

    try {
      final config = sherpa_onnx.OfflineTtsConfig(
        model: sherpa_onnx.OfflineTtsModelConfig(
          vits: sherpa_onnx.OfflineTtsVitsModelConfig(
            model: modelPath,
            tokens: tokensPath,
            dataDir: _paths.espeakDir,
          ),
          numThreads: 2,
          debug: false,
          provider: 'cpu',
        ),
      );
      _tts = sherpa_onnx.OfflineTts(config);
    } catch (_) {
      _tts = null;
    }
  }

  /// Plays [text] using the highest-quality Belgian Flemish source available:
  /// 1) Pre-rendered nl-BE studio MP3 from assets/audio/manifest.json
  /// 2) On-device Sherpa-ONNX Piper Belgian neural TTS (Nathalie / RDH)
  /// 3) Native Android TextToSpeech fallback
  Future<bool> speakBelgian(
    String text, {
    double rate = 0.90,
    String utteranceId = 'aura',
  }) async {
    final clean = text.trim();
    if (clean.isEmpty) return false;

    // 1. Pre-rendered Belgian MP3 clip (instant & studio quality)
    final manifestEntry = _audioManifest[clean];
    if (manifestEntry != null) {
      final wantSlow = rate < 0.82;
      final path = wantSlow
          ? (manifestEntry.slow ?? manifestEntry.normal)
          : (manifestEntry.normal ?? manifestEntry.slow);
      if (path != null && path.isNotEmpty) {
        final relativeSpeed = wantSlow
            ? (rate / 0.75).clamp(0.85, 1.15)
            : rate.clamp(0.75, 1.20);
        final played = await _bridge.playAssetAudio(
          path,
          rate: relativeSpeed,
          utteranceId: utteranceId,
        );
        if (played) return true;
      }
    }

    // 2. Embedded on-device Piper Belgian neural TTS (works for ANY dynamic AI text)
    final engine = _tts;
    if (engine != null) {
      try {
        final generated = engine.generate(
          text: clean,
          sid: 0,
          speed: rate.clamp(0.65, 1.25),
        );
        if (generated.samples.isNotEmpty && generated.sampleRate > 0) {
          final pcm16 = _float32ToPcm16(generated.samples);
          final played = await _bridge.playCompletePcm(
            pcm16,
            sampleRate: generated.sampleRate,
            utteranceId: utteranceId,
          );
          if (played) return true;
        }
      } catch (_) {}
    }

    // 3. System Android TTS fallback
    return _bridge.speak(clean, rate: rate, utteranceId: utteranceId);
  }

  /// Offline Whisper Dutch transcription fallback from captured 16kHz PCM16 audio.
  Future<String> transcribeDutchPcm16(Uint8List pcm16Bytes) async {
    if (!_bindingsInitialized ||
        !_paths.hasWhisper ||
        pcm16Bytes.length < 3200) {
      return '';
    }
    final floatSamples = _pcm16ToFloat32(pcm16Bytes);
    final encoder = _paths.whisperEncoder;
    final decoder = _paths.whisperDecoder;
    final tokens = _paths.whisperTokens;

    try {
      // Run Whisper decoding inside a background Isolate so UI stays 60fps.
      return await Isolate.run(() {
        sherpa_onnx.initBindings();
        final rec = sherpa_onnx.OfflineRecognizer(
          sherpa_onnx.OfflineRecognizerConfig(
            model: sherpa_onnx.OfflineModelConfig(
              whisper: sherpa_onnx.OfflineWhisperModelConfig(
                encoder: encoder,
                decoder: decoder,
                language: 'nl',
                task: 'transcribe',
              ),
              tokens: tokens,
              modelType: 'whisper',
              numThreads: 2,
              debug: false,
            ),
          ),
        );
        try {
          final stream = rec.createStream();
          try {
            stream.acceptWaveform(samples: floatSamples, sampleRate: 16000);
            rec.decode(stream);
            return rec.getResult(stream).text.trim();
          } finally {
            stream.free();
          }
        } finally {
          rec.free();
        }
      });
    } catch (_) {
      return '';
    }
  }

  static Uint8List _float32ToPcm16(Float32List samples) {
    final out = Uint8List(samples.length * 2);
    final view = ByteData.view(out.buffer);
    for (int i = 0; i < samples.length; i++) {
      final clamped = samples[i].clamp(-1.0, 1.0);
      final s16 = (clamped * 32767.0).round();
      view.setInt16(i * 2, s16, Endian.little);
    }
    return out;
  }

  static Float32List _pcm16ToFloat32(Uint8List bytes) {
    final count = bytes.length ~/ 2;
    final out = Float32List(count);
    final view = ByteData.sublistView(bytes);
    for (int i = 0; i < count; i++) {
      final s16 = view.getInt16(i * 2, Endian.little);
      out[i] = s16 / 32768.0;
    }
    return out;
  }

  void dispose() {
    try {
      _tts?.free();
      _whisper?.free();
    } catch (_) {}
    _tts = null;
    _whisper = null;
  }
}
