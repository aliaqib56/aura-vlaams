import 'package:flutter/material.dart';

import '../../core/algorithms/tussentaal_decoder.dart';
import '../../core/data/vlaams_corpus.dart';
import '../../core/models/vlaams_models.dart';
import '../../state/aura_controller.dart';
import '../theme/aura_theme.dart';
import '../widgets/phonetic_radar_painter.dart';
import '../widgets/xray_sentence_strip.dart';

class ListeningLabScreen extends StatefulWidget {
  const ListeningLabScreen({super.key, required this.controller});

  final AuraController controller;

  @override
  State<ListeningLabScreen> createState() => _ListeningLabScreenState();
}

class _ListeningLabScreenState extends State<ListeningLabScreen> {
  final TussentaalDecoder _decoder = TussentaalDecoder();

  int _subTab = 0; // 0 = FSRS Luisterquiz, 1 = Klank & Code, 2 = Woordenboek
  int _quizIndex = 0;
  int? _selectedAnswer;
  bool _revealedText = false;
  bool _showFlemishDiagram = true;
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              style: const ButtonStyle(
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              segments: const [
                ButtonSegment(
                  value: 0,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('FSRS Quiz', style: TextStyle(fontSize: 12)),
                  ),
                ),
                ButtonSegment(
                  value: 1,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Tussentaal', style: TextStyle(fontSize: 12)),
                  ),
                ),
                ButtonSegment(
                  value: 2,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Vlaams ↔ NL', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
              selected: {_subTab},
              onSelectionChanged: (s) => setState(() => _subTab = s.first),
            ),
          ),
        ),
        Expanded(
          child: switch (_subTab) {
            0 => _buildQuizTab(context),
            1 => _buildCodeLabTab(context),
            _ => _buildDictionaryTab(context),
          },
        ),
      ],
    );
  }

  Widget _buildQuizTab(BuildContext context) {
    final c = widget.controller;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final queue = c.prioritizedQuizQueue;
    final card = queue[_quizIndex % queue.length];
    final cardState = c.fsrsStates[card.id];
    final decoded = _decoder.decode(
      card.tussentaalAudioText,
      knownClearDutch: card.clearStandardText,
      knownEnglish: card.englishMeaning,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AuraColors.cardDark : AuraColors.surfaceLight,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: AuraColors.auraTeal.withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AuraColors.flandersGold.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      card.domain.name.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AuraColors.flandersGold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      cardState == null
                          ? 'Nieuwe luisterkaart'
                          : 'FSRS S=${cardState.stability.toStringAsFixed(1)}d • ${cardState.reps}x',
                      textAlign: TextAlign.end,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Luister eerst naar het Vlaams zonder te lezen. Wat zegt de spreker?',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () => c.speakText(
                      card.tussentaalAudioText,
                      overrideRate: c.speechRate,
                      messageId: card.id,
                    ),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text('Speel (${c.speechRate.toStringAsFixed(2)}x)'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => c.speakText(
                      card.tussentaalAudioText,
                      overrideRate: 0.72,
                      messageId: card.id,
                    ),
                    icon: const Icon(Icons.slow_motion_video_rounded),
                    label: const Text('Traag (0.72x)'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () =>
                        setState(() => _revealedText = !_revealedText),
                    icon: Icon(
                      _revealedText
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                    ),
                    label: Text(_revealedText ? 'Verberg tekst' : 'Toon X-Ray'),
                  ),
                ],
              ),

              if (_revealedText || _selectedAnswer != null) ...[
                const SizedBox(height: 14),
                XraySentenceStrip(
                  decoded: decoded,
                  highlightStart: c.activeTtsMessageId == card.id
                      ? c.highlightStart
                      : -1,
                  highlightEnd: c.activeTtsMessageId == card.id
                      ? c.highlightEnd
                      : -1,
                ),
                const SizedBox(height: 8),
                Text(
                  'Standaard NL: ${card.clearStandardText}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AuraColors.skyCyan,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (int i = 0; i < card.options.length; i++)
          _OptionButton(
            text: card.options[i],
            selected: _selectedAnswer == i,
            isCorrect: i == card.correctIndex,
            revealed: _selectedAnswer != null,
            onTap: _selectedAnswer != null
                ? null
                : () {
                    setState(() {
                      _selectedAnswer = i;
                      _revealedText = true;
                    });
                  },
          ),

        if (_selectedAnswer != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AuraColors.flandersGold.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AuraColors.flandersGold.withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Akoestische code: ${card.acousticFeatureTag}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AuraColors.flandersGold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(card.phoneticTip),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Hoe vlot hebt ge dit verstaan? (FSRS plant de herhaling)',
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final r in const [
                (FsrsRating.again, 'Gemist', AuraColors.softCoral),
                (FsrsRating.hard, 'Moeilijk', AuraColors.flandersGold),
                (FsrsRating.good, 'Goed', AuraColors.auraTeal),
                (FsrsRating.easy, 'Vlot!', AuraColors.emeraldOk),
              ])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: r.$3.withValues(alpha: 0.22),
                        foregroundColor: r.$3,
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 2,
                        ),
                      ),
                      onPressed: () {
                        c.rateListeningCard(card.id, r.$1);
                        setState(() {
                          _selectedAnswer = null;
                          _revealedText = false;
                          _quizIndex = (_quizIndex + 1) % queue.length;
                        });
                      },
                      child: Text(
                        r.$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildCodeLabTab(BuildContext context) {
    final c = widget.controller;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            ChoiceChip(
              label: const Text('Zachte Vlaamse G'),
              selected: _showFlemishDiagram,
              onSelected: (_) => setState(() => _showFlemishDiagram = true),
            ),
            ChoiceChip(
              label: const Text('Harde Hollandse G'),
              selected: !_showFlemishDiagram,
              onSelected: (_) => setState(() => _showFlemishDiagram = false),
            ),
          ],
        ),
        const SizedBox(height: 10),
        FlemishArticulationDiagram(showFlemishMode: _showFlemishDiagram),
        const SizedBox(height: 16),
        Text(
          'Tijd & Getallen in Vlaanderen',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        for (final entry in VlaamsCorpus.belgianNumberTips.entries)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            color: isDark ? AuraColors.cardDark : AuraColors.surfaceLight,
            child: ListTile(
              title: Text(
                entry.key,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(entry.value),
              trailing: IconButton(
                icon: const Icon(Icons.volume_up_rounded),
                onPressed: () => c.speakText(entry.key, overrideRate: 0.78),
              ),
            ),
          ),
        const SizedBox(height: 14),
        Text(
          '24 Essentiële Tussentaal-Samentrekkingen',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        for (final rule in VlaamsCorpus.tussentaalRules)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            color: isDark ? AuraColors.cardDark : AuraColors.surfaceLight,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          rule.spokenForm,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AuraColors.flandersGold,
                          ),
                        ),
                      ),
                      const Text('  →  '),
                      Expanded(
                        child: Text(
                          rule.standardDutch,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AuraColors.auraTeal,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () =>
                            c.speakText(rule.exampleVlaams, overrideRate: 0.80),
                        icon: const Icon(Icons.volume_up_rounded),
                      ),
                    ],
                  ),
                  Text(
                    'EN: ${rule.english}',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(rule.phoneticTip, style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 6),
                  Text(
                    'Voorbeeld: "${rule.exampleVlaams}"',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AuraColors.skyCyan,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDictionaryTab(BuildContext context) {
    final c = widget.controller;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final q = _searchQuery.trim().toLowerCase();
    final filtered = VlaamsCorpus.belgicisms.where((b) {
      if (q.isEmpty) return true;
      return b.vlaams.toLowerCase().contains(q) ||
          b.nederlands.toLowerCase().contains(q) ||
          b.english.toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: TextField(
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              hintText:
                  'Zoek Vlaams woord (bv. patatten, klever, voorschrift)...',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
            itemCount: filtered.length,
            itemBuilder: (context, idx) {
              final b = filtered[idx];
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                color: isDark ? AuraColors.cardDark : AuraColors.surfaceLight,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              b.vlaams,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: AuraColors.auraTeal,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'NL: ${b.nederlands} • ${b.english}',
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelMedium,
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () =>
                                c.speakText(b.vlaams, overrideRate: 0.78),
                            icon: const Icon(Icons.volume_up_rounded),
                          ),
                        ],
                      ),
                      Text(
                        'Uitspraak: ${b.phoneticGuide}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AuraColors.flandersGold,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(b.usageNote, style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.text,
    required this.selected,
    required this.isCorrect,
    required this.revealed,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final bool isCorrect;
  final bool revealed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Color border = isDark ? AuraColors.borderDark : AuraColors.borderLight;
    Color fill = isDark ? AuraColors.surfaceDark : AuraColors.surfaceLight;

    if (revealed) {
      if (isCorrect) {
        border = AuraColors.emeraldOk;
        fill = AuraColors.emeraldOk.withValues(alpha: 0.16);
      } else if (selected) {
        border = AuraColors.softCoral;
        fill = AuraColors.softCoral.withValues(alpha: 0.16);
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: fill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: border, width: 1.4),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
              if (revealed && isCorrect)
                const Icon(
                  Icons.check_circle_rounded,
                  color: AuraColors.emeraldOk,
                )
              else if (revealed && selected)
                const Icon(Icons.cancel_rounded, color: AuraColors.softCoral),
            ],
          ),
        ),
      ),
    );
  }
}
