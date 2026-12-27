import '../data/vlaams_corpus.dart';
import '../models/vlaams_models.dart';

/// Acoustic & morphological Tussentaal X-Ray decoder.
///
/// Breaks any spoken Belgian Dutch sentence into clickable tokens, expands
/// contractions ("wa doedegij" -> "wat doe jij"), annotates Belgicisms
/// ("patatten" -> "aardappelen"), and segments prosodic breath chunks.
class TussentaalDecoder {
  TussentaalDecoder();

  static final Map<String, TussentaalRule> _ruleMap = {
    for (final r in VlaamsCorpus.tussentaalRules) r.spokenForm.toLowerCase(): r,
  };

  static final Map<String, BelgicismEntry> _belgicismMap = {
    for (final b in VlaamsCorpus.belgicisms) b.vlaams.toLowerCase(): b,
  };

  static const Map<String, ({String std, String en, String note})>
  _extraContractions = {
    'ist': (
      std: 'is het',
      en: 'is it',
      note: 'Rapid inversion blend: "is het" fuses into "ist".',
    ),
    'azoe': (
      std: 'zo',
      en: 'like this / so',
      note: 'Southern Flemish melodic form of "zo".',
    ),
    'betaalde': (
      std: 'betaal jij',
      en: 'do you pay',
      note: 'Enclitic verb + ge fusion ("betaalt + ge" -> "betaalde").',
    ),
    'komde': (
      std: 'kom jij',
      en: 'are you coming',
      note: 'Enclitic verb + ge fusion ("komt + ge" -> "komde").',
    ),
    'wilde': (
      std: 'wil jij',
      en: 'do you want',
      note: 'Enclitic "wilt + ge" -> "wilde".',
    ),
    'me': (
      std: 'met',
      en: 'with',
      note: 'Final -t drops before consonants: "met Bancontact" -> "me Bancontact".',
    ),
    'den': (
      std: 'de',
      en: 'the (masc.)',
      note:
          'Flemish keeps -n before vowels/d/t/b/h: "den dokter", "den trein".',
    ),
    'mijne': (
      std: 'mijn',
      en: 'my (masc.)',
      note: 'Gendered possessive in Flemish speech: "mijne buik", "mijne klever".',
    ),
    'uwe': (
      std: 'jouw / uw',
      en: 'your',
      note: 'Polite/warm Flemish possessive.',
    ),
    'zenne': (
      std: 'hoor',
      en: 'you know / indeed',
      note: 'Friendly Belgian reassurance tag at the end of a phrase.',
    ),
    'schone': (
      std: 'mooie',
      en: 'nice / beautiful',
      note: 'In Flanders "schoon" means beautiful/good quality, not clean.',
    ),
    'ietske': (
      std: 'een beetje',
      en: 'a little bit',
      note: 'Diminutive "-ke" on "iets" meaning "just a tiny bit".',
    ),
    'pilleke': (
      std: 'pilletje',
      en: 'small pill',
      note: 'Classic Flemish diminutive "-ke" instead of Dutch "-tje".',
    ),
    'bakske': (
      std: 'kastje / terminal',
      en: 'card reader / little box',
      note: 'At checkouts Flemings say "op het bakske" for the Bancontact terminal.',
    ),
    'ticketje': (
      std: 'bonnetje',
      en: 'receipt',
      note: 'Short friendly diminutive for kassaticket.',
    ),
    'halven': (
      std: 'halve',
      en: 'half',
      note: 'Masculine -n inflection before vowels/h ("nen halven kilo").',
    ),
    "'k": (
      std: 'ik',
      en: 'I',
      note: 'Clipped "ik" attached at the start of a breath group.',
    ),
    'e': (
      std: 'een',
      en: 'a / an (neuter)',
      note: 'Reduced neuter article: "e zakje", "e broodje".',
    ),
    'smorgens': (
      std: "'s morgens",
      en: 'in the morning',
      note: 'Spoken morning time contraction.',
    ),
    'savonds': (
      std: "'s avonds",
      en: 'in the evening',
      note: 'Spoken evening time contraction.',
    ),
    'goeiedag': (
      std: 'goedendag',
      en: 'good day / hello',
      note: 'Warm Belgian greeting heard in every shop, market, and clinic.',
    ),
    'goeiemorgen': (
      std: 'goedemorgen',
      en: 'good morning',
      note: 'Softened medial -d- turns into a smooth glide "goeie-".',
    ),
    'goeie': (
      std: 'goede / prettig',
      en: 'good',
      note: 'Medial -d- softens to -i-: "goeie reis", "goeie weekend".',
    ),
  };

  static const Map<String, ({String std, String en, String note})>
  _multiWordPhrases = {
    "'t is": (
      std: 'het is',
      en: 'it is',
      note: '"Het" clips to /t/ glued directly onto "is".',
    ),
    "'k heb": (
      std: 'ik heb',
      en: 'I have',
      note: '"Ik" reduces to /k/ at the start of the clause.',
    ),
    "'k weet": (
      std: 'ik weet',
      en: 'I know',
      note: 'Fast spoken compression of "ik weet".',
    ),
    'ge zijt': (
      std: 'u bent / jij bent',
      en: 'you are',
      note: 'Traditional Belgian verb conjugation "zijt" with "ge".',
    ),
    'ne keer': (
      std: 'eens',
      en: 'just / once',
      note: 'Friendly Belgian discourse softener ("Zeg ne keer").',
    ),
    'nie meer': (
      std: 'niet meer',
      en: 'no longer / sold out',
      note: 'Final -t drops on "niet".',
    ),
    'tas koffie': (
      std: 'kopje koffie',
      en: 'cup of coffee',
      note: '"Tas" in Belgium means cup/mug.',
    ),
    'wa doedegij': (
      std: 'wat doe jij',
      en: 'what are you doing',
      note: 'Triple fusion: wat -> wa, doet + ge + gij -> doedegij.',
    ),
    'apotheek van wacht': (
      std: 'dienstapotheek',
      en: 'on-duty pharmacy',
      note: 'After-hours / weekend pharmacy system in Belgium.',
    ),
  };

  /// Decodes an utterance into annotated tokens, clear Standard Dutch,
  /// prosodic breath-chunks, and actionable acoustic listening tips.
  DecodedSentence decode(
    String rawText, {
    String? knownClearDutch,
    String? knownEnglish,
  }) {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) {
      return const DecodedSentence(
        rawText: '',
        clearStandardText: '',
        englishTranslation: '',
        tokens: [],
        prosodicChunks: [],
        acousticTips: [],
      );
    }

    final rawWords = trimmed.split(RegExp(r'\s+'));
    final tokens = <DecodedToken>[];
    final stdWords = <String>[];
    final tips = <String>{};

    int i = 0;
    while (i < rawWords.length) {
      // Check 3-word and 2-word multi-word expressions first
      bool matchedMulti = false;
      for (final span in [3, 2]) {
        if (i + span <= rawWords.length) {
          final slice = rawWords.sublist(i, i + span).join(' ');
          final cleaned = _stripPunctuation(slice).toLowerCase();
          final entry = _multiWordPhrases[cleaned];
          if (entry != null) {
            final trailing = _trailingPunctuation(rawWords[i + span - 1]);
            tokens.add(
              DecodedToken(
                surface: slice,
                standardEquivalent: '${entry.std}$trailing',
                englishGloss: entry.en,
                category: TussentaalCategory.reduction,
                ruleNote: entry.note,
                isReduction: true,
              ),
            );
            stdWords.add('${entry.std}$trailing');
            tips.add(
              '${_stripPunctuation(slice)} → ${entry.std}: ${entry.note}',
            );
            i += span;
            matchedMulti = true;
            break;
          }
        }
      }
      if (matchedMulti) continue;

      final word = rawWords[i];
      final clean = _stripPunctuation(word).toLowerCase();
      final leading = _leadingPunctuation(word);
      final trailing = _trailingPunctuation(word);

      final rule = _ruleMap[clean];
      final belg = _belgicismMap[clean];
      final extra = _extraContractions[clean];

      if (rule != null) {
        final std = '$leading${rule.standardDutch}$trailing';
        tokens.add(
          DecodedToken(
            surface: word,
            standardEquivalent: std,
            englishGloss: rule.english,
            category: rule.category,
            ruleNote: rule.phoneticTip,
            isReduction: true,
          ),
        );
        stdWords.add(std);
        tips.add(
          '${rule.spokenForm} → ${rule.standardDutch}: ${rule.phoneticTip}',
        );
      } else if (extra != null) {
        final std = '$leading${extra.std}$trailing';
        tokens.add(
          DecodedToken(
            surface: word,
            standardEquivalent: std,
            englishGloss: extra.en,
            category: TussentaalCategory.reduction,
            ruleNote: extra.note,
            isReduction: true,
          ),
        );
        stdWords.add(std);
        tips.add('$clean → ${extra.std}: ${extra.note}');
      } else if (belg != null) {
        final std = '$leading${belg.nederlands}$trailing';
        tokens.add(
          DecodedToken(
            surface: word,
            standardEquivalent: std,
            englishGloss: belg.english,
            category: TussentaalCategory.lexicon,
            ruleNote: belg.usageNote,
            isBelgicism: true,
          ),
        );
        stdWords.add(word);
        tips.add('${belg.vlaams} (NL: ${belg.nederlands}): ${belg.usageNote}');
      } else {
        tokens.add(
          DecodedToken(
            surface: word,
            standardEquivalent: word,
            englishGloss: '',
          ),
        );
        stdWords.add(word);
      }
      i += 1;
    }

    final chunks = segmentProsodicChunks(trimmed);
    final clearOut =
        (knownClearDutch != null && knownClearDutch.trim().isNotEmpty)
        ? knownClearDutch.trim()
        : stdWords.join(' ');

    if (tips.isEmpty && trimmed.toLowerCase().contains('g')) {
      tips.add(
        'Soft Flemish G: Pronounce "g" gently at the front/middle palate, never harsh like Northern Dutch.',
      );
    }

    return DecodedSentence(
      rawText: trimmed,
      clearStandardText: clearOut,
      englishTranslation: knownEnglish?.trim() ?? '',
      tokens: tokens,
      prosodicChunks: chunks,
      acousticTips: tips.take(4).toList(),
    );
  }

  /// Splits speech into rhythmic 2–5 word listening chunks along natural Dutch clause cues.
  List<String> segmentProsodicChunks(String sentence) {
    final normalized = sentence.trim();
    if (normalized.isEmpty) return const [];

    // First split by punctuation marks keeping delimiters attached.
    final clauseParts = normalized
        .split(RegExp(r'(?<=[,?!.;:])\s+'))
        .where((s) => s.trim().isNotEmpty)
        .toList();

    final chunks = <String>[];
    const splitWords = {
      'en',
      'of',
      'maar',
      'want',
      'omdat',
      'als',
      'dan',
      'voor',
      'naar',
    };

    for (final clause in clauseParts) {
      final words = clause.trim().split(RegExp(r'\s+'));
      if (words.length <= 5) {
        chunks.add(clause.trim());
        continue;
      }
      final buffer = <String>[];
      for (final w in words) {
        final clean = _stripPunctuation(w).toLowerCase();
        if (buffer.length >= 3 && splitWords.contains(clean)) {
          chunks.add(buffer.join(' '));
          buffer.clear();
        }
        buffer.add(w);
        if (buffer.length >= 5) {
          chunks.add(buffer.join(' '));
          buffer.clear();
        }
      }
      if (buffer.isNotEmpty) {
        chunks.add(buffer.join(' '));
      }
    }
    return chunks;
  }

  static String _leadingPunctuation(String token) {
    final match = RegExp(r'^([¿¡"(\[]+)').firstMatch(token);
    return match?.group(1) ?? '';
  }

  static String _trailingPunctuation(String token) {
    final match = RegExp(r'([.,!?;:")\]]+)$').firstMatch(token);
    return match?.group(1) ?? '';
  }

  static String _stripPunctuation(String token) {
    return token
        .replaceAll(RegExp(r'^[¿¡"(\[]+'), '')
        .replaceAll(RegExp(r'[.,!?;:")\]]+$'), '');
  }
}
