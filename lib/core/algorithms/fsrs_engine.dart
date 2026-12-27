import 'dart:math' as math;

import '../models/vlaams_models.dart';

/// FSRS-5 spaced-repetition scheduler tailored for acoustic listening chunks
/// and Flemish Tussentaal reductions.
///
/// Using the FSRS power-law forgetting curve:
///   R(t, S) = (1 + F * t / S)^(-0.5)
/// where F = 19 / 81 so that at t = S days, retrievability R == 0.90 exactly.
class FsrsEngine {
  FsrsEngine({this.desiredRetention = 0.90});

  final double desiredRetention;

  static const double _factor = 19.0 / 81.0;
  static const double _decay = -0.5;

  // FSRS default parameter vector (initial stability, difficulty & recall gains).
  static const List<double> _w = [
    0.40255, // w0: initial S for Again
    1.18385, // w1: initial S for Hard
    3.17300, // w2: initial S for Good
    15.69105, // w3: initial S for Easy
    7.19490, // w4: initial D baseline
    0.53450, // w5: D slope
    1.46040, // w6: D update step
    0.00460, // w7: mean reversion weight
    1.54575, // w8: S recall factor
    0.11920, // w9: S power damping
    1.01925, // w10: R influence on S recall
    1.93950, // w11: forget S base
    0.11000, // w12: forget D power
    0.29605, // w13: forget S power
    2.26980, // w14: forget R factor
    0.23150, // w15: hard penalty
    2.98980, // w16: easy bonus
    0.51655, // w17: short-term S factor
    0.66210, // w18: short-term offset
  ];

  /// Computes probability of recall R in [0, 1] after [elapsedDays] given [stability].
  double retrievability(double elapsedDays, double stability) {
    if (stability <= 0.0 || elapsedDays <= 0.0) {
      return stability <= 0.0 ? 0.0 : 1.0;
    }
    return math.pow(1.0 + _factor * elapsedDays / stability, _decay).toDouble();
  }

  /// Current retrievability of a card at [now].
  double cardRetrievability(FsrsCardState card, DateTime now) {
    if (card.phase == FsrsCardPhase.newCard || card.lastReviewIso == null) {
      return 0.0;
    }
    final last = DateTime.tryParse(card.lastReviewIso!);
    if (last == null) return 0.0;
    final elapsed = math.max(0.0, now.difference(last).inMinutes / 1440.0);
    return retrievability(elapsed, card.stability);
  }

  /// Optimal review interval in days to hit [desiredRetention].
  double nextIntervalDays(double stability) {
    final rTarget = desiredRetention.clamp(0.75, 0.97);
    final raw = (stability / _factor) * (math.pow(rTarget, 1.0 / _decay) - 1.0);
    return raw.clamp(1.0, 365.0);
  }

  /// Advances memory state after the learner rates a listening card.
  FsrsCardState review(FsrsCardState card, FsrsRating rating, {DateTime? now}) {
    final timestamp = now ?? DateTime.now().toUtc();
    final grade = _gradeValue(rating);

    double elapsed = 0.0;
    if (card.lastReviewIso != null) {
      final prev = DateTime.tryParse(card.lastReviewIso!);
      if (prev != null) {
        elapsed = math.max(0.0, timestamp.difference(prev).inMinutes / 1440.0);
      }
    }

    late double newStability;
    late double newDifficulty;
    late FsrsCardPhase nextPhase;
    int reps = card.reps + 1;
    int lapses = card.lapses;

    if (card.phase == FsrsCardPhase.newCard) {
      newStability = _initialStability(grade);
      newDifficulty = _initialDifficulty(grade);
      nextPhase = rating == FsrsRating.again
          ? FsrsCardPhase.learning
          : FsrsCardPhase.review;
      if (rating == FsrsRating.again) lapses += 1;
    } else {
      final r = retrievability(elapsed, card.stability);
      newDifficulty = _nextDifficulty(card.difficulty, grade);

      if (rating == FsrsRating.again) {
        lapses += 1;
        nextPhase = FsrsCardPhase.relearning;
        newStability = _forgetStability(newDifficulty, card.stability, r);
      } else {
        nextPhase = FsrsCardPhase.review;
        newStability = _recallStability(
          newDifficulty,
          card.stability,
          r,
          grade,
        );
      }
    }

    final scheduled = rating == FsrsRating.again
        ? 0.25 // Review again within 6 hours for broken acoustic chunks
        : nextIntervalDays(newStability);

    final nextDue = timestamp.add(
      Duration(minutes: (scheduled * 1440).round()),
    );

    return FsrsCardState(
      cardId: card.cardId,
      stability: double.parse(newStability.toStringAsFixed(3)),
      difficulty: double.parse(newDifficulty.toStringAsFixed(3)),
      elapsedDays: double.parse(elapsed.toStringAsFixed(3)),
      scheduledDays: double.parse(scheduled.toStringAsFixed(2)),
      reps: reps,
      lapses: lapses,
      phase: nextPhase,
      lastReviewIso: timestamp.toIso8601String(),
      nextDueIso: nextDue.toIso8601String(),
    );
  }

  /// Prioritizes due cards (lowest retrievability first, followed by new cards).
  List<ListeningCard> selectPriorityQueue(
    List<ListeningCard> allCards,
    Map<String, FsrsCardState> stateMap, {
    DateTime? now,
    int limit = 8,
  }) {
    final ts = now ?? DateTime.now().toUtc();
    final scored = <({ListeningCard card, double priority})>[];

    for (final card in allCards) {
      final st = stateMap[card.id] ?? FsrsCardState.initial(card.id);
      if (st.phase == FsrsCardPhase.newCard) {
        scored.add((card: card, priority: 0.45));
      } else {
        final r = cardRetrievability(st, ts);
        final dueBoost = _isDue(st, ts) ? -0.4 : 0.35;
        scored.add((card: card, priority: r + dueBoost));
      }
    }

    scored.sort((a, b) => a.priority.compareTo(b.priority));
    return scored.take(limit).map((e) => e.card).toList();
  }

  /// Computes overall acoustic mastery percentage [0..100] across a list of cards.
  double domainMasteryPercent(
    Iterable<ListeningCard> cards,
    Map<String, FsrsCardState> stateMap,
    DateTime now,
  ) {
    final list = cards.toList();
    if (list.isEmpty) return 0.0;
    double total = 0.0;
    for (final card in list) {
      final st = stateMap[card.id];
      if (st == null || st.phase == FsrsCardPhase.newCard) {
        continue;
      }
      final r = cardRetrievability(st, now);
      final stabilityBonus = (st.stability / 14.0).clamp(0.0, 1.0);
      total += (r * 0.65 + stabilityBonus * 0.35) * 100.0;
    }
    return (total / list.length).clamp(0.0, 100.0);
  }

  bool _isDue(FsrsCardState st, DateTime now) {
    if (st.nextDueIso == null) return true;
    final due = DateTime.tryParse(st.nextDueIso!);
    if (due == null) return true;
    return !now.isBefore(due);
  }

  int _gradeValue(FsrsRating rating) {
    switch (rating) {
      case FsrsRating.again:
        return 1;
      case FsrsRating.hard:
        return 2;
      case FsrsRating.good:
        return 3;
      case FsrsRating.easy:
        return 4;
    }
  }

  double _initialStability(int grade) => _w[grade - 1].clamp(0.1, 30.0);

  double _initialDifficulty(int grade) {
    final d = _w[4] - math.exp(_w[5] * (grade - 1)) + 1.0;
    return d.clamp(1.0, 10.0);
  }

  double _nextDifficulty(double d, int grade) {
    final nextD = d - _w[6] * (grade - 3);
    final meanReverted = _w[7] * _initialDifficulty(4) + (1.0 - _w[7]) * nextD;
    return meanReverted.clamp(1.0, 10.0);
  }

  double _recallStability(double d, double s, double r, int grade) {
    final hardPenalty = grade == 2 ? _w[15] : 1.0;
    final easyBonus = grade == 4 ? _w[16] : 1.0;
    final gain =
        1.0 +
        math.exp(_w[8]) *
            (11.0 - d) *
            math.pow(math.max(0.1, s), -_w[9]) *
            (math.exp((1.0 - r) * _w[10]) - 1.0) *
            hardPenalty *
            easyBonus;
    return (s * gain).clamp(0.2, 365.0);
  }

  double _forgetStability(double d, double s, double r) {
    final next =
        _w[11] *
        math.pow(d, -_w[12]) *
        (math.pow(math.max(0.1, s) + 1.0, _w[13]) - 1.0) *
        math.exp((1.0 - r) * _w[14]);
    return next.clamp(0.2, math.max(0.2, s * 0.7));
  }
}
