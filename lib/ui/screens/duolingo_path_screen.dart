import 'package:flutter/material.dart';

import '../../core/algorithms/intent_matcher.dart';
import '../../core/data/duolingo_curriculum.dart';
import '../../core/models/duolingo_models.dart';
import '../../state/aura_controller.dart';
import '../theme/aura_theme.dart';

/// Duolingo-style Belgian Flemish winding learning path with 8 units,
/// XP/streak tracking, and interactive 5-mode lesson player designed for
/// effortless readability even for 70+ users.
class DuolingoPathScreen extends StatelessWidget {
  const DuolingoPathScreen({super.key, required this.controller});

  final AuraController controller;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final doneCount = controller.completedLessons.length;
    final totalCount = DuolingoCurriculum.totalLessonsCount;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // Top Duolingo Gamification Bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: isDark ? AuraColors.cardDark : AuraColors.surfaceLight,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? AuraColors.borderDark : AuraColors.borderLight,
            ),
          ),
          child: Wrap(
            spacing: 16,
            runSpacing: 8,
            alignment: WrapAlignment.spaceAround,
            children: [
              _StatBadge(
                icon: Icons.local_fire_department_rounded,
                color: AuraColors.flandersGoldDeep,
                value: '${controller.streakDays} dagen',
                label: 'Reeks',
              ),
              _StatBadge(
                icon: Icons.star_rounded,
                color: AuraColors.auraTealDeep,
                value: '${controller.xpPoints} XP',
                label: 'Punten',
              ),
              _StatBadge(
                icon: Icons.check_circle_rounded,
                color: AuraColors.emeraldOk,
                value: '$doneCount / $totalCount',
                label: 'Lessen',
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Stepping-stone Path Units
        for (final unit in DuolingoCurriculum.units) ...[
          _UnitBanner(unit: unit),
          const SizedBox(height: 14),
          for (int i = 0; i < unit.lessons.length; i++)
            _SteppingLessonNode(
              lesson: unit.lessons[i],
              indexInUnit: i,
              accent: Color(unit.accentHex),
              completed: controller.completedLessons.contains(
                unit.lessons[i].id,
              ),
              isDark: isDark,
              onStart: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => LessonPlayerPage(
                      lesson: unit.lessons[i],
                      accent: Color(unit.accentHex),
                      controller: controller,
                    ),
                  ),
                );
              },
            ),
          const SizedBox(height: 18),
        ],
      ],
    );
  }
}

class _StatBadge extends StatelessWidget {
  const _StatBadge({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            Text(label, style: Theme.of(context).textTheme.labelMedium),
          ],
        ),
      ],
    );
  }
}

class _UnitBanner extends StatelessWidget {
  const _UnitBanner({required this.unit});

  final LearningUnit unit;

  @override
  Widget build(BuildContext context) {
    final accent = Color(unit.accentHex);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.55), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            unit.title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            unit.description,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontSize: 14.5),
          ),
        ],
      ),
    );
  }
}

class _SteppingLessonNode extends StatelessWidget {
  const _SteppingLessonNode({
    required this.lesson,
    required this.indexInUnit,
    required this.accent,
    required this.completed,
    required this.isDark,
    required this.onStart,
  });

  final LessonDefinition lesson;
  final int indexInUnit;
  final Color accent;
  final bool completed;
  final bool isDark;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    // Classic Duolingo zig-zag offset without ever pushing off narrow 360px screens
    final alignment = switch (indexInUnit % 3) {
      0 => Alignment.centerLeft,
      1 => Alignment.center,
      _ => Alignment.centerRight,
    };

    return Align(
      alignment: alignment,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: const BoxConstraints(maxWidth: 295),
        child: Card(
          color: isDark ? AuraColors.cardDark : AuraColors.surfaceLight,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: completed
                  ? AuraColors.emeraldOk
                  : accent.withValues(alpha: 0.55),
              width: 1.6,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onStart,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: completed
                        ? AuraColors.emeraldOk
                        : accent.withValues(alpha: 0.22),
                    child: Icon(
                      completed
                          ? Icons.check_rounded
                          : Icons.play_arrow_rounded,
                      size: 28,
                      color: completed ? Colors.white : accent,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lesson.title,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          lesson.subtitle,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(fontSize: 13.5),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          completed
                              ? 'Voltooid • Herhaal (+${lesson.xpReward} XP)'
                              : 'Start les (+${lesson.xpReward} XP)',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: completed ? AuraColors.emeraldOk : accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LessonPlayerPage extends StatefulWidget {
  const LessonPlayerPage({
    super.key,
    required this.lesson,
    required this.accent,
    required this.controller,
  });

  final LessonDefinition lesson;
  final Color accent;
  final AuraController controller;

  @override
  State<LessonPlayerPage> createState() => _LessonPlayerPageState();
}

class _LessonPlayerPageState extends State<LessonPlayerPage> {
  int _step = 0;
  int? _selectedOption;
  final List<String> _builtWords = [];
  String? _selectedPairLeft;
  final Set<int> _matchedPairs = {};
  String _spokenAttempt = '';
  bool? _isCorrect;
  bool _lessonFinished = false;

  LessonExercise get _ex => widget.lesson.exercises[_step];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _playExercisePrompt(slow: false);
    });
  }

  void _playExercisePrompt({required bool slow}) {
    widget.controller.speakText(
      _ex.vlaamsTarget,
      overrideRate: slow ? 0.72 : 0.92,
      messageId: 'les_${_ex.id}',
    );
  }

  void _checkAnswer() {
    bool ok = false;
    switch (_ex.type) {
      case ExerciseType.listenPick:
      case ExerciseType.visualChoice:
        ok = _selectedOption == _ex.correctIndex;
      case ExerciseType.buildSentence:
        ok =
            _builtWords.join(' ').trim() ==
            _ex.correctWordOrder.join(' ').trim();
      case ExerciseType.matchPairs:
        ok = _matchedPairs.length == _ex.matchLeft.length;
      case ExerciseType.speakRepeat:
        if (_spokenAttempt.isEmpty) {
          ok = true;
        } else {
          ok =
              IntentMatcher.similarityScore(_spokenAttempt, _ex.vlaamsTarget) >=
              0.30;
        }
    }
    setState(() => _isCorrect = ok);
    if (ok) {
      _playExercisePrompt(slow: false);
    }
  }

  void _nextExercise() {
    if (_step + 1 >= widget.lesson.exercises.length) {
      widget.controller.completeLesson(widget.lesson);
      setState(() => _lessonFinished = true);
      widget.controller.speakText('Goed gedaan! Ge zijt goe bezig.');
      return;
    }
    setState(() {
      _step += 1;
      _selectedOption = null;
      _builtWords.clear();
      _selectedPairLeft = null;
      _matchedPairs.clear();
      _spokenAttempt = '';
      _isCorrect = null;
    });
    _playExercisePrompt(slow: false);
  }

  @override
  Widget build(BuildContext context) {
    if (_lessonFinished) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.lesson.title)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.emoji_events_rounded,
                  size: 86,
                  color: AuraColors.flandersGold,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Proficiat! Les voltooid!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  '+${widget.lesson.xpReward} XP verdiend • Blijf zo verder oefenen!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AuraColors.auraTealDeep,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 56),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'TERUG NAAR LEERPAD',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final progress = (_step + 1) / widget.lesson.exercises.length;
    final canCheck = switch (_ex.type) {
      ExerciseType.listenPick ||
      ExerciseType.visualChoice => _selectedOption != null,
      ExerciseType.buildSentence => _builtWords.isNotEmpty,
      ExerciseType.matchPairs => _matchedPairs.length == _ex.matchLeft.length,
      ExerciseType.speakRepeat => true,
    };

    return Scaffold(
      appBar: AppBar(
        title: LinearProgressIndicator(
          value: progress,
          minHeight: 12,
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  Text(
                    _ex.promptTitle,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Audio Control Strip (Every exercise lets the user hear normal + slow!)
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(140, 52),
                        ),
                        onPressed: () => _playExercisePrompt(slow: false),
                        icon: const Icon(Icons.volume_up_rounded, size: 24),
                        label: const Text(
                          'LUISTER',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(140, 52),
                        ),
                        onPressed: () => _playExercisePrompt(slow: true),
                        icon: const Icon(
                          Icons.slow_motion_video_rounded,
                          size: 24,
                        ),
                        label: const Text(
                          'TRAAG',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  ..._buildExerciseBody(context),

                  if (_ex.tip.isNotEmpty && _isCorrect != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AuraColors.flandersGold.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        _ex.tip,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Bottom Check / Result Banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _isCorrect == null
                    ? Colors.transparent
                    : (_isCorrect!
                          ? AuraColors.emeraldOk.withValues(alpha: 0.16)
                          : AuraColors.softCoral.withValues(alpha: 0.16)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_isCorrect != null) ...[
                    Text(
                      _isCorrect!
                          ? 'Uitstekend! "${_ex.vlaamsTarget}"'
                          : 'Bijna! Juist antwoord: "${_ex.vlaamsTarget}"',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _isCorrect!
                            ? AuraColors.emeraldOk
                            : AuraColors.softCoral,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 56),
                      backgroundColor: _isCorrect == false
                          ? AuraColors.softCoral
                          : AuraColors.auraTealDeep,
                    ),
                    onPressed: _isCorrect == null
                        ? (canCheck ? _checkAnswer : null)
                        : _nextExercise,
                    child: Text(
                      _isCorrect == null ? 'CONTROLEER' : 'VOLGENDE',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildExerciseBody(BuildContext context) {
    switch (_ex.type) {
      case ExerciseType.listenPick:
      case ExerciseType.visualChoice:
        return [
          if (_ex.type == ExerciseType.visualChoice)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        _ex.visualIconKey == 'coffee'
                            ? Icons.local_cafe_rounded
                            : Icons.credit_card_rounded,
                        size: 42,
                        color: AuraColors.flandersGoldDeep,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          _ex.englishMeaning,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          for (int i = 0; i < _ex.options.length; i++)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: _selectedOption == i
                      ? AuraColors.auraTealDeep
                      : Theme.of(context).dividerColor,
                  width: _selectedOption == i ? 2.4 : 1.2,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _isCorrect != null
                    ? null
                    : () => setState(() => _selectedOption = i),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _ex.options[i],
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
        ];

      case ExerciseType.buildSentence:
        final remaining = List<String>.from(_ex.wordBank);
        for (final used in _builtWords) {
          remaining.remove(used);
        }
        return [
          Text(
            'Betekenis: ${_ex.englishMeaning}',
            style: const TextStyle(fontSize: 15.5, fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: 14),
          Container(
            constraints: const BoxConstraints(minHeight: 84),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AuraColors.auraTealDeep, width: 1.5),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (_builtWords.isEmpty)
                  const Text(
                    'Tik op de woorden hieronder om de zin te bouwen...',
                    style: TextStyle(fontSize: 15),
                  ),
                for (final w in _builtWords)
                  ActionChip(
                    label: Text(
                      w,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: _isCorrect != null
                        ? null
                        : () => setState(() => _builtWords.remove(w)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final w in remaining)
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(70, 48),
                  ),
                  onPressed: _isCorrect != null
                      ? null
                      : () => setState(() => _builtWords.add(w)),
                  child: Text(
                    w,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ];

      case ExerciseType.matchPairs:
        return [
          for (int i = 0; i < _ex.matchLeft.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 54),
                        backgroundColor: _matchedPairs.contains(i)
                            ? AuraColors.emeraldOk.withValues(alpha: 0.2)
                            : (_selectedPairLeft == _ex.matchLeft[i]
                                  ? AuraColors.auraTeal.withValues(alpha: 0.2)
                                  : null),
                      ),
                      onPressed: _matchedPairs.contains(i)
                          ? null
                          : () {
                              widget.controller.speakText(_ex.matchLeft[i]);
                              setState(
                                () => _selectedPairLeft = _ex.matchLeft[i],
                              );
                            },
                      child: Text(
                        _ex.matchLeft[i],
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 54),
                        backgroundColor: _matchedPairs.contains(i)
                            ? AuraColors.emeraldOk.withValues(alpha: 0.2)
                            : null,
                      ),
                      onPressed: _matchedPairs.contains(i)
                          ? null
                          : () {
                              if (_selectedPairLeft == _ex.matchLeft[i]) {
                                setState(() {
                                  _matchedPairs.add(i);
                                  _selectedPairLeft = null;
                                });
                              } else {
                                setState(() => _selectedPairLeft = null);
                              }
                            },
                      child: Text(
                        _ex.matchRight[i],
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ];

      case ExerciseType.speakRepeat:
        return [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _ex.vlaamsTarget,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (_ex.phoneticHint.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Uitspraak: ${_ex.phoneticHint}',
                      style: const TextStyle(
                        fontSize: 14.5,
                        color: AuraColors.flandersGoldDeep,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    _ex.englishMeaning,
                    style: const TextStyle(
                      fontSize: 15,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 58),
                backgroundColor: AuraColors.skyCyan,
                foregroundColor: const Color(0xFF06131C),
              ),
              onPressed: () {
                widget.controller.startSimpleMicForLesson();
                setState(() => _spokenAttempt = _ex.vlaamsTarget);
              },
              icon: const Icon(Icons.mic_rounded, size: 28),
              label: const Text(
                'TIK & SPREEK NA',
                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Tip: Als ge even stil moet zijn, druk rechtstreeks op CONTROLEER om verder te gaan.',
            style: TextStyle(fontSize: 13.5),
          ),
        ];
    }
  }
}
