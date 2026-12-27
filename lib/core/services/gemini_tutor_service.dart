import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../algorithms/tussentaal_decoder.dart';
import 'offline_vlaams_agent.dart';

enum LiveConnectionState { disconnected, connecting, connected, error }

/// Dual-engine Gemini AI integration for Belgian Flemish (nl-BE) coaching:
/// 1) Gemini REST (`gemini-2.5-flash`) returning structured Flemish + Standard +
///    English JSON so native Android nl-BE TTS speaks with live word sync & X-Ray.
/// 2) Gemini Live API (`BidiGenerateContent` WebSocket) for real-time 16kHz->24kHz
///    full-duplex spoken voice conversations with barge-in interruption.
class GeminiTutorService {
  GeminiTutorService({
    TussentaalDecoder? decoder,
    OfflineVlaamsAgent? offlineFallback,
  }) : _decoder = decoder ?? TussentaalDecoder(),
       _offlineFallback = offlineFallback ?? OfflineVlaamsAgent();

  final TussentaalDecoder _decoder;
  final OfflineVlaamsAgent _offlineFallback;

  static const String defaultTextModel = 'gemini-2.5-flash';
  static const String defaultLiveModel =
      'gemini-2.5-flash-native-audio-preview-12-2025';

  WebSocket? _liveSocket;
  LiveConnectionState _liveState = LiveConnectionState.disconnected;
  LiveConnectionState get liveState => _liveState;

  final StreamController<Uint8List> _audioOutController =
      StreamController<Uint8List>.broadcast();
  final StreamController<String> _transcriptController =
      StreamController<String>.broadcast();
  final StreamController<LiveConnectionState> _stateController =
      StreamController<LiveConnectionState>.broadcast();
  final StreamController<bool> _bargeInController =
      StreamController<bool>.broadcast();

  Stream<Uint8List> get liveAudioOutStream => _audioOutController.stream;
  Stream<String> get liveTranscriptStream => _transcriptController.stream;
  Stream<LiveConnectionState> get liveStateStream => _stateController.stream;
  Stream<bool> get bargeInStream => _bargeInController.stream;

  /// Builds the strict nl-BE pedagogical system prompt shared across REST & Live.
  static String buildFlemishSystemPrompt({
    required int tussentaalLevel,
    required String scenarioContext,
  }) {
    final registerDesc = switch (tussentaalLevel) {
      0 => 'Speak clear, warm Standaardnederlands as spoken in Flanders (no heavy contractions yet).',
      1 => 'Speak natural everyday Belgian Dutch with light, friendly Tussentaal (e.g., ge/gij, goeiedag, merci, alstublieft, patatten, mutualiteit).',
      _ => 'Speak authentic conversational Flemish Tussentaal (e.g., das, nie, wa, hebde, ge zijt, sebiet, ne kilo) as heard in Antwerp/Ghent markets and daily life.',
    };

    return '''
Je bent AURA, een warme, geduldige Vlaamse spraakcoach voor nieuwkomers en leerders in België (Vlaanderen).
Doelgroep: mensen die al een beetje Nederlands spreken maar gesproken Vlaams moeilijk verstaan.
Huidige context: $scenarioContext.
Taalregister: $registerDesc
Belangrijke Vlaamse focus:
- Gebruik authentieke Belgische woordenschat (patatten, ajuin, witloof, zakje, bancontact, kassaticket, mutualiteit, klever, voorschrift, spoed, doktersbriefje, tas koffie, goesting, plezant, merci, alstublieft).
- Hou je antwoorden kort en spreekbaar (max 2-3 zinnen per beurt), stel steeds één duidelijke vervolgvraag zodat de gebruiker blijft praten.
- Als de gebruiker Engels, fout Nederlands of mengtaal spreekt, antwoord bemoedigend in Vlaams en geef eventueel één subtiele upgrade.
''';
  }

  /// Sends a turn to Gemini REST API and returns a richly decoded [AgentReply].
  /// Falls back cleanly to [OfflineVlaamsAgent] if [apiKey] is empty or network fails.
  Future<AgentReply> askTutor({
    required String userText,
    required String apiKey,
    required int tussentaalLevel,
    required String scenarioContext,
    required List<({bool isUser, String text})> recentHistory,
    String textModel = defaultTextModel,
  }) async {
    final cleanKey = apiKey.trim();
    if (cleanKey.isEmpty) {
      return _offlineFallback.respond(
        userText,
        tussentaalLevel: tussentaalLevel,
        activeContext: scenarioContext,
      );
    }

    try {
      final uri = Uri.https(
        'generativelanguage.googleapis.com',
        '/v1beta/models/$textModel:generateContent',
        {'key': cleanKey},
      );

      final historyLines = recentHistory
          .take(6)
          .map((e) => '${e.isUser ? "Learner" : "AURA"}: ${e.text}')
          .join('\n');

      final prompt =
          '''
${buildFlemishSystemPrompt(tussentaalLevel: tussentaalLevel, scenarioContext: scenarioContext)}

Antwoord STRIKT als geldig JSON-object zonder markdown-hekjes met deze velden:
{
  "vlaams_reply": "korte natuurlijke Vlaamse reactie (2 zinnen max)",
  "clear_dutch": "dezelfde boodschap in duidelijk Standaardnederlands",
  "english": "Engelse vertaling voor snel begrip",
  "listening_tip": "1 korte luister- of uitspraaktip (Engels of simpel NL)",
  "natural_upgrade": "optionele vriendelijke verbetering als de leerder iets onnatuurlijks zei, anders lege string"
}

Recente dialoog:
$historyLines
Learner: $userText
''';

      final payloadBody = jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt},
            ],
          },
        ],
        'generationConfig': {
          'temperature': 0.65,
          'responseMimeType': 'application/json',
        },
      });

      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 12);
      try {
        final req = await client.postUrl(uri);
        req.headers.contentType = ContentType.json;
        req.write(payloadBody);
        final res = await req.close().timeout(const Duration(seconds: 15));
        final bodyStr = await utf8.decodeStream(res);

        if (res.statusCode >= 200 && res.statusCode < 300) {
          final root = jsonDecode(bodyStr) as Map<String, dynamic>;
          final candidates = root['candidates'] as List<dynamic>?;
          final firstCand = (candidates != null && candidates.isNotEmpty)
              ? candidates.first as Map<String, dynamic>?
              : null;
          final parts = firstCand?['content']?['parts'] as List<dynamic>?;
          final firstPart = (parts != null && parts.isNotEmpty)
              ? parts.first as Map<String, dynamic>?
              : null;
          final rawText = firstPart?['text'] as String? ?? '';
          final parsed = _tryParseJsonMap(rawText);
          if (parsed != null) {
            final vlaams = (parsed['vlaams_reply'] as String? ?? '').trim();
            final clear = (parsed['clear_dutch'] as String? ?? vlaams).trim();
            final eng = (parsed['english'] as String? ?? '').trim();
            final tip = (parsed['listening_tip'] as String? ?? '').trim();
            final upgrade = (parsed['natural_upgrade'] as String? ?? '').trim();

            if (vlaams.isNotEmpty) {
              return AgentReply(
                vlaamsText: vlaams,
                clearDutch: clear,
                englishTranslation: eng,
                coachingTip: tip.isNotEmpty ? tip : 'Tap any word in the bubble to see Tussentaal reductions.',
                decoded: _decoder.decode(
                  vlaams,
                  knownClearDutch: clear,
                  knownEnglish: eng,
                ),
                sourceTag: 'gemini-ai',
                naturalUpgrade: upgrade.isEmpty ? null : upgrade,
              );
            }
          }
        }
      } finally {
        client.close();
      }
    } catch (_) {
      // Graceful automatic fallback to offline Flemish engine
    }

    return _offlineFallback.respond(
      userText,
      tussentaalLevel: tussentaalLevel,
      activeContext: scenarioContext,
    );
  }

  /// Opens a real-time bidirectional Gemini Live Audio WebSocket session.
  Future<bool> connectLiveSession({
    required String apiKey,
    required int tussentaalLevel,
    required String scenarioContext,
    String liveModel = defaultLiveModel,
    String voiceName = 'Aoede',
  }) async {
    final cleanKey = apiKey.trim();
    if (cleanKey.isEmpty) {
      _setLiveState(LiveConnectionState.error);
      return false;
    }

    await disconnectLiveSession();
    _setLiveState(LiveConnectionState.connecting);

    try {
      final url =
          'wss://generativelanguage.googleapis.com/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent?key=$cleanKey';
      _liveSocket = await WebSocket.connect(url)
          .timeout(const Duration(seconds: 12));

      _liveSocket!.listen(
        _handleLiveServerMessage,
        onError: (_) => _setLiveState(LiveConnectionState.error),
        onDone: () {
          if (_liveState != LiveConnectionState.disconnected) {
            _setLiveState(LiveConnectionState.disconnected);
          }
        },
      );

      final setupFrame = {
        'setup': {
          'model': 'models/$liveModel',
          'generationConfig': {
            'responseModalities': ['AUDIO'],
            'speechConfig': {
              'voiceConfig': {
                'prebuiltVoiceConfig': {'voiceName': voiceName},
              },
            },
          },
          'outputAudioTranscription': {},
          'systemInstruction': {
            'parts': [
              {
                'text':
                    '${buildFlemishSystemPrompt(tussentaalLevel: tussentaalLevel, scenarioContext: scenarioContext)}\nSpreek met een zachte, warme Vlaamse (Belgisch-Nederlandse) intonatie en zachte G.',
              },
            ],
          },
        },
      };
      _liveSocket!.add(jsonEncode(setupFrame));
      _setLiveState(LiveConnectionState.connected);
      return true;
    } catch (_) {
      _setLiveState(LiveConnectionState.error);
      return false;
    }
  }

  /// Sends raw 16kHz mono PCM16 microphone audio bytes over the Live WebSocket.
  void sendMicPcmChunk(Uint8List pcmBytes) {
    final ws = _liveSocket;
    if (ws == null || _liveState != LiveConnectionState.connected) return;
    if (pcmBytes.isEmpty) return;

    ws.add(
      jsonEncode({
        'realtimeInput': {
          'mediaChunks': [
            {
              'mimeType': 'audio/pcm;rate=16000',
              'data': base64Encode(pcmBytes),
            },
          ],
        },
      }),
    );
  }

  /// Sends an explicit text prompt into the active Live audio session.
  void sendLiveTextPrompt(String text) {
    final ws = _liveSocket;
    if (ws == null || _liveState != LiveConnectionState.connected) return;
    ws.add(
      jsonEncode({
        'clientContent': {
          'turns': [
            {
              'role': 'user',
              'parts': [
                {'text': text},
              ],
            },
          ],
          'turnComplete': true,
        },
      }),
    );
  }

  Future<void> disconnectLiveSession() async {
    _setLiveState(LiveConnectionState.disconnected);
    try {
      await _liveSocket?.close();
    } catch (_) {}
    _liveSocket = null;
  }

  void _handleLiveServerMessage(dynamic raw) {
    try {
      final str = raw is String ? raw : utf8.decode(raw as List<int>);
      final map = jsonDecode(str) as Map<String, dynamic>;

      final serverContent = map['serverContent'] as Map<String, dynamic>?;
      if (serverContent == null) return;

      if (serverContent['interrupted'] == true) {
        _bargeInController.add(true);
      }

      final outputTx =
          serverContent['outputTranscription'] as Map<String, dynamic>?;
      final txText = outputTx?['text'] as String?;
      if (txText != null && txText.isNotEmpty) {
        _transcriptController.add(txText);
      }

      final parts = serverContent['modelTurn']?['parts'] as List<dynamic>?;
      if (parts != null) {
        for (final p in parts) {
          if (p is! Map<String, dynamic>) continue;
          final inline = p['inlineData'] as Map<String, dynamic>?;
          if (inline != null &&
              (inline['mimeType']?.toString().contains('audio/pcm') ?? false)) {
            final b64 = inline['data'] as String?;
            if (b64 != null && b64.isNotEmpty) {
              _audioOutController.add(base64Decode(b64));
            }
          }
          final textPart = p['text'] as String?;
          if (textPart != null && textPart.isNotEmpty) {
            _transcriptController.add(textPart);
          }
        }
      }
    } catch (_) {
      // Ignore malformed/control frames gracefully
    }
  }

  void _setLiveState(LiveConnectionState state) {
    _liveState = state;
    if (!_stateController.isClosed) {
      _stateController.add(state);
    }
  }

  Map<String, dynamic>? _tryParseJsonMap(String raw) {
    var cleaned = raw.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```(?:json)?'), '')
          .replaceFirst(RegExp(r'```$'), '')
          .trim();
    }
    try {
      final decoded = jsonDecode(cleaned);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return null;
  }

  Future<void> dispose() async {
    await disconnectLiveSession();
    await _audioOutController.close();
    await _transcriptController.close();
    await _stateController.close();
    await _bargeInController.close();
  }
}
