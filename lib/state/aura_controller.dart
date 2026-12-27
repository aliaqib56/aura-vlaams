import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/algorithms/fsrs_engine.dart';
import '../core/algorithms/scaffolding_engine.dart';
import '../core/algorithms/tussentaal_decoder.dart';
import '../core/data/scenarios_data.dart';
import '../core/data/vlaams_corpus.dart';
import '../core/models/vlaams_models.dart';
import '../core/services/gemini_tutor_service.dart';
import '../core/services/offline_vlaams_agent.dart';
import '../platform/vlaams_audio_bridge.dart';
import '../ui/widgets/aura_orb_painter.dart';

class AuraController extends ChangeNotifier {
  AuraController({
    VlaamsAudioBridge? audioBridge,
    GeminiTutorService? geminiService,
    OfflineVlaamsAgent? offlineAgent,
    TussentaalDecoder? decoder,
    FsrsEngine? fsrs,
    ScaffoldingEngine? scaffolding,
  })  : _audio = audioBridge ?? VlaamsAudioBridge(),
        _gemini = geminiService ?? GeminiTutorService(),
        _offline = offlineAgent ?? OfflineVlaamsAgent(),
        _decoder = decoder ?? TussentaalDecoder(),
        _fsrs = fsrs ?? FsrsEngine(),
        _scaffolding = scaffolding ?? ScaffoldingEngine();

  final VlaamsAudioBridge _audio;
  final GeminiTutorService _gemini;
  final OfflineVlaamsAgent _offline;
  final TussentaalDecoder _decoder;
  final FsrsEngine _fsrs;
  final ScaffoldingEngine _scaffolding;

  static const _prefsKeyState = 'aura_vlaams_state_v1';

  StreamSubscription<SpeechBridgeEvent>? _speechSub;
  StreamSubscription<Uint8List>? _micPcmSub;
  StreamSubscription<Uint8List>? _liveOutSub;
  StreamSubscription<String>? _liveTxSub;
  StreamSubscription<LiveConnectionState>? _liveStateSub;
  StreamSubscription<bool>? _bargeInSub;

  SpeechCapabilities capabilities = SpeechCapabilities.fallback();
  LiveConnectionState liveConnectionState = LiveConnectionState.disconnected;

  bool isInitialized = false;
  bool darkMode = true;
  bool liveFullDuplexMode = false;
  bool isListening = false;
  bool isSpeaking = false;
  bool isThinking = false;
  bool showEnglishHints = true;
  bool showXrayOverlay = true;

  double speechRate = 0.88;
  int tussentaalLevel = 1; // 0=Klaar, 1=Licht Vlaams, 2=Echt Vlaams
  double micEnergy = 0.0;
  String partialTranscript = '';
  String activeContext = 'vrij';
  String geminiApiKey = '';
  String lastScaffoldingNote = 'Adaptief tempo klaar voor Vlaamse spreektaal.';

  String activeTtsMessageId = '';
  int highlightStart = -1;
  int highlightEnd = -1;

  int totalTurnsPracticed = 0;
  Set<String> completedScenarios = <String>{};
  Map<String, FsrsCardState> fsrsStates = <String, FsrsCardState>{};
  final List<ChatTurn> messages = <ChatTurn>[];

  Future<void> initialize() async {
    if (isInitialized) return;
    _audio.initListeners();
    _bindStreams();
    await _loadPrefs();
    capabilities = await _audio.getCapabilities();

    if (messages.isEmpty) {
      const welcome =
          "Goeiedag! Ik ben AURA, uw Vlaamse spraakcoach. Waarover wilt ge vandaag babbelen: de markt, het ziekenhuis, of gewoon vrij oefenen?";
      messages.add(
        ChatTurn(
          id: 'welcome_1',
          isUser: false,
          text: welcome,
          timestampIso: DateTime.now().toIso8601String(),
          sourceTag: 'aura-init',
          decoded: _decoder.decode(
            welcome,
            knownClearDutch:
                'Goedendag! Ik ben AURA, uw Vlaamse spraakcoach. Waarover wilt u vandaag praten: de markt, het ziekenhuis of gewoon vrij oefenen?',
            knownEnglish:
                'Good day! I am AURA, your Flemish voice coach. What would you like to chat about today: the market, the hospital, or free practice?',
          ),
          englishHint:
              'Good day! I am AURA, your Flemish voice coach. What would you like to chat about today?',
          coachingTip:
              'Tap the Orb to talk, or tap any gold/teal word above to see how Flemish Tussentaal works.',
        ),
      );
    }

    isInitialized = true;
    notifyListeners();
  }

  void _bindStreams() {
    _speechSub = _audio.events.listen((event) {
      switch (event.type) {
        case 'tts_init':
          _refreshCapabilities();
        case 'tts_start':
          isSpeaking = true;
          activeTtsMessageId = event.utteranceId;
          highlightStart = -1;
          highlightEnd = -1;
          notifyListeners();
        case 'tts_range':
          activeTtsMessageId = event.utteranceId;
          highlightStart = event.start;
          highlightEnd = event.end;
          notifyListeners();
        case 'tts_done':
        case 'tts_error':
          isSpeaking = false;
          highlightStart = -1;
          highlightEnd = -1;
          notifyListeners();
        case 'stt_ready':
          isListening = true;
          partialTranscript = '';
          notifyListeners();
        case 'stt_rms':
          micEnergy = ((event.rms + 2.0) / 12.0).clamp(0.0, 1.0);
          notifyListeners();
        case 'stt_partial':
          partialTranscript = event.text;
          notifyListeners();
        case 'stt_end':
          isListening = false;
          micEnergy = 0.0;
          notifyListeners();
        case 'stt_result':
          isListening = false;
          micEnergy = 0.0;
          final spoken = event.text.trim();
          partialTranscript = '';
          notifyListeners();
          if (spoken.isNotEmpty) {
            sendUserMessage(spoken);
          }
        case 'stt_error':
          isListening = false;
          micEnergy = 0.0;
          partialTranscript = '';
          notifyListeners();
      }
    });

    _micPcmSub = _audio.pcmMicStream.listen((bytes) {
      _gemini.sendMicPcmChunk(bytes);
      // Estimate simple audio energy from PCM16 amplitude
      if (bytes.length >= 4) {
        int peak = 0;
        for (int i = 0; i + 1 < bytes.length; i += 8) {
          final sample = (bytes[i + 1] << 8) | (bytes[i] & 0xFF);
          final signed = sample > 32767 ? sample - 65536 : sample;
          final abs = signed.abs();
          if (abs > peak) peak = abs;
        }
        micEnergy = (peak / 12000.0).clamp(0.0, 1.0);
        notifyListeners();
      }
    });

    _liveOutSub = _gemini.liveAudioOutStream.listen((pcmBytes) {
      isSpeaking = true;
      _audio.playPcmChunk(pcmBytes);
      notifyListeners();
    });

    _liveTxSub = _gemini.liveTranscriptStream.listen((delta) {
      _appendLiveTranscriptDelta(delta);
    });

    _liveStateSub = _gemini.liveStateStream.listen((st) {
      liveConnectionState = st;
      if (st != LiveConnectionState.connected) {
        isSpeaking = false;
      }
      notifyListeners();
    });

    _bargeInSub = _gemini.bargeInStream.listen((_) {
      isSpeaking = false;
      _audio.flushPcmPlayer();
      notifyListeners();
    });
  }

  Future<void> _refreshCapabilities() async {
    capabilities = await _audio.getCapabilities();
    notifyListeners();
  }

  OrbVisualState get orbState {
    if (liveFullDuplexMode &&
        liveConnectionState == LiveConnectionState.connected) {
      return OrbVisualState.liveFullDuplex;
    }
    if (isThinking) return OrbVisualState.thinking;
    if (isSpeaking) return OrbVisualState.speaking;
    if (isListening) return OrbVisualState.listening;
    return OrbVisualState.idle;
  }

  String get orbCaption {
    if (liveFullDuplexMode &&
        liveConnectionState == LiveConnectionState.connected) {
      return 'Live Gemini Stem actief • Spreek vrij (tik om te stoppen)';
    }
    if (isThinking) return 'AURA denkt na in Vlaams...';
    if (isSpeaking) return 'Luister naar Vlaams • Tik om te onderbreken';
    if (isListening) return 'Ik luister in Vlaams (nl-BE)...';
    return 'Tik op de Orb om te spreken';
  }

  Future<void> onOrbTapped() async {
    if (liveFullDuplexMode && geminiApiKey.trim().isNotEmpty) {
      if (liveConnectionState == LiveConnectionState.connected) {
        await stopLiveFullDuplex();
      } else {
        await startLiveFullDuplex();
      }
      return;
    }

    if (isSpeaking) {
      await _audio.stopSpeak();
      isSpeaking = false;
      notifyListeners();
      return;
    }

    if (isListening) {
      await _audio.stopListening();
      isListening = false;
      notifyListeners();
      return;
    }

    final ok = await _audio.ensureMicPermission();
    capabilities = await _audio.getCapabilities();
    if (!ok) {
      notifyListeners();
      return;
    }
    await _audio.startListening(locale: 'nl-BE');
  }

  Future<bool> startLiveFullDuplex() async {
    if (geminiApiKey.trim().isEmpty) return false;
    final micOk = await _audio.ensureMicPermission();
    if (!micOk) return false;

    final connected = await _gemini.connectLiveSession(
      apiKey: geminiApiKey,
      tussentaalLevel: tussentaalLevel,
      scenarioContext: activeContext,
    );
    if (!connected) return false;

    await _audio.startPcmStreaming();
    liveFullDuplexMode = true;
    notifyListeners();
    return true;
  }

  Future<void> stopLiveFullDuplex() async {
    liveFullDuplexMode = false;
    await _audio.stopPcmStreaming();
    await _gemini.disconnectLiveSession();
    notifyListeners();
  }

  Future<void> sendUserMessage(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty) return;

    if (liveFullDuplexMode &&
        liveConnectionState == LiveConnectionState.connected) {
      messages.add(
        ChatTurn(
          id: 'u_${DateTime.now().millisecondsSinceEpoch}',
          isUser: true,
          text: text,
          timestampIso: DateTime.now().toIso8601String(),
          sourceTag: 'live-text',
        ),
      );
      _gemini.sendLiveTextPrompt(text);
      notifyListeners();
      return;
    }

    final userId = 'u_${DateTime.now().millisecondsSinceEpoch}';
    messages.add(
      ChatTurn(
        id: userId,
        isUser: true,
        text: text,
        timestampIso: DateTime.now().toIso8601String(),
        sourceTag: 'user',
      ),
    );
    isThinking = true;
    totalTurnsPracticed += 1;
    notifyListeners();

    final tutorHistory = messages.where((m) => !m.isUser).toList();
    final lastTutor = tutorHistory.isNotEmpty ? tutorHistory.last.text : null;

    AgentReply reply;
    if (geminiApiKey.trim().isNotEmpty) {
      final history = messages
          .where((m) => m.id != userId)
          .map((m) => (isUser: m.isUser, text: m.text))
          .toList()
          .reversed
          .take(6)
          .toList();
      reply = await _gemini.askTutor(
        userText: text,
        apiKey: geminiApiKey,
        tussentaalLevel: tussentaalLevel,
        scenarioContext: activeContext,
        recentHistory: history,
      );
    } else {
      reply = _offline.respond(
        text,
        tussentaalLevel: tussentaalLevel,
        activeContext: activeContext,
        lastTutorSentence: lastTutor,
      );
    }

    final tutorMsgId = 'a_${DateTime.now().millisecondsSinceEpoch}';
    messages.add(
      ChatTurn(
        id: tutorMsgId,
        isUser: false,
        text: reply.vlaamsText,
        timestampIso: DateTime.now().toIso8601String(),
        sourceTag: reply.sourceTag,
        decoded: reply.decoded,
        englishHint: reply.englishTranslation,
        naturalUpgrade: reply.naturalUpgrade,
        coachingTip: reply.coachingTip,
      ),
    );
    isThinking = false;
    notifyListeners();

    await _savePrefs();
    await speakText(reply.vlaamsText, messageId: tutorMsgId);
  }

  Future<void> speakText(
    String text, {
    double? overrideRate,
    String messageId = 'generic',
  }) async {
    final rate = (overrideRate ?? speechRate).clamp(0.60, 1.25);
    await _audio.speak(text, rate: rate, utteranceId: messageId);
  }

  Future<void> triggerAcousticZoom(
    DecodedSentence sentence,
    int step, {
    String messageId = 'zoom',
  }) async {
    final rec = _scaffolding.recordOutcome(
      ListeningOutcome.requestedSlowOrXray,
    );
    speechRate = rec.speechRate;
    tussentaalLevel = rec.tussentaalLevel;
    lastScaffoldingNote = rec.reason;
    showXrayOverlay = true;
    notifyListeners();

    final zoom = _scaffolding.buildZoomStep(step, sentence);
    await speakText(
      zoom.textToSpeak,
      overrideRate: zoom.speechRate,
      messageId: messageId,
    );
    await _savePrefs();
  }

  void markUnderstoodQuickly() {
    final rec = _scaffolding.recordOutcome(
      ListeningOutcome.understoodQuickly,
    );
    speechRate = rec.speechRate;
    tussentaalLevel = rec.tussentaalLevel;
    lastScaffoldingNote = rec.reason;
    notifyListeners();
    _savePrefs();
  }

  void setContext(String contextName) {
    activeContext = contextName;
    notifyListeners();
  }

  void setSpeechRate(double rate) {
    speechRate = rate.clamp(0.65, 1.15);
    notifyListeners();
    _savePrefs();
  }

  void setTussentaalLevel(int level) {
    tussentaalLevel = level.clamp(0, 2);
    notifyListeners();
    _savePrefs();
  }

  void toggleTheme() {
    darkMode = !darkMode;
    notifyListeners();
    _savePrefs();
  }

  void toggleEnglishHints() {
    showEnglishHints = !showEnglishHints;
    notifyListeners();
  }

  void toggleXrayOverlay() {
    showXrayOverlay = !showXrayOverlay;
    notifyListeners();
  }

  Future<void> setGeminiApiKey(String key) async {
    geminiApiKey = key.trim();
    if (geminiApiKey.isEmpty && liveFullDuplexMode) {
      await stopLiveFullDuplex();
    }
    notifyListeners();
    await _savePrefs();
  }

  Future<void> setLiveFullDuplexEnabled(bool enabled) async {
    if (!enabled) {
      await stopLiveFullDuplex();
      return;
    }
    await startLiveFullDuplex();
  }

  void rateListeningCard(String cardId, FsrsRating rating) {
    final current = fsrsStates[cardId] ?? FsrsCardState.initial(cardId);
    final updated = _fsrs.review(current, rating);
    fsrsStates[cardId] = updated;

    final outcome = switch (rating) {
      FsrsRating.again => ListeningOutcome.missedCheck,
      FsrsRating.hard => ListeningOutcome.understoodAfterReplay,
      FsrsRating.good => ListeningOutcome.understoodQuickly,
      FsrsRating.easy => ListeningOutcome.understoodQuickly,
    };
    final rec = _scaffolding.recordOutcome(outcome);
    lastScaffoldingNote = rec.reason;
    totalTurnsPracticed += 1;
    notifyListeners();
    _savePrefs();
  }

  void markScenarioCompleted(String scenarioId) {
    completedScenarios.add(scenarioId);
    totalTurnsPracticed += 1;
    notifyListeners();
    _savePrefs();
  }

  List<ListeningCard> get prioritizedQuizQueue {
    return _fsrs.selectPriorityQueue(
      VlaamsCorpus.listeningDeck,
      fsrsStates,
      limit: VlaamsCorpus.listeningDeck.length,
    );
  }

  double domainMastery(ScenarioDomain domain) {
    final cards = VlaamsCorpus.listeningDeck.where((c) => c.domain == domain);
    final fsrsPct = _fsrs.domainMasteryPercent(cards, fsrsStates, DateTime.now().toUtc());
    final matchingScenarios =
        ScenariosData.all.where((s) => s.domain == domain && completedScenarios.contains(s.id));
    final bonus = matchingScenarios.isNotEmpty ? 28.0 : 0.0;
    return (fsrsPct + bonus).clamp(0.0, 100.0);
  }

  Future<void> openAndroidTtsSettings() => _audio.openTtsSettings();

  void _appendLiveTranscriptDelta(String delta) {
    if (delta.trim().isEmpty) return;
    if (messages.isNotEmpty &&
        !messages.last.isUser &&
        messages.last.sourceTag == 'gemini-live') {
      final combined = '${messages.last.text}$delta';
      messages[messages.length - 1] = ChatTurn(
        id: messages.last.id,
        isUser: false,
        text: combined,
        timestampIso: messages.last.timestampIso,
        sourceTag: 'gemini-live',
        decoded: _decoder.decode(combined),
      );
    } else {
      messages.add(
        ChatTurn(
          id: 'live_${DateTime.now().millisecondsSinceEpoch}',
          isUser: false,
          text: delta,
          timestampIso: DateTime.now().toIso8601String(),
          sourceTag: 'gemini-live',
          decoded: _decoder.decode(delta),
        ),
      );
    }
    notifyListeners();
  }

  Future<void> _loadPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKeyState);
      if (raw == null || raw.isEmpty) return;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      darkMode = map['darkMode'] as bool? ?? true;
      speechRate = (map['speechRate'] as num?)?.toDouble() ?? 0.88;
      tussentaalLevel = map['tussentaalLevel'] as int? ?? 1;
      geminiApiKey = map['geminiApiKey'] as String? ?? '';
      totalTurnsPracticed = map['totalTurnsPracticed'] as int? ?? 0;

      final done = map['completedScenarios'] as List<dynamic>? ?? const [];
      completedScenarios = done.map((e) => e.toString()).toSet();

      final rawFsrs = map['fsrsStates'] as Map<String, dynamic>? ?? const {};
      fsrsStates = {
        for (final entry in rawFsrs.entries)
          entry.key: FsrsCardState.fromJson(entry.value as Map<String, dynamic>),
      };
    } catch (_) {}
  }

  Future<void> _savePrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = {
        'darkMode': darkMode,
        'speechRate': speechRate,
        'tussentaalLevel': tussentaalLevel,
        'geminiApiKey': geminiApiKey,
        'totalTurnsPracticed': totalTurnsPracticed,
        'completedScenarios': completedScenarios.toList(),
        'fsrsStates': {
          for (final entry in fsrsStates.entries) entry.key: entry.value.toJson(),
        },
      };
      await prefs.setString(_prefsKeyState, jsonEncode(payload));
    } catch (_) {}
  }

  @override
  void dispose() {
    _speechSub?.cancel();
    _micPcmSub?.cancel();
    _liveOutSub?.cancel();
    _liveTxSub?.cancel();
    _liveStateSub?.cancel();
    _bargeInSub?.cancel();
    _audio.dispose();
    _gemini.dispose();
    super.dispose();
  }
}
