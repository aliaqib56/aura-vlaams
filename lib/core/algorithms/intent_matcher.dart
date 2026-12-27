import 'dart:math' as math;

import '../models/vlaams_models.dart';

/// Phonetically forgiving Flemish + beginner-Dutch + English intent parser.
///
/// Designed for learners who "speak a little bit" with spelling mistakes,
/// mixed English words, or switching between Standaardnederlands & Vlaams.
class IntentMatcher {
  const IntentMatcher._();

  static const Map<String, String> _equivalenceMap = {
    'patatten': 'aardappelen',
    'patat': 'aardappelen',
    'ajuin': 'ui',
    'ajuinen': 'uien',
    'witloof': 'witlof',
    'gij': 'jij',
    'ge': 'jij',
    'ekik': 'ik',
    'nie': 'niet',
    'da': 'dat',
    'wa': 'wat',
    'das': 'dat is',
    'merci': 'dank u',
    'alstublieft': 'alsjeblieft',
    'voorschrift': 'recept',
    'mutualiteit': 'ziekenfonds',
    'frigo': 'koelkast',
    'goesting': 'zin',
    'plezant': 'leuk',
    'schoon': 'mooi',
    'sebiet': 'straks',
    'bancontact': 'kaart',
    'zakje': 'tasje',
    'tas': 'kopje',
    'spoed': 'spoedgevallen',
  };

  /// Normalizes Flemish contractions & common learner typos into comparable tokens.
  static List<String> normalizeTokens(String input) {
    final cleaned = input
        .toLowerCase()
        .replaceAll(RegExp(r"[^a-z0-9'\s]"), ' ')
        .trim();
    if (cleaned.isEmpty) return const [];

    final tokens = <String>[];
    for (final raw in cleaned.split(RegExp(r'\s+'))) {
      final mapped = _equivalenceMap[raw] ?? raw;
      tokens.addAll(mapped.split(' '));
    }
    return tokens.where((t) => t.isNotEmpty).toList();
  }

  /// Scores similarity between learner speech/text and a target option in [0.0, 1.0].
  static double similarityScore(String learnerInput, String targetPhrase) {
    final a = normalizeTokens(learnerInput);
    final b = normalizeTokens(targetPhrase);
    if (a.isEmpty || b.isEmpty) return 0.0;

    int matched = 0;
    for (final tokenA in a) {
      for (final tokenB in b) {
        if (tokenA == tokenB || _levenshtein(tokenA, tokenB) <= 1) {
          matched += 1;
          break;
        }
      }
    }
    final recall = matched / b.length;
    final precision = matched / a.length;
    if (recall + precision == 0) return 0.0;
    return (2 * recall * precision) / (recall + precision);
  }

  /// Picks the best matching reply intent in a scenario turn.
  static ReplyOption? matchBestReply(
    String learnerInput,
    List<ReplyOption> options,
  ) {
    if (options.isEmpty) return null;
    final lower = learnerInput.toLowerCase();

    // Direct keyword triggers for high reliability even on very short broken phrases
    if (_hasAny(lower, [
      'traag',
      'slow',
      'langzaam',
      'herhaal',
      'repeat',
      'versta niet',
    ])) {
      for (final opt in options) {
        if (opt.intentKey.contains('repeat')) return opt;
      }
    }
    if (_hasAny(lower, ['prijs', 'kost', 'how much', 'hoeveel', 'euro'])) {
      for (final opt in options) {
        if (opt.intentKey.contains('price')) return opt;
      }
    }
    if (_hasAny(lower, ['briefje', 'sick note', 'werk'])) {
      for (final opt in options) {
        if (opt.intentKey.contains('note')) return opt;
      }
    }

    ReplyOption? best;
    double bestScore = 0.18;
    for (final opt in options) {
      final s1 = similarityScore(learnerInput, opt.labelVlaams);
      final s2 = similarityScore(learnerInput, opt.clearDutch);
      final s3 = similarityScore(learnerInput, opt.english);
      final top = math.max(s1, math.max(s2, s3));
      if (top > bestScore) {
        bestScore = top;
        best = opt;
      }
    }
    return best ?? options.first;
  }

  static bool _hasAny(String text, List<String> needles) {
    return needles.any((n) => text.contains(n));
  }

  static int _levenshtein(String s, String t) {
    if (s == t) return 0;
    if (s.isEmpty) return t.length;
    if (t.isEmpty) return s.length;

    final v0 = List<int>.generate(t.length + 1, (i) => i);
    final v1 = List<int>.filled(t.length + 1, 0);

    for (var i = 0; i < s.length; i++) {
      v1[0] = i + 1;
      for (var j = 0; j < t.length; j++) {
        final cost = s.codeUnitAt(i) == t.codeUnitAt(j) ? 0 : 1;
        v1[j + 1] = math.min(v1[j] + 1, math.min(v0[j + 1] + 1, v0[j] + cost));
      }
      for (var j = 0; j < v0.length; j++) {
        v0[j] = v1[j];
      }
    }
    return v0[t.length];
  }
}
