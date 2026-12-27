import 'dart:convert';
import 'dart:io';

import '../algorithms/tussentaal_decoder.dart';
import 'gemini_tutor_service.dart';
import 'offline_vlaams_agent.dart';

/// Zero-API-key online Belgian Flemish conversational AI service.
/// Connects directly to Pollinations OpenAI-compatible public endpoint so
/// any visitor can speak Dutch and hold live Siri/Gemini-style discussions
/// immediately without needing an API key, with seamless Gemini Pro & Offline
/// Vlaams fallbacks.
class OnlineVlaamsAiService {
  OnlineVlaamsAiService({
    TussentaalDecoder? decoder,
    OfflineVlaamsAgent? offlineAgent,
    GeminiTutorService? geminiService,
  }) : _decoder = decoder ?? TussentaalDecoder(),
       _offline = offlineAgent ?? OfflineVlaamsAgent(),
       _gemini = geminiService ?? GeminiTutorService();

  final TussentaalDecoder _decoder;
  final OfflineVlaamsAgent _offline;
  final GeminiTutorService _gemini;

  static const String _pollinationsUrl = 'https://text.pollinations.ai/';

  Future<AgentReply> converse({
    required String userText,
    required int tussentaalLevel,
    required String scenarioContext,
    required List<({bool isUser, String text})> recentHistory,
    String optionalGeminiKey = '',
  }) async {
    // 1. If user explicitly supplied a Gemini Pro key, prioritize Gemini.
    if (optionalGeminiKey.trim().isNotEmpty) {
      return _gemini.askTutor(
        userText: userText,
        apiKey: optionalGeminiKey,
        tussentaalLevel: tussentaalLevel,
        scenarioContext: scenarioContext,
        recentHistory: recentHistory,
      );
    }

    // 2. Primary Zero-Key Live Online AI (Pollinations Open Endpoint)
    final onlineReply = await _askPollinationsOnline(
      userText: userText,
      tussentaalLevel: tussentaalLevel,
      scenarioContext: scenarioContext,
      recentHistory: recentHistory,
    );
    if (onlineReply != null) return onlineReply;

    // 3. Offline fallback if device has no internet connection
    return _offline.respond(
      userText,
      tussentaalLevel: tussentaalLevel,
      activeContext: scenarioContext,
    );
  }

  Future<AgentReply?> _askPollinationsOnline({
    required String userText,
    required int tussentaalLevel,
    required String scenarioContext,
    required List<({bool isUser, String text})> recentHistory,
  }) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final sysPrompt =
          '''
${GeminiTutorService.buildFlemishSystemPrompt(tussentaalLevel: tussentaalLevel, scenarioContext: scenarioContext)}
BELANGRIJK:
- Geef een natuurlijk, warm en spreekbaar antwoord van 1 tot 3 korte zinnen in Belgisch Nederlands (Vlaams).
- Beantwoord ELKE vraag of opmerking van de gebruiker rechtstreeks zodat het gesprek vlot verdergaat, net zoals praten met Siri of Gemini.
- Eindig meestal met één duidelijke, makkelijke vervolgvraag.
- Antwoord bij voorkeur als JSON-object zonder markdown:
{"vlaams_reply":"...","clear_dutch":"...","english":"...","listening_tip":"...","natural_upgrade":""}
''';

      final msgList = <Map<String, String>>[
        {'role': 'system', 'content': sysPrompt},
        for (final h in recentHistory.take(8))
          {'role': h.isUser ? 'user' : 'assistant', 'content': h.text},
        {'role': 'user', 'content': userText},
      ];

      final req = await client.postUrl(Uri.parse(_pollinationsUrl));
      req.headers.contentType = ContentType.json;
      req.write(
        jsonEncode({'model': 'openai', 'messages': msgList, 'jsonMode': false}),
      );

      final res = await req.close().timeout(const Duration(seconds: 14));
      final rawBody = (await utf8.decodeStream(res)).trim();
      if (res.statusCode < 200 || res.statusCode >= 300 || rawBody.isEmpty) {
        return null;
      }

      // Parse either raw text or JSON envelope
      String content = rawBody;
      try {
        final decoded = jsonDecode(rawBody);
        if (decoded is Map<String, dynamic>) {
          if (decoded.containsKey('vlaams_reply')) {
            return _fromJsonMap(decoded);
          }
          final choices = decoded['choices'];
          if (choices is List && choices.isNotEmpty) {
            final msg = (choices.first as Map?)?['message']?['content'];
            if (msg is String && msg.trim().isNotEmpty) {
              content = msg.trim();
            }
          }
        }
      } catch (_) {}

      final structured = _tryExtractJson(content);
      if (structured != null && structured.containsKey('vlaams_reply')) {
        return _fromJsonMap(structured);
      }

      // Clean plain-text fallback when model answers naturally without JSON
      final cleanText = content.replaceAll(RegExp(r'^"+|"+$'), '').trim();
      if (cleanText.isEmpty) return null;

      return AgentReply(
        vlaamsText: cleanText,
        clearDutch: cleanText,
        englishTranslation: '',
        coachingTip:
            'Tik op een woord om Vlaamse uitspraak en reducties te zien.',
        decoded: _decoder.decode(cleanText),
        sourceTag: 'online-aura',
      );
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }

  AgentReply? _fromJsonMap(Map<String, dynamic> map) {
    final vlaams = (map['vlaams_reply'] as String? ?? '').trim();
    if (vlaams.isEmpty) return null;
    final clear = (map['clear_dutch'] as String? ?? vlaams).trim();
    final eng = (map['english'] as String? ?? '').trim();
    final tip = (map['listening_tip'] as String? ?? '').trim();
    final upgrade = (map['natural_upgrade'] as String? ?? '').trim();

    return AgentReply(
      vlaamsText: vlaams,
      clearDutch: clear,
      englishTranslation: eng,
      coachingTip: tip.isNotEmpty
          ? tip
          : 'Luister op uw eigen tempo en tik op "Traag" als het te snel gaat.',
      decoded: _decoder.decode(
        vlaams,
        knownClearDutch: clear,
        knownEnglish: eng,
      ),
      sourceTag: 'online-aura',
      naturalUpgrade: upgrade.isEmpty ? null : upgrade,
    );
  }

  Map<String, dynamic>? _tryExtractJson(String text) {
    var cleaned = text.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```(?:json)?'), '')
          .replaceFirst(RegExp(r'```$'), '')
          .trim();
    }
    final start = cleaned.indexOf('{');
    final end = cleaned.lastIndexOf('}');
    if (start >= 0 && end > start) {
      try {
        final obj = jsonDecode(cleaned.substring(start, end + 1));
        if (obj is Map<String, dynamic>) return obj;
      } catch (_) {}
    }
    return null;
  }
}
