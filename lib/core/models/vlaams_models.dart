/// Pure Dart domain models for AURA Vlaams (Belgian Dutch comprehension & voice coach).

enum TussentaalCategory {
  enclitic,
  reduction,
  pronoun,
  article,
  lexicon,
  negation,
}

enum ScenarioDomain {
  market,
  hospital,
  pharmacy,
  bakery,
  municipality,
  transit,
  daily,
}

enum FsrsCardPhase {
  newCard,
  learning,
  review,
  relearning,
}

enum FsrsRating {
  again, // Missed it completely
  hard,  // Caught bits after slowing
  good,  // Understood clearly
  easy,  // Instant reflex at normal speed
}

class TussentaalRule {
  const TussentaalRule({
    required this.id,
    required this.spokenForm,
    required this.standardDutch,
    required this.english,
    required this.category,
    required this.phoneticTip,
    required this.exampleVlaams,
    required this.exampleStandard,
    required this.exampleEnglish,
  });

  final String id;
  final String spokenForm;
  final String standardDutch;
  final String english;
  final TussentaalCategory category;
  final String phoneticTip;
  final String exampleVlaams;
  final String exampleStandard;
  final String exampleEnglish;
}

class BelgicismEntry {
  const BelgicismEntry({
    required this.vlaams,
    required this.nederlands,
    required this.english,
    required this.phoneticGuide,
    required this.domain,
    required this.usageNote,
    required this.registerLevel,
  });

  final String vlaams;
  final String nederlands;
  final String english;
  final String phoneticGuide;
  final ScenarioDomain domain;
  final String usageNote;
  final String registerLevel;
}

class DecodedToken {
  const DecodedToken({
    required this.surface,
    required this.standardEquivalent,
    required this.englishGloss,
    this.category,
    this.ruleNote,
    this.isReduction = false,
    this.isBelgicism = false,
  });

  final String surface;
  final String standardEquivalent;
  final String englishGloss;
  final TussentaalCategory? category;
  final String? ruleNote;
  final bool isReduction;
  final bool isBelgicism;
}

class DecodedSentence {
  const DecodedSentence({
    required this.rawText,
    required this.clearStandardText,
    required this.englishTranslation,
    required this.tokens,
    required this.prosodicChunks,
    required this.acousticTips,
  });

  final String rawText;
  final String clearStandardText;
  final String englishTranslation;
  final List<DecodedToken> tokens;
  final List<String> prosodicChunks;
  final List<String> acousticTips;

  int get reductionCount => tokens.where((t) => t.isReduction).length;
  int get belgicismCount => tokens.where((t) => t.isBelgicism).length;
}

class VisualHotspot {
  const VisualHotspot({
    required this.id,
    required this.labelVlaams,
    required this.labelStandard,
    required this.english,
    required this.iconCode,
    required this.quickPhraseVlaams,
    required this.quickPhraseEnglish,
    required this.tussentaalSample,
    required this.normX,
    required this.normY,
  });

  final String id;
  final String labelVlaams;
  final String labelStandard;
  final String english;
  final String iconCode;
  final String quickPhraseVlaams;
  final String quickPhraseEnglish;
  final String tussentaalSample;
  final double normX;
  final double normY;
}

class ReplyOption {
  const ReplyOption({
    required this.labelVlaams,
    required this.clearDutch,
    required this.english,
    required this.phoneticHint,
    required this.intentKey,
    required this.naturalUpgradeNote,
  });

  final String labelVlaams;
  final String clearDutch;
  final String english;
  final String phoneticHint;
  final String intentKey;
  final String naturalUpgradeNote;
}

class ScenarioTurn {
  const ScenarioTurn({
    required this.id,
    required this.speakerName,
    required this.speakerRole,
    required this.tussentaalText,
    required this.clearText,
    required this.englishText,
    required this.audioTip,
    required this.suggestedReplies,
    required this.nextTurnByIntent,
    this.isTerminal = false,
  });

  final String id;
  final String speakerName;
  final String speakerRole;
  final String tussentaalText;
  final String clearText;
  final String englishText;
  final String audioTip;
  final List<ReplyOption> suggestedReplies;
  final Map<String, String> nextTurnByIntent;
  final bool isTerminal;
}

class ScenarioDefinition {
  const ScenarioDefinition({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.domain,
    required this.locationBadge,
    required this.difficultyLabel,
    required this.accentHex,
    required this.hotspots,
    required this.turns,
    required this.entryTurnId,
    required this.keyObjectives,
  });

  final String id;
  final String title;
  final String subtitle;
  final ScenarioDomain domain;
  final String locationBadge;
  final String difficultyLabel;
  final int accentHex;
  final List<VisualHotspot> hotspots;
  final Map<String, ScenarioTurn> turns;
  final String entryTurnId;
  final List<String> keyObjectives;
}

class ListeningCard {
  const ListeningCard({
    required this.id,
    required this.domain,
    required this.tussentaalAudioText,
    required this.clearStandardText,
    required this.englishMeaning,
    required this.options,
    required this.correctIndex,
    required this.acousticFeatureTag,
    required this.phoneticTip,
  });

  final String id;
  final ScenarioDomain domain;
  final String tussentaalAudioText;
  final String clearStandardText;
  final String englishMeaning;
  final List<String> options;
  final int correctIndex;
  final String acousticFeatureTag;
  final String phoneticTip;
}

class FsrsCardState {
  const FsrsCardState({
    required this.cardId,
    required this.stability,
    required this.difficulty,
    required this.elapsedDays,
    required this.scheduledDays,
    required this.reps,
    required this.lapses,
    required this.phase,
    this.lastReviewIso,
    this.nextDueIso,
  });

  factory FsrsCardState.initial(String cardId) {
    return FsrsCardState(
      cardId: cardId,
      stability: 0.0,
      difficulty: 5.0,
      elapsedDays: 0.0,
      scheduledDays: 0.0,
      reps: 0,
      lapses: 0,
      phase: FsrsCardPhase.newCard,
    );
  }

  factory FsrsCardState.fromJson(Map<String, dynamic> json) {
    return FsrsCardState(
      cardId: json['cardId'] as String? ?? '',
      stability: (json['stability'] as num?)?.toDouble() ?? 0.0,
      difficulty: (json['difficulty'] as num?)?.toDouble() ?? 5.0,
      elapsedDays: (json['elapsedDays'] as num?)?.toDouble() ?? 0.0,
      scheduledDays: (json['scheduledDays'] as num?)?.toDouble() ?? 0.0,
      reps: json['reps'] as int? ?? 0,
      lapses: json['lapses'] as int? ?? 0,
      phase: FsrsCardPhase.values.firstWhere(
        (e) => e.name == (json['phase'] as String? ?? 'newCard'),
        orElse: () => FsrsCardPhase.newCard,
      ),
      lastReviewIso: json['lastReviewIso'] as String?,
      nextDueIso: json['nextDueIso'] as String?,
    );
  }

  final String cardId;
  final double stability;
  final double difficulty;
  final double elapsedDays;
  final double scheduledDays;
  final int reps;
  final int lapses;
  final FsrsCardPhase phase;
  final String? lastReviewIso;
  final String? nextDueIso;

  Map<String, dynamic> toJson() => {
        'cardId': cardId,
        'stability': stability,
        'difficulty': difficulty,
        'elapsedDays': elapsedDays,
        'scheduledDays': scheduledDays,
        'reps': reps,
        'lapses': lapses,
        'phase': phase.name,
        'lastReviewIso': lastReviewIso,
        'nextDueIso': nextDueIso,
      };
}

class ChatTurn {
  const ChatTurn({
    required this.id,
    required this.isUser,
    required this.text,
    required this.timestampIso,
    required this.sourceTag,
    this.decoded,
    this.englishHint,
    this.naturalUpgrade,
    this.coachingTip,
  });

  final String id;
  final bool isUser;
  final String text;
  final String timestampIso;
  final String sourceTag;
  final DecodedSentence? decoded;
  final String? englishHint;
  final String? naturalUpgrade;
  final String? coachingTip;
}

class ScaffoldRecommendation {
  const ScaffoldRecommendation({
    required this.speechRate,
    required this.tussentaalLevel,
    required this.autoShowXray,
    required this.chunkPauseMs,
    required this.reason,
  });

  final double speechRate;
  final int tussentaalLevel;
  final bool autoShowXray;
  final int chunkPauseMs;
  final String reason;
}
