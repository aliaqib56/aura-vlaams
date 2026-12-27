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
import '../core/models/duolingo_models.dart';
import '../core/models/vlaams_models.dart';
import '../core/services/gemini_tutor_service.dart';
import '../core/services/offline_vlaams_agent.dart';
import '../core/services/online_vlaams_ai_service.dart';
import '../platform/sherpa_speech_engine.dart';
import '../platform/vlaams_audio_bridge.dart';
import '../ui/widgets/aura_orb_painter.dart';

class AuraController extends ChangeNotifier {
  AuraController({
    VlaamsAudioBridge? audioBridge,
    GeminiTutorService? geminiService,
    OfflineVlaamsAgent? offlineAgent,
    OnlineVlaamsAiService? onlineAi,
    SherpaSpeechEngine? sherpaEngine,
    TussentaalDecoder? decoder,
    FsrsEngine? fsrs,
    ScaffoldingEngine? scaffolding,
  }) : _audio = audioBridge ?? VlaamsAudioBridge(),
       _gemini = geminiService ?? GeminiTutorService(),
       _offline = offlineAgent ?? OfflineVlaamsAgent(),
       _decoder = decoder ?? TussentaalDecoder(),
       _fsrs = fsrs ?? FsrsEngine(),
       _scaffolding = scaffolding ?? ScaffoldingEngine() {
    _sherpa = sherpaEngine ?? SherpaSpeechEngine(_audio);
    _onlineAi =
        onlineAi ??
        OnlineVlaamsAiService(
          decoder: _decoder,
          offlineAgent: _offline,
          geminiService: _gemini,
        );
  }

  final VlaamsAudioBridge _audio;
  final GeminiTutorService _gemini;
  final OfflineVlaamsAgent _offline;
  late final OnlineVlaamsAiService _onlineAi;
  late final SherpaSpeechEngine _sherpa;
  final TussentaalDecoder _decoder;
  final FsrsEngine _fsrs;
  final ScaffoldingEngine _scaffolding;

  static const _prefsKeyState = 'aura_vlaams_state_v2';

  StreamSubscription<SpeechBridgeEvent>? _speechSub;
  StreamSubscription<Uint8List>? _micPcmSub;
  StreamSubscription<Uint8List>? _liveOutSub;
  StreamSubscription<String>? _liveTxSub;
  StreamSubscription<LiveConnectionState>? _liveStateSub;
  StreamSubscription<bool>? _bargeInSub;

  SpeechCapabilities capabilities = SpeechCapabilities.fallback();
  LiveConnectionState liveConnectionState = LiveConnectionState.disconnected;

  bool isInitialized = false;
  bool darkMode =
      false; // Crisp high-contrast daylight mode by default for 70+ readability
  bool liveFullDuplexMode = false;
  bool continuousVoiceMode = true; // Siri / Gemini Live auto-listen loop
  bool isListening = false;
  bool isWhisperCapture = false;
  bool isSpeaking = false;
  bool isThinking = false;
  bool showEnglishHints = true;
  bool showXrayOverlay = true;
  bool _pendingAutoFollowUp = false;
  bool _sttRetriedNl = false;

  TextScalePreset textScalePreset = TextScalePreset.large; // Friendly default
  double speechRate = 0.88;
  int tussentaalLevel = 1; // 0=Klaar, 1=Licht Vlaams, 2=Echt Vlaams
  double micEnergy = 0.0;
  String partialTranscript = '';
  String voiceErrorBanner = '';
  String activeContext = 'vrij';
  String geminiApiKey = '';
  String lastScaffoldingNote =
      'Druk op de microfoon en spreek rustig Nederlands.';

  String activeTtsMessageId = '';
  int highlightStart = -1;
  int highlightEnd = -1;
  int activeTabIndex = 0;

  int xpPoints = 0;
  int streakDays = 1;
  int totalTurnsPracticed = 0;
  Set<String> completedLessons = <String>{};
  Set<String> completedScenarios = <String>{};
  Map<String, FsrsCardState> fsrsStates = <String, FsrsCardState>{};
  final List<ChatTurn> messages = <ChatTurn>[];

  // Buffer for on-device Whisper fallback capture
  final List<int> _whisperBuffer = <int>[];
  DateTime? _whisperStart;
  DateTime? _lastSpeechDetected;
  bool _heardSpeechInWhisper = false;

  bool get hasBelgianNeuralVoice => _sherpa.hasNeuralTts;
  bool get hasBundledAudio => _sherpa.hasBundledManifest;
  bool get hasOfflineWhisper => _sherpa.hasOfflineWhisper;
  BelgianVoiceProfile get voiceProfile => _sherpa.activeVoice;

  double get textScaleFactor {
    switch (textScalePreset) {
      case TextScalePreset.normal:
        return 1.0;
      case TextScalePreset.large:
        return 1.14;
      case TextScalePreset.extraLarge:
        return 1.30;
    }
  }

  Future<void> initialize() async {
    if (isInitialized) return;
    _audio.initListeners();
    _bindStreams();
    await _loadPrefs();
    capabilities = await _audio.getCapabilities();
    await _sherpa.initialize();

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
            knownClearDutch: 'Goedendag! Ik ben AURA, uw Vlaamse spraakcoach. Waarover wilt u vandaag praten: de markt, het ziekenhuis of gewoon vrij oefenen?',
            knownEnglish: 'Good day! I am AURA, your Flemish voice coach. What would you like to chat about today: the market, the hospital, or free practice?',
          ),
          englishHint: 'Good day! I am AURA, your Flemish voice coach. Tap the big microphone to speak Dutch.',
          coachingTip: 'Spreek rechtstreeks zoals met Siri of Gemini — geen API-sleutel nodig!',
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
          if (_pendingAutoFollowUp &&
              continuousVoiceMode &&
              activeTabIndex == 0 &&
              !isListening &&
              !isThinking) {
            _pendingAutoFollowUp = false;
            Future.delayed(const Duration(milliseconds: 420), () {
              if (!isSpeaking && !isListening && activeTabIndex == 0) {
                onOrbTapped(fromAutoContinue: true);
              }
            });
          }
        case 'stt_ready':
          isListening = true;
          voiceErrorBanner = '';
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
          _sttRetriedNl = false;
          final spoken = event.text.trim();
          partialTranscript = '';
          notifyListeners();
          if (spoken.isNotEmpty) {
            sendUserMessage(spoken, enableFollowUpListen: true);
          } else if (_sherpa.hasOfflineWhisper) {
            voiceErrorBanner =
                'Geen spraak gehoord — probeer nog eens of typ hieronder.';
            notifyListeners();
          }
        case 'stt_error':
          isListening = false;
          micEnergy = 0.0;
          partialTranscript = '';
          _handleSttError(event.code);
      }
    });

    _micPcmSub = _audio.pcmMicStream.listen((bytes) {
      if (liveFullDuplexMode) {
        _gemini.sendMicPcmChunk(bytes);
      }
      int peak = 0;
      if (bytes.length >= 4) {
        for (int i = 0; i + 1 < bytes.length; i += 8) {
          final sample = (bytes[i + 1] << 8) | (bytes[i] & 0xFF);
          final signed = sample > 32767 ? sample - 65536 : sample;
          final abs = signed.abs();
          if (abs > peak) peak = abs;
        }
        micEnergy = (peak / 12000.0).clamp(0.0, 1.0);
      }

      if (isWhisperCapture) {
        _whisperBuffer.addAll(bytes);
        final now = DateTime.now();
        if (peak > 950) {
          _heardSpeechInWhisper = true;
          _lastSpeechDetected = now;
        }
        final started = _whisperStart ?? now;
        final silentMs = _lastSpeechDetected == null
            ? 0
            : now.difference(_lastSpeechDetected!).inMilliseconds;
        final totalMs = now.difference(started).inMilliseconds;
        if ((_heardSpeechInWhisper && silentMs > 1550) || totalMs > 9000) {
          _finishWhisperCapture();
        }
      }
      notifyListeners();
    });

    _liveOutSub = _gemini.liveAudioOutStream.listen((pcmBytes) {
      isSpeaking = true;
      _audio.playPcmChunk(pcmBytes);
      notifyListeners();
    });

    _liveTxSub = _gemini.liveTranscriptStream.listen(
      _appendLiveTranscriptDelta,
    );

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

  Future<void> _handleSttError(int code) async {
    // 12 = ERROR_LANGUAGE_NOT_SUPPORTED, 13 = ERROR_LANGUAGE_UNAVAILABLE, 2/1/5 = network/client
    if (!_sttRetriedNl && (code == 12 || code == 13 || code == 5)) {
      _sttRetriedNl = true;
      await _audio.startListening(locale: 'nl-NL');
      return;
    }
    _sttRetriedNl = false;

    // Seamless fallback to On-Device Whisper Dutch Recognition!
    if (_sherpa.hasOfflineWhisper &&
        (code == 12 ||
            code == 13 ||
            code == 2 ||
            code == 1 ||
            code == 5 ||
            code == -2)) {
      await _startWhisperCapture();
      return;
    }

    if (code != 7 && code != 6) {
      voiceErrorBanner =
          'Microfoon kon niet starten. Typ gerust uw vraag of probeer opnieuw.';
    }
    notifyListeners();
  }

  Future<void> _startWhisperCapture() async {
    final started = await _audio.startPcmMicOnly();
    if (!started) {
      voiceErrorBanner = 'Geef microfoontoestemming of typ uw bericht.';
      notifyListeners();
      return;
    }
    _whisperBuffer.clear();
    _whisperStart = DateTime.now();
    _lastSpeechDetected = null;
    _heardSpeechInWhisper = false;
    isWhisperCapture = true;
    isListening = true;
    voiceErrorBanner = 'Offline Whisper luistert in het Nederlands...';
    notifyListeners();
  }

  Future<void> _finishWhisperCapture() async {
    if (!isWhisperCapture) return;
    isWhisperCapture = false;
    isListening = false;
    micEnergy = 0.0;
    await _audio.stopPcmMicOnly();
    final captured = Uint8List.fromList(_whisperBuffer);
    _whisperBuffer.clear();
    voiceErrorBanner = 'Spraak omzetten...';
    notifyListeners();

    final text = await _sherpa.transcribeDutchPcm16(captured);
    voiceErrorBanner = '';
    notifyListeners();
    if (text.isNotEmpty) {
      await sendUserMessage(text, enableFollowUpListen: true);
    } else {
      voiceErrorBanner = 'Ik hoorde niets duidelijk. Tik en spreek opnieuw.';
      notifyListeners();
    }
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
    if (isListening || isWhisperCapture) return OrbVisualState.listening;
    return OrbVisualState.idle;
  }

  String get orbCaption {
    if (liveFullDuplexMode &&
        liveConnectionState == LiveConnectionState.connected) {
      return 'Live Gemini Stem actief • Spreek vrij';
    }
    if (isThinking) return 'AURA zoekt een duidelijk Vlaams antwoord...';
    if (isSpeaking) return 'AURA spreekt • Tik om te onderbreken';
    if (isWhisperCapture)
      return 'Ik luister (Whisper NL) • Tik als ge klaar zijt';
    if (isListening) return 'Ik luister... Spreek Nederlands!';
    return 'Tik op de microfoon om te praten met AURA';
  }

  Future<void> onOrbTapped({bool fromAutoContinue = false}) async {
    voiceErrorBanner = '';
    if (liveFullDuplexMode && geminiApiKey.trim().isNotEmpty) {
      if (liveConnectionState == LiveConnectionState.connected) {
        await stopLiveFullDuplex();
      } else {
        await startLiveFullDuplex();
      }
      return;
    }

    if (isSpeaking) {
      _pendingAutoFollowUp = false;
      await _audio.stopSpeak();
      isSpeaking = false;
      notifyListeners();
      if (!fromAutoContinue) {
        // Barge-in directly into listening like Siri / Gemini!
        await _beginListeningTurn();
      }
      return;
    }

    if (isWhisperCapture) {
      await _finishWhisperCapture();
      return;
    }

    if (isListening) {
      await _audio.stopListening();
      isListening = false;
      notifyListeners();
      return;
    }

    await _beginListeningTurn();
  }

  Future<void> _beginListeningTurn() async {
    final ok = await _audio.ensureMicPermission();
    capabilities = await _audio.getCapabilities();
    if (!ok) {
      voiceErrorBanner = 'Microfoontoestemming nodig om te spreken.';
      notifyListeners();
      return;
    }
    _sttRetriedNl = false;
    final sttStarted = await _audio.startListening(locale: 'nl-BE');
    if (!sttStarted && _sherpa.hasOfflineWhisper) {
      await _startWhisperCapture();
    }
  }

  /// Captures a single spoken phrase for Duolingo speaking exercises.
  Future<void> startSimpleMicForLesson() => _beginListeningTurn();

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

  Future<void> sendUserMessage(
    String rawText, {
    bool enableFollowUpListen = false,
  }) async {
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
    xpPoints += 5;
    notifyListeners();

    final history = messages
        .where((m) => m.id != userId)
        .map((m) => (isUser: m.isUser, text: m.text))
        .toList()
        .reversed
        .take(8)
        .toList()
        .reversed
        .toList();

    final reply = await _onlineAi.converse(
      userText: text,
      tussentaalLevel: tussentaalLevel,
      scenarioContext: activeContext,
      recentHistory: history,
      optionalGeminiKey: geminiApiKey,
    );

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
    _pendingAutoFollowUp = enableFollowUpListen && continuousVoiceMode;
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
    await _sherpa.speakBelgian(text, rate: rate, utteranceId: messageId);
  }

  Future<void> triggerAcousticZoom(
    DecodedSentence sentence,
    int step, {
    String messageId = 'zoom',
  }) async {
    _pendingAutoFollowUp = false;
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
    final rec = _scaffolding.recordOutcome(ListeningOutcome.understoodQuickly);
    speechRate = rec.speechRate;
    tussentaalLevel = rec.tussentaalLevel;
    lastScaffoldingNote = rec.reason;
    xpPoints += 5;
    notifyListeners();
    _savePrefs();
  }

  void completeLesson(LessonDefinition lesson) {
    completedLessons.add(lesson.id);
    xpPoints += lesson.xpReward;
    totalTurnsPracticed += lesson.exercises.length;
    notifyListeners();
    _savePrefs();
  }

  void setTabIndex(int idx) {
    activeTabIndex = idx;
    if (idx != 0) _pendingAutoFollowUp = false;
    notifyListeners();
  }

  void setTextScalePreset(TextScalePreset preset) {
    textScalePreset = preset;
    notifyListeners();
    _savePrefs();
  }

  void cycleTextScalePreset() {
    final next = switch (textScalePreset) {
      TextScalePreset.normal => TextScalePreset.large,
      TextScalePreset.large => TextScalePreset.extraLarge,
      TextScalePreset.extraLarge => TextScalePreset.normal,
    };
    setTextScalePreset(next);
  }

  void setVoiceProfile(BelgianVoiceProfile profile) {
    _sherpa.setVoiceProfile(profile);
    notifyListeners();
    _savePrefs();
  }

  void toggleContinuousVoiceMode() {
    continuousVoiceMode = !continuousVoiceMode;
    if (!continuousVoiceMode) _pendingAutoFollowUp = false;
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
    xpPoints += 10;
    notifyListeners();
    _savePrefs();
  }

  void markScenarioCompleted(String scenarioId) {
    completedScenarios.add(scenarioId);
    totalTurnsPracticed += 1;
    xpPoints += 30;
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
    final fsrsPct = _fsrs.domainMasteryPercent(
      cards,
      fsrsStates,
      DateTime.now().toUtc(),
    );
    final matchingScenarios = ScenariosData.all.where(
      (s) => s.domain == domain && completedScenarios.contains(s.id),
    );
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
      darkMode = map['darkMode'] as bool? ?? false;
      continuousVoiceMode = map['continuousVoiceMode'] as bool? ?? true;
      speechRate = (map['speechRate'] as num?)?.toDouble() ?? 0.88;
      tussentaalLevel = map['tussentaalLevel'] as int? ?? 1;
      geminiApiKey = map['geminiApiKey'] as String? ?? '';
      totalTurnsPracticed = map['totalTurnsPracticed'] as int? ?? 0;
      xpPoints = map['xpPoints'] as int? ?? 0;
      streakDays = map['streakDays'] as int? ?? 1;

      final scaleName = map['textScalePreset'] as String? ?? 'large';
      textScalePreset = TextScalePreset.values.firstWhere(
        (e) => e.name == scaleName,
        orElse: () => TextScalePreset.large,
      );

      final voiceName = map['voiceProfile'] as String? ?? 'nathalieFemale';
      _sherpa.setVoiceProfile(
        BelgianVoiceProfile.values.firstWhere(
          (e) => e.name == voiceName,
          orElse: () => BelgianVoiceProfile.nathalieFemale,
        ),
      );

      final lessons = map['completedLessons'] as List<dynamic>? ?? const [];
      completedLessons = lessons.map((e) => e.toString()).toSet();

      final done = map['completedScenarios'] as List<dynamic>? ?? const [];
      completedScenarios = done.map((e) => e.toString()).toSet();

      final rawFsrs = map['fsrsStates'] as Map<String, dynamic>? ?? const {};
      fsrsStates = {
        for (final entry in rawFsrs.entries)
          entry.key: FsrsCardState.fromJson(
            entry.value as Map<String, dynamic>,
          ),
      };
    } catch (_) {}
  }

  Future<void> _savePrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = {
        'darkMode': darkMode,
        'continuousVoiceMode': continuousVoiceMode,
        'speechRate': speechRate,
        'tussentaalLevel': tussentaalLevel,
        'textScalePreset': textScalePreset.name,
        'voiceProfile': _sherpa.activeVoice.name,
        'geminiApiKey': geminiApiKey,
        'totalTurnsPracticed': totalTurnsPracticed,
        'xpPoints': xpPoints,
        'streakDays': streakDays,
        'completedLessons': completedLessons.toList(),
        'completedScenarios': completedScenarios.toList(),
        'fsrsStates': {
          for (final entry in fsrsStates.entries)
            entry.key: entry.value.toJson(),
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
    _sherpa.dispose();
    _audio.dispose();
    _gemini.dispose();
    super.dispose();
  }
}
