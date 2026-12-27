import 'package:flutter/material.dart';

import '../../core/models/vlaams_models.dart';
import '../../state/aura_controller.dart';
import '../theme/aura_theme.dart';
import '../widgets/aura_orb_painter.dart';
import '../widgets/xray_sentence_strip.dart';

class LiveCoachScreen extends StatefulWidget {
  const LiveCoachScreen({super.key, required this.controller});

  final AuraController controller;

  @override
  State<LiveCoachScreen> createState() => _LiveCoachScreenState();
}

class _LiveCoachScreenState extends State<LiveCoachScreen> {
  final TextEditingController _textCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _sendInput() {
    final txt = _textCtrl.text.trim();
    if (txt.isEmpty) return;
    _textCtrl.clear();
    widget.controller.sendUserMessage(txt);
    Future.delayed(const Duration(milliseconds: 120), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 80;

    return Column(
      children: [
        // Top Status & Adaptive Vlaams Controls
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 12, 6),
          child: Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _StatusPill(
                      label: c.capabilities.hasBelgianVoice
                          ? 'nl-BE Stem Actief'
                          : (c.geminiApiKey.isNotEmpty
                              ? 'Gemini AI Klaar'
                              : 'Offline Vlaams Coach'),
                      color: c.capabilities.hasBelgianVoice ||
                              c.geminiApiKey.isNotEmpty
                          ? AuraColors.auraTeal
                          : AuraColors.flandersGold,
                    ),
                    _StatusPill(
                      label:
                          '${c.speechRate.toStringAsFixed(2)}x • ${_registerLabel(c.tussentaalLevel)}',
                      color: AuraColors.skyCyan,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'X-Ray Reducties tonen',
                visualDensity: VisualDensity.compact,
                onPressed: c.toggleXrayOverlay,
                icon: Icon(
                  Icons.auto_fix_high_rounded,
                  color: c.showXrayOverlay ? AuraColors.flandersGold : Colors.grey,
                ),
              ),
              IconButton(
                tooltip: 'Engelse hulp tonen',
                visualDensity: VisualDensity.compact,
                onPressed: c.toggleEnglishHints,
                icon: Icon(
                  Icons.translate_rounded,
                  color: c.showEnglishHints ? AuraColors.auraTeal : Colors.grey,
                ),
              ),
            ],
          ),
        ),

        // Context Selector Chips (Free talk, Market, Hospital, Pharmacy, Bakery)
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final entry in const [
                ('vrij', 'Vrij gesprek'),
                ('markt', 'De Markt'),
                ('ziekenhuis', 'Ziekenhuis'),
                ('apotheek', 'Apotheek'),
                ('bakker', 'Bakker'),
                ('werk', 'Gemeente & Werk'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(entry.$2),
                    selected: c.activeContext == entry.$1,
                    onSelected: (_) => c.setContext(entry.$1),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          ),
        ),

        // Compact Biomorphic Orb + Speed Slider + Live Partial Transcript
        if (!keyboardOpen)
          Container(
          margin: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isDark ? AuraColors.surfaceDark : AuraColors.surfaceLight,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isDark ? AuraColors.borderDark : AuraColors.borderLight,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  AuraAcousticOrb(
                    state: c.orbState,
                    energy: c.micEnergy,
                    onTap: c.onOrbTapped,
                    size: 108,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.orbCaption,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontSize: 14.5,
                              ),
                        ),
                        const SizedBox(height: 6),
                        if (c.partialTranscript.isNotEmpty)
                          Text(
                            '"${c.partialTranscript}"',
                            style: const TextStyle(
                              color: AuraColors.skyCyan,
                              fontStyle: FontStyle.italic,
                              fontSize: 13,
                            ),
                          )
                        else
                          Text(
                            c.lastScaffoldingNote,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(fontSize: 12.5),
                          ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Text('Tempo', style: TextStyle(fontSize: 11.5)),
                            Expanded(
                              child: Slider(
                                value: c.speechRate.clamp(0.65, 1.15),
                                min: 0.65,
                                max: 1.15,
                                divisions: 10,
                                onChanged: c.setSpeechRate,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (c.geminiApiKey.isNotEmpty)
                Align(
                  alignment: Alignment.centerRight,
                  child: FilterChip(
                    avatar: const Icon(Icons.bolt_rounded, size: 16),
                    label: Text(
                      c.liveFullDuplexMode
                          ? 'Live Gemini Audio AAN'
                          : 'Schakel Live Audio in',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    selected: c.liveFullDuplexMode,
                    onSelected: c.setLiveFullDuplexEnabled,
                  ),
                ),
            ],
          ),
        ),

        // Conversation Stream with Live Word-Range Highlighting & Acoustic Zoom
        Expanded(
          child: ListView.builder(
            controller: _scrollCtrl,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            itemCount: c.messages.length,
            itemBuilder: (context, idx) {
              final msg = c.messages[idx];
              return _ChatTurnCard(
                turn: msg,
                controller: c,
                isDark: isDark,
                onInspectToken: (tok) => _showTokenModal(context, tok),
              );
            },
          ),
        ),

        // Quick Starter Prompts (especially helpful when starting out!)
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final q in const [
                'Wat betekent goesting?',
                'Ik wil patatten op de markt kopen',
                'Ik heb pijn in mijn buik bij de dokter',
                'Leg uit: wa doedegij?',
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    label: Text(q, style: const TextStyle(fontSize: 11.5)),
                    onPressed: () => c.sendUserMessage(q),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          ),
        ),

        // Bottom Voice + Text Input Dock
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _textCtrl,
                  onSubmitted: (_) => _sendInput(),
                  decoration: InputDecoration(
                    hintText: 'Stel een vraag of oefen Vlaams (NL / EN)...',
                    filled: true,
                    fillColor: isDark ? AuraColors.cardDark : AuraColors.surfaceLight,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide(
                        color: isDark ? AuraColors.borderDark : AuraColors.borderLight,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FloatingActionButton.small(
                heroTag: 'send_msg_btn',
                onPressed: _sendInput,
                backgroundColor: AuraColors.auraTeal,
                foregroundColor: const Color(0xFF041311),
                child: const Icon(Icons.send_rounded),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showTokenModal(BuildContext context, DecodedToken tok) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tok.surface,
                style: Theme.of(ctx).textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              if (tok.standardEquivalent.isNotEmpty)
                Text(
                  'Standaardnederlands: ${tok.standardEquivalent}',
                  style: const TextStyle(
                    color: AuraColors.auraTeal,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              if (tok.englishGloss.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'Betekenis: ${tok.englishGloss}',
                  style: const TextStyle(
                    color: AuraColors.flandersGold,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (tok.ruleNote != null && tok.ruleNote!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(tok.ruleNote!, style: Theme.of(ctx).textTheme.bodyMedium),
              ],
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  widget.controller.speakText(tok.surface, overrideRate: 0.72);
                },
                icon: const Icon(Icons.volume_up_rounded),
                label: const Text('Hoor traag in Vlaams (0.72x)'),
              ),
            ],
          ),
        );
      },
    );
  }

  static String _registerLabel(int lvl) {
    switch (lvl) {
      case 0:
        return 'Klaar NL-BE';
      case 1:
        return 'Licht Vlaams';
      default:
        return 'Echt Vlaams';
    }
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _ChatTurnCard extends StatelessWidget {
  const _ChatTurnCard({
    required this.turn,
    required this.controller,
    required this.isDark,
    required this.onInspectToken,
  });

  final ChatTurn turn;
  final AuraController controller;
  final bool isDark;
  final void Function(DecodedToken token) onInspectToken;

  @override
  Widget build(BuildContext context) {
    if (turn.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          constraints: const BoxConstraints(maxWidth: 300),
          decoration: BoxDecoration(
            color: AuraColors.auraTeal.withValues(alpha: isDark ? 0.22 : 0.18),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AuraColors.auraTeal.withValues(alpha: 0.5)),
          ),
          child: Text(
            turn.text,
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
          ),
        ),
      );
    }

    final decoded = turn.decoded;
    final isHighlightingThis = controller.activeTtsMessageId == turn.id;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AuraColors.cardDark : AuraColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AuraColors.borderDark : AuraColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, size: 15, color: AuraColors.auraTeal),
              const SizedBox(width: 6),
              Text(
                'AURA Vlaams',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AuraColors.auraTeal,
                ),
              ),
              const Spacer(),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Speel opnieuw af',
                onPressed: () => controller.speakText(turn.text, messageId: turn.id),
                icon: const Icon(Icons.volume_up_rounded, size: 19),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (decoded != null)
            XraySentenceStrip(
              decoded: decoded,
              highlightStart: isHighlightingThis ? controller.highlightStart : -1,
              highlightEnd: isHighlightingThis ? controller.highlightEnd : -1,
              showXrayBadges: controller.showXrayOverlay,
              onTokenTap: onInspectToken,
            )
          else
            Text(turn.text, style: const TextStyle(fontSize: 15.5)),

          if (controller.showEnglishHints &&
              turn.englishHint != null &&
              turn.englishHint!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              turn.englishHint!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                  ),
            ),
          ],

          if (turn.naturalUpgrade != null && turn.naturalUpgrade!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AuraColors.flandersGold.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AuraColors.flandersGold.withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                turn.naturalUpgrade!,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AuraColors.flandersGold,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],

          if (decoded != null) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    side: BorderSide(
                      color: AuraColors.softCoral.withValues(alpha: 0.55),
                    ),
                  ),
                  onPressed: () => controller.triggerAcousticZoom(
                    decoded,
                    1,
                    messageId: turn.id,
                  ),
                  icon: const Icon(Icons.hearing_disabled_rounded, size: 15),
                  label: const Text('Ik versta het niet (Traag)', style: TextStyle(fontSize: 11.5)),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => controller.triggerAcousticZoom(
                    decoded,
                    2,
                    messageId: turn.id,
                  ),
                  icon: const Icon(Icons.spellcheck_rounded, size: 15),
                  label: const Text('Standaard NL', style: TextStyle(fontSize: 11.5)),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  onPressed: controller.markUnderstoodQuickly,
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 15),
                  label: const Text('Verstaan!', style: TextStyle(fontSize: 11.5)),
                ),
              ],
            ),
            if (controller.showXrayOverlay && decoded.prosodicChunks.length > 1) ...[
              const SizedBox(height: 8),
              ProsodicChunkBar(
                chunks: decoded.prosodicChunks,
                onChunkTap: (chunk) => controller.speakText(
                  chunk,
                  overrideRate: 0.74,
                  messageId: turn.id,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
