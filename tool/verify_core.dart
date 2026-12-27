import 'dart:io';

import '../lib/core/algorithms/fsrs_engine.dart';
import '../lib/core/algorithms/intent_matcher.dart';
import '../lib/core/algorithms/scaffolding_engine.dart';
import '../lib/core/algorithms/tussentaal_decoder.dart';
import '../lib/core/data/duolingo_curriculum.dart';
import '../lib/core/data/scenarios_data.dart';
import '../lib/core/data/vlaams_corpus.dart';
import '../lib/core/models/duolingo_models.dart';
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
  _expect(
    afterGood.phase == FsrsCardPhase.review,
    'FSRS Good enters review phase',
  );
  _expect(afterGood.stability > 2.5, 'FSRS Good initial stability > 2.5');
  _expect(
    afterGood.reps == 1 && afterGood.lapses == 0,
    'FSRS reps/lapses updated',
  );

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

  final restored = FsrsCardState.fromJson(afterAgain.toJson());
  _expect(
    restored.cardId == afterAgain.cardId,
    'FsrsCardState JSON round-trip',
  );

  // 2. Tussentaal Decoder Checks
  final decoder = TussentaalDecoder();
  final dec1 = decoder.decode("Wa doedegij sebiet op de markt?");
  _expect(dec1.reductionCount >= 2, 'Decoder flags wa doedegij and sebiet');
  _expect(
    dec1.clearStandardText.toLowerCase().contains('wat doe jij'),
    'Decoder expands wa doedegij -> wat doe jij',
  );

  final dec2 = decoder.decode(
    "Doe mij ne kilo patatten en ajuin, alstublieft.",
  );
  _expect(
    dec2.belgicismCount >= 2,
    'Decoder tags patatten & ajuin as Belgicisms',
  );

  // 3. Scaffolding & 3-Step Acoustic Zoom
  final scaffold = ScaffoldingEngine(
    initialRate: 0.90,
    initialTussentaalLevel: 2,
  );
  final recSlow = scaffold.recordOutcome(ListeningOutcome.requestedSlowOrXray);
  _expect(recSlow.speechRate < 0.90, 'Scaffolding lowers rate');
  _expect(recSlow.autoShowXray, 'Scaffolding enables auto X-Ray');

  // 4. Intent Matcher
  final scorePatat = IntentMatcher.similarityScore(
    'ik wil een kilo patatten',
    'Geef mij een kilo aardappelen',
  );
  _expect(scorePatat > 0.50, 'IntentMatcher maps patatten == aardappelen');

  // 5. Scenario Graph & Corpus Integrity
  _expect(
    VlaamsCorpus.listeningDeck.length >= 12,
    'Listening deck has >= 12 cards',
  );
  _expect(
    VlaamsCorpus.belgicisms.length >= 25,
    'Belgicisms list has >= 25 entries',
  );
  for (final sc in ScenariosData.all) {
    _expect(
      sc.turns.containsKey(sc.entryTurnId),
      'Scenario ${sc.id} entryTurnId',
    );
    _expect(sc.hotspots.isNotEmpty, 'Scenario ${sc.id} hotspots');
    _expect(
      sc.turns.values.any((t) => t.isTerminal),
      'Scenario ${sc.id} terminal',
    );
  }

  // 6. Duolingo 8-Unit Curriculum Integrity
  _expect(DuolingoCurriculum.units.length == 8, '8 Duolingo units exist');
  _expect(
    DuolingoCurriculum.totalLessonsCount >= 12,
    'At least 12 lessons exist',
  );
  for (final unit in DuolingoCurriculum.units) {
    _expect(unit.lessons.isNotEmpty, 'Unit ${unit.id} has lessons');
    for (final lesson in unit.lessons) {
      _expect(lesson.exercises.isNotEmpty, 'Lesson ${lesson.id} has exercises');
      for (final ex in lesson.exercises) {
        _expect(
          ex.vlaamsTarget.isNotEmpty,
          'Exercise ${ex.id} has vlaamsTarget',
        );
        if (ex.type == ExerciseType.listenPick ||
            ex.type == ExerciseType.visualChoice) {
          _expect(
            ex.correctIndex >= 0 && ex.correctIndex < ex.options.length,
            'Exercise ${ex.id} valid correctIndex',
          );
        } else if (ex.type == ExerciseType.buildSentence) {
          for (final w in ex.correctWordOrder) {
            _expect(
              ex.wordBank.contains(w),
              'Exercise ${ex.id} wordBank contains "$w"',
            );
          }
        } else if (ex.type == ExerciseType.matchPairs) {
          _expect(
            ex.matchLeft.isNotEmpty &&
                ex.matchLeft.length == ex.matchRight.length,
            'Exercise ${ex.id} balanced matchPairs',
          );
        }
      }
    }
  }

  // 7. Offline Vlaams Agent & Gemini Fallback
  final agent = OfflineVlaamsAgent();
  final rVocab = agent.respond('Wat betekent goesting?');
  _expect(
    rVocab.vlaamsText.toLowerCase().contains('goesting'),
    'Agent explains goesting',
  );

  final gemini = GeminiTutorService();
  final fallback = await gemini.askTutor(
    userText: 'Ik versta het niet',
    apiKey: '',
    tussentaalLevel: 1,
    scenarioContext: 'markt',
    recentHistory: const [],
  );
  _expect(fallback.sourceTag == 'offline-vlaams', 'Gemini fallback works');

  stdout.writeln('ALL $_passed CORE VERIFICATION CHECKS PASSED!');
}
