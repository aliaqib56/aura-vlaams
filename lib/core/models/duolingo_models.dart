import 'vlaams_models.dart';

enum ExerciseType {
  listenPick,    // Hear nl-BE audio -> choose correct meaning
  buildSentence, // Tap word bank tiles in order
  matchPairs,    // Match 4 Flemish <-> Standard/English pairs
  speakRepeat,   // Speak Flemish phrase into mic
  visualChoice,  // Picture/icon + situation -> choose Flemish reply
}

enum TextScalePreset {
  normal,     // 1.0x
  large,      // 1.18x (Recommended default)
  extraLarge, // 1.35x (70+ Senior Comfort)
}

class LessonExercise {
  const LessonExercise({
    required this.id,
    required this.type,
    required this.promptTitle,
    required this.vlaamsTarget,
    required this.clearDutch,
    required this.englishMeaning,
    this.options = const [],
    this.correctIndex = 0,
    this.wordBank = const [],
    this.correctWordOrder = const [],
    this.matchLeft = const [],
    this.matchRight = const [],
    this.visualIconKey = '',
    this.phoneticHint = '',
    this.tip = '',
  });

  final String id;
  final ExerciseType type;
  final String promptTitle;
  final String vlaamsTarget;
  final String clearDutch;
  final String englishMeaning;
  final List<String> options;
  final int correctIndex;
  final List<String> wordBank;
  final List<String> correctWordOrder;
  final List<String> matchLeft;
  final List<String> matchRight;
  final String visualIconKey;
  final String phoneticHint;
  final String tip;
}

class LessonDefinition {
  const LessonDefinition({
    required this.id,
    required this.unitId,
    required this.title,
    required this.subtitle,
    required this.xpReward,
    required this.exercises,
  });

  final String id;
  final String unitId;
  final String title;
  final String subtitle;
  final int xpReward;
  final List<LessonExercise> exercises;
}

class LearningUnit {
  const LearningUnit({
    required this.id,
    required this.unitNumber,
    required this.title,
    required this.description,
    required this.domain,
    required this.accentHex,
    required this.lessons,
  });

  final String id;
  final int unitNumber;
  final String title;
  final String description;
  final ScenarioDomain domain;
  final int accentHex;
  final List<LessonDefinition> lessons;
}
