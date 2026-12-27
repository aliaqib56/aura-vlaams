import 'package:aura_vlaams/core/algorithms/fsrs_engine.dart';
import 'package:aura_vlaams/core/algorithms/intent_matcher.dart';
import 'package:aura_vlaams/core/algorithms/scaffolding_engine.dart';
import 'package:aura_vlaams/core/algorithms/tussentaal_decoder.dart';
import 'package:aura_vlaams/core/data/scenarios_data.dart';
import 'package:aura_vlaams/core/data/vlaams_corpus.dart';
import 'package:aura_vlaams/core/models/vlaams_models.dart';
import 'package:aura_vlaams/core/services/gemini_tutor_service.dart';
import 'package:aura_vlaams/core/services/offline_vlaams_agent.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FSRS-5 Listening Memory Engine', () {
    test('retrievability at t == stability equals 0.90', () {
      final fsrs = FsrsEngine(desiredRetention: 0.90);
      expect(fsrs.retrievability(10.0, 10.0), closeTo(0.90, 1e-6));
    });

    test('review progressions and JSON serialization work cleanly', () {
      final fsrs = FsrsEngine();
      final now = DateTime.utc(2026, 12, 27, 16, 0);
      final init = FsrsCardState.initial('lc_market_1');

      final r1 = fsrs.review(init, FsrsRating.good, now: now);
      expect(r1.phase, FsrsCardPhase.review);
      expect(r1.stability, greaterThan(2.5));

      final r2 = fsrs.review(
        r1,
        FsrsRating.good,
        now: now.add(const Duration(days: 3)),
      );
      expect(r2.stability, greaterThan(r1.stability));

      final rFail = fsrs.review(
        r2,
        FsrsRating.again,
        now: now.add(const Duration(days: 4)),
      );
      expect(rFail.phase, FsrsCardPhase.relearning);
      expect(rFail.lapses, 1);
      expect(rFail.stability, lessThan(r2.stability));

      final roundTrip = FsrsCardState.fromJson(rFail.toJson());
      expect(roundTrip.cardId, rFail.cardId);
      expect(roundTrip.stability, rFail.stability);
    });
  });

  group('Tussentaal Decoder & Scaffolding', () {
    test('expands Flemish contractions and marks Belgicisms', () {
      final decoder = TussentaalDecoder();
      final decoded = decoder.decode("Wa doedegij sebiet met die patatten?");
      expect(decoded.clearStandardText.toLowerCase(), contains('wat doe jij'));
      expect(decoded.reductionCount, greaterThanOrEqualTo(2));
      expect(decoded.belgicismCount, greaterThanOrEqualTo(1));
      expect(decoded.prosodicChunks, isNotEmpty);
    });

    test('Vandergrift scaffolding adapts speed & X-Ray visibility', () {
      final engine = ScaffoldingEngine(initialRate: 0.90, initialTussentaalLevel: 2);
      final rec = engine.recordOutcome(ListeningOutcome.requestedSlowOrXray);
      expect(rec.speechRate, lessThan(0.90));
      expect(rec.autoShowXray, isTrue);

      final decoder = TussentaalDecoder();
      final dec = decoder.decode("'t Is nie erg, ge zijt sebiet aan de beurt.");
      final z1 = engine.buildZoomStep(1, dec);
      final z2 = engine.buildZoomStep(2, dec);
      final z3 = engine.buildZoomStep(3, dec);
      expect(z1.speechRate, lessThan(z2.speechRate));
      expect(z2.textToSpeak, dec.clearStandardText);
      expect(z3.textToSpeak, dec.rawText);
    });
  });

  group('Scenarios, Intent Matcher & Offline Agent', () {
    test('all 6 Belgian scenarios have valid turn graphs & hotspots', () {
      for (final sc in ScenariosData.all) {
        expect(sc.turns.containsKey(sc.entryTurnId), isTrue);
        expect(sc.hotspots, isNotEmpty);
        expect(sc.turns.values.any((t) => t.isTerminal), isTrue);
        for (final turn in sc.turns.values) {
          for (final nextId in turn.nextTurnByIntent.values) {
            expect(sc.turns.containsKey(nextId), isTrue);
          }
        }
      }
      expect(VlaamsCorpus.listeningDeck.length, greaterThanOrEqualTo(10));
    });

    test('IntentMatcher treats patatten == aardappelen and catches slow requests', () {
      final scoreWithArticle = IntentMatcher.similarityScore(
        'ik wil een kilo patatten',
        'Geef mij een kilo aardappelen',
      );
      expect(scoreWithArticle, greaterThan(0.55));

      final scoreShort = IntentMatcher.similarityScore(
        'ik wil kilo patatten',
        'Geef mij een kilo aardappelen',
      );
      expect(scoreShort, greaterThan(0.42));

      final match = IntentMatcher.matchBestReply(
        'please speak slower',
        ScenariosData.marketScenario.turns['m1']!.suggestedReplies,
      );
      expect(match?.intentKey, 'ask_repeat');
    });

    test('OfflineVlaamsAgent answers Q&A and upgrades NL->BE terms', () async {
      final agent = OfflineVlaamsAgent();
      final q = agent.respond('Wat betekent goesting?');
      expect(q.vlaamsText.toLowerCase(), contains('goesting'));

      final upg = agent.respond('Kan ik met pinnen betalen?');
      expect(upg.naturalUpgrade, contains('Bancontact'));

      final gemini = GeminiTutorService();
      final fallback = await gemini.askTutor(
        userText: 'Ik heb buikpijn in het ziekenhuis',
        apiKey: '',
        tussentaalLevel: 1,
        scenarioContext: 'ziekenhuis',
        recentHistory: const [],
      );
      expect(fallback.sourceTag, 'offline-vlaams');
    });
  });
}
