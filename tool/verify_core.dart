import 'dart:io';

import '../lib/core/algorithms/fsrs_engine.dart';
import '../lib/core/algorithms/intent_matcher.dart';
import '../lib/core/algorithms/scaffolding_engine.dart';
import '../lib/core/algorithms/tussentaal_decoder.dart';
import '../lib/core/data/scenarios_data.dart';
import '../lib/core/data/vlaams_corpus.dart';
import '../lib/core/models/vlaams_models.dart';
import '../lib/core/services/gemini_tutor_service.dart';
import '../lib/core/services/offline_vlaams_agent.dart';

int _passed = 0;

void _expect(bool cond, String name) {
  if (!cond) {
    stderr.writeln('FAIL: $name');
    exit(1);
  }
  _passed += 1;
}

Future<void> main() async {
  // 1. FSRS-5 Mathematical & Scheduling Checks
  final fsrs = FsrsEngine(desiredRetention: 0.90);
  final rAtStability = fsrs.retrievability(10.0, 10.0);
  _expect(
    (rAtStability - 0.90).abs() < 1e-6,
    'FSRS retrievability at t==S equals 0.90',
  );

  final now = DateTime.utc(2026, 12, 27, 16, 0);
  final card0 = FsrsCardState.initial('lc_market_1');
  final afterGood = fsrs.review(card0, FsrsRating.good, now: now);
  _expect(afterGood.phase == FsrsCardPhase.review, 'FSRS Good enters review phase');
  _expect(afterGood.stability > 2.5, 'FSRS Good initial stability > 2.5');
  _expect(afterGood.reps == 1 && afterGood.lapses == 0, 'FSRS reps/lapses updated');

  final afterRepeatGood = fsrs.review(
    afterGood,
    FsrsRating.good,
    now: now.add(const Duration(days: 3)),
  );
  _expect(
    afterRepeatGood.stability > afterGood.stability,
    'FSRS repeat Good grows stability',
  );

  final afterAgain = fsrs.review(
    afterRepeatGood,
    FsrsRating.again,
    now: now.add(const Duration(days: 5)),
  );
  _expect(
    afterAgain.phase == FsrsCardPhase.relearning && afterAgain.lapses == 1,
    'FSRS Again triggers relearning and increments lapses',
  );
  _expect(
    afterAgain.stability < afterRepeatGood.stability,
    'FSRS Again lowers stability',
  );

  final restored = FsrsCardState.fromJson(afterAgain.toJson());
  _expect(
    restored.cardId == afterAgain.cardId &&
        restored.stability == afterAgain.stability &&
        restored.phase == afterAgain.phase,
    'FsrsCardState JSON round-trip exact',
  );

  final queue = fsrs.selectPriorityQueue(
    VlaamsCorpus.listeningDeck,
    {'lc_market_1': afterRepeatGood},
    now: now.add(const Duration(days: 3)),
  );
  _expect(queue.length <= 8 && queue.isNotEmpty, 'FSRS priority queue non-empty');

  // 2. Tussentaal Decoder Checks
  final decoder = TussentaalDecoder();
  final dec1 = decoder.decode("Wa doedegij sebiet op de markt?");
  _expect(dec1.reductionCount >= 2, 'Decoder flags wa doedegij and sebiet');
  _expect(
    dec1.clearStandardText.toLowerCase().contains('wat doe jij'),
    'Decoder expands wa doedegij -> wat doe jij',
  );

  final dec2 = decoder.decode("Doe mij ne kilo patatten en ajuin, alstublieft.");
  _expect(dec2.belgicismCount >= 2, 'Decoder tags patatten & ajuin as Belgicisms');
  _expect(dec2.prosodicChunks.isNotEmpty, 'Decoder produces prosodic chunks');

  final dec3 = decoder.decode("'t Is nie erg, ge zijt sebiet aan de beurt!");
  _expect(
    dec3.clearStandardText.toLowerCase().contains('het is niet'),
    'Decoder handles multi-word enclitic \'t is nie',
  );

  // 3. Vandergrift Scaffolding & 3-Step Acoustic Zoom Checks
  final scaffold = ScaffoldingEngine(initialRate: 0.90, initialTussentaalLevel: 2);
  final recSlow = scaffold.recordOutcome(ListeningOutcome.requestedSlowOrXray);
  _expect(recSlow.speechRate < 0.90, 'Scaffolding lowers rate when slow/X-Ray requested');
  _expect(recSlow.autoShowXray, 'Scaffolding enables auto X-Ray on comprehension friction');

  final zoom1 = scaffold.buildZoomStep(1, dec3);
  final zoom2 = scaffold.buildZoomStep(2, dec3);
  final zoom3 = scaffold.buildZoomStep(3, dec3);
  _expect(zoom1.speechRate < zoom2.speechRate, 'Zoom step 1 slower than step 2');
  _expect(zoom2.textToSpeak == dec3.clearStandardText, 'Zoom step 2 uses Standard Dutch');
  _expect(zoom3.textToSpeak == dec3.rawText, 'Zoom step 3 uses original Vlaams');

  // 4. Intent Matcher Checks (Belgian equivalence & learner errors)
  final scorePatat = IntentMatcher.similarityScore(
    'ik wil een kilo patatten',
    'Geef mij een kilo aardappelen',
  );
  _expect(scorePatat > 0.45, 'IntentMatcher maps patatten == aardappelen');

  final matched = IntentMatcher.matchBestReply(
    'sorry speak slower please',
    ScenariosData.marketScenario.turns['m1']!.suggestedReplies,
  );
  _expect(matched?.intentKey == 'ask_repeat', 'IntentMatcher detects slow-down request');

  // 5. Scenario Graph Integrity Checks
  for (final sc in ScenariosData.all) {
    _expect(sc.turns.containsKey(sc.entryTurnId), 'Scenario ${sc.id} has entryTurnId');
    _expect(sc.hotspots.isNotEmpty, 'Scenario ${sc.id} has visual hotspots');
    bool hasTerminal = false;
    for (final turn in sc.turns.values) {
      if (turn.isTerminal) hasTerminal = true;
      for (final nextId in turn.nextTurnByIntent.values) {
        _expect(
          sc.turns.containsKey(nextId),
          'Scenario ${sc.id} turn ${turn.id} target $nextId exists',
        );
      }
    }
    _expect(hasTerminal, 'Scenario ${sc.id} has terminal turn');
  }

  // 6. Offline Vlaams Agent & Gemini Fallback Checks
  final agent = OfflineVlaamsAgent();
  final rVocab = agent.respond('Wat betekent goesting?');
  _expect(
    rVocab.vlaamsText.toLowerCase().contains('goesting') &&
        rVocab.englishTranslation.toLowerCase().contains('craving'),
    'Offline agent explains Belgicism "goesting"',
  );

  final rHospital = agent.respond('Ik heb buikpijn en moet naar het ziekenhuis');
  _expect(
    rHospital.vlaamsText.toLowerCase().contains('dokter') ||
        rHospital.vlaamsText.toLowerCase().contains('pijn'),
    'Offline agent handles hospital pain consultation',
  );

  final rUpgrade = agent.respond('Kan ik hier met pinnen en een recept betalen?');
  _expect(
    rUpgrade.naturalUpgrade != null && rUpgrade.naturalUpgrade!.contains('Bancontact'),
    'Offline agent offers polite NL->BE Bancontact upgrade',
  );

  final gemini = GeminiTutorService();
  final fallback = await gemini.askTutor(
    userText: 'Ik versta het niet, zeg het trager',
    apiKey: '',
    tussentaalLevel: 1,
    scenarioContext: 'markt',
    recentHistory: const [],
  );
  _expect(
    fallback.sourceTag == 'offline-vlaams' && fallback.decoded.clearStandardText.isNotEmpty,
    'GeminiTutorService falls back cleanly without API key',
  );

  final sysPrompt = GeminiTutorService.buildFlemishSystemPrompt(
    tussentaalLevel: 2,
    scenarioContext: 'ziekenhuis',
  );
  _expect(
    sysPrompt.contains('mutualiteit') && sysPrompt.contains('ziekenhuis'),
    'System prompt enforces authentic Belgian terminology',
  );

  stdout.writeln('ALL $_passed CORE VERIFICATION CHECKS PASSED!');
}
