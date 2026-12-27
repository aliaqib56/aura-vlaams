import 'package:flutter/material.dart';

import '../../core/algorithms/intent_matcher.dart';
import '../../core/algorithms/tussentaal_decoder.dart';
import '../../core/data/scenarios_data.dart';
import '../../core/models/vlaams_models.dart';
import '../../state/aura_controller.dart';
import '../theme/aura_theme.dart';
import '../widgets/scene_board_painter.dart';
import '../widgets/xray_sentence_strip.dart';

class ScenariosScreen extends StatelessWidget {
  const ScenariosScreen({super.key, required this.controller});

  final AuraController controller;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Text(
          'Vlaamse Praktijksituaties',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 4),
        Text(
          'Interactieve visuele kaarten + live rollenspellen voor de markt, het ziekenhuis, de apotheek en meer.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 14),
        for (final scenario in ScenariosData.all)
          _ScenarioTile(
            scenario: scenario,
            completed: controller.completedScenarios.contains(scenario.id),
            isDark: isDark,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ScenarioPracticePage(
                    scenario: scenario,
                    controller: controller,
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

class _ScenarioTile extends StatelessWidget {
  const _ScenarioTile({
    required this.scenario,
    required this.completed,
    required this.isDark,
    required this.onTap,
  });

  final ScenarioDefinition scenario;
  final bool completed;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Color(scenario.accentHex);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isDark ? AuraColors.cardDark : AuraColors.surfaceLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: accent.withValues(alpha: 0.35)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  _iconForDomain(scenario.domain),
                  color: accent,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            scenario.title,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        if (completed)
                          const Icon(
                            Icons.verified_rounded,
                            color: AuraColors.emeraldOk,
                            size: 20,
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      scenario.subtitle,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        _MiniTag(text: scenario.locationBadge, color: accent),
                        _MiniTag(
                          text: scenario.difficultyLabel,
                          color: AuraColors.skyCyan,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }

  static IconData _iconForDomain(ScenarioDomain d) {
    switch (d) {
      case ScenarioDomain.market:
        return Icons.storefront_rounded;
      case ScenarioDomain.hospital:
        return Icons.local_hospital_rounded;
      case ScenarioDomain.pharmacy:
        return Icons.medication_rounded;
      case ScenarioDomain.bakery:
        return Icons.bakery_dining_rounded;
      case ScenarioDomain.municipality:
        return Icons.account_balance_rounded;
      case ScenarioDomain.transit:
        return Icons.train_rounded;
      case ScenarioDomain.daily:
        return Icons.chat_bubble_rounded;
    }
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class ScenarioPracticePage extends StatefulWidget {
  const ScenarioPracticePage({
    super.key,
    required this.scenario,
    required this.controller,
  });

  final ScenarioDefinition scenario;
  final AuraController controller;

  @override
  State<ScenarioPracticePage> createState() => _ScenarioPracticePageState();
}

class _ScenarioPracticePageState extends State<ScenarioPracticePage> {
  final TussentaalDecoder _decoder = TussentaalDecoder();
  final TextEditingController _customCtrl = TextEditingController();

  late String _turnId;
  VisualHotspot? _selectedHotspot;
  String? _upgradeFeedback;

  @override
  void initState() {
    super.initState();
    _turnId = widget.scenario.entryTurnId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _speakCurrentTurn();
    });
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    super.dispose();
  }

  ScenarioTurn get _turn =>
      widget.scenario.turns[_turnId] ??
      widget.scenario.turns[widget.scenario.entryTurnId]!;

  void _speakCurrentTurn({double? rate}) {
    final t = _turn;
    final text = widget.controller.tussentaalLevel == 0
        ? t.clearText
        : t.tussentaalText;
    widget.controller.speakText(
      text,
      overrideRate: rate,
      messageId: 'sc_${widget.scenario.id}_${t.id}',
    );
  }

  void _chooseReply(ReplyOption option) {
    setState(() {
      _upgradeFeedback = option.naturalUpgradeNote;
      final nextId = _turn.nextTurnByIntent[option.intentKey];
      if (nextId != null && widget.scenario.turns.containsKey(nextId)) {
        _turnId = nextId;
      }
    });
    if (_turn.isTerminal) {
      widget.controller.markScenarioCompleted(widget.scenario.id);
    }
    _speakCurrentTurn();
  }

  void _submitCustomReply() {
    final txt = _customCtrl.text.trim();
    if (txt.isEmpty || _turn.suggestedReplies.isEmpty) return;
    _customCtrl.clear();
    final matched = IntentMatcher.matchBestReply(txt, _turn.suggestedReplies);
    if (matched != null) {
      _chooseReply(matched);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final t = _turn;
        final activeLine = c.tussentaalLevel == 0
            ? t.clearText
            : t.tussentaalText;
        final decoded = _decoder.decode(
          activeLine,
          knownClearDutch: t.clearText,
          knownEnglish: t.englishText,
        );
        final msgId = 'sc_${widget.scenario.id}_${t.id}';
        final highlightThis = c.activeTtsMessageId == msgId;

        return Scaffold(
          appBar: AppBar(
            title: Text(widget.scenario.title),
            actions: [
              IconButton(
                tooltip: 'Herstart scène',
                onPressed: () {
                  setState(() {
                    _turnId = widget.scenario.entryTurnId;
                    _upgradeFeedback = null;
                  });
                  _speakCurrentTurn();
                },
                icon: const Icon(Icons.replay_rounded),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
            children: [
              InteractiveSceneBoard(
                scenario: widget.scenario,
                selectedHotspotId: _selectedHotspot?.id,
                onHotspotTap: (hs) {
                  setState(() => _selectedHotspot = hs);
                  c.speakText(hs.quickPhraseVlaams, overrideRate: 0.84);
                },
              ),

              if (_selectedHotspot != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AuraColors.auraTeal.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AuraColors.auraTeal.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_selectedHotspot!.labelVlaams}  (NL: ${_selectedHotspot!.labelStandard} • ${_selectedHotspot!.english})',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AuraColors.auraTeal,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Zeg: "${_selectedHotspot!.quickPhraseVlaams}"',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        'Je hoort vaak: "${_selectedHotspot!.tussentaalSample}"',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AuraColors.cardDark : AuraColors.surfaceLight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark
                        ? AuraColors.borderDark
                        : AuraColors.borderLight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.speakerName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AuraColors.flandersGold,
                                ),
                              ),
                              Text(
                                t.speakerRole,
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => _speakCurrentTurn(),
                          icon: const Icon(Icons.volume_up_rounded, size: 18),
                          label: const Text('Luister'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    XraySentenceStrip(
                      decoded: decoded,
                      highlightStart: highlightThis ? c.highlightStart : -1,
                      highlightEnd: highlightThis ? c.highlightEnd : -1,
                      showXrayBadges: true,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      t.englishText,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(fontStyle: FontStyle.italic, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      t.audioTip,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AuraColors.skyCyan,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => c.triggerAcousticZoom(
                            decoded,
                            1,
                            messageId: msgId,
                          ),
                          icon: const Icon(
                            Icons.slow_motion_video_rounded,
                            size: 16,
                          ),
                          label: const Text('Traag in blokken'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => c.triggerAcousticZoom(
                            decoded,
                            2,
                            messageId: msgId,
                          ),
                          icon: const Icon(Icons.translate_rounded, size: 16),
                          label: const Text('Standaard NL'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (_upgradeFeedback != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AuraColors.emeraldOk.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AuraColors.emeraldOk.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    _upgradeFeedback!,
                    style: const TextStyle(
                      color: AuraColors.emeraldOk,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 14),
              if (t.isTerminal)
                Card(
                  color: AuraColors.emeraldOk.withValues(alpha: 0.14),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.celebration_rounded,
                          color: AuraColors.emeraldOk,
                          size: 34,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Scène voltooid! Ge hebt dit gesprek in echt Vlaams doorlopen.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 10),
                        FilledButton(
                          onPressed: () {
                            setState(() {
                              _turnId = widget.scenario.entryTurnId;
                              _upgradeFeedback = null;
                            });
                            _speakCurrentTurn();
                          },
                          child: const Text('Nog een keer oefenen'),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                Text(
                  'Jouw antwoord (tik of typ/spreek zelf):',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                for (final opt in t.suggestedReplies)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: isDark
                        ? AuraColors.surfaceDark
                        : AuraColors.surfaceLight,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: AuraColors.auraTeal.withValues(alpha: 0.35),
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _chooseReply(opt),
                      child: Padding(
                        padding: const EdgeInsets.all(13),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    opt.labelVlaams,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => c.speakText(
                                    opt.labelVlaams,
                                    overrideRate: 0.80,
                                  ),
                                  icon: const Icon(
                                    Icons.volume_up_rounded,
                                    size: 18,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              'Uitspraak: ${opt.phoneticHint}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AuraColors.flandersGold,
                              ),
                            ),
                            Text(
                              opt.english,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _customCtrl,
                        onSubmitted: (_) => _submitCustomReply(),
                        decoration: const InputDecoration(
                          hintText:
                              'Of typ uw eigen antwoord (ook kort/gebroken)...',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _submitCustomReply,
                      child: const Text('Stuur'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
