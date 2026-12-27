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
    Future.delayed(const Duration(milliseconds: 140), () {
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
        Expanded(
          child: ListView(
            controller: _scrollCtrl,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            children: [
              // Context Pills (compact single row with smooth horizontal scroll)
              if (!keyboardOpen) ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final entry in const [
                        ('vrij', 'Vrij praten'),
                        ('markt', 'De Markt'),
                        ('ziekenhuis', 'Ziekenhuis'),
                        ('apotheek', 'Apotheek'),
                        ('bakker', 'Bakker'),
                        ('werk', 'Gemeente'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              entry.$2,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            selected: c.activeContext == entry.$1,
                            onSelected: (_) => c.setContext(entry.$1),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Siri / Gemini Live Voice Hero Card (compact so prompts & welcome fit above fold)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AuraColors.surfaceDark
                        : AuraColors.surfaceLight,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: (c.isListening || c.isWhisperCapture)
                          ? AuraColors.skyCyan
                          : (c.isSpeaking
                                ? AuraColors.flandersGold
                                : AuraColors.auraTeal.withValues(alpha: 0.45)),
                      width: 1.6,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AuraColors.auraTeal.withValues(
                          alpha: isDark ? 0.12 : 0.08,
                        ),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          AuraAcousticOrb(
                            state: c.orbState,
                            energy: c.micEnergy,
                            onTap: c.onOrbTapped,
                            size: 68,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c.orbCaption,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                if (c.partialTranscript.isNotEmpty)
                                  Text(
                                    '"${c.partialTranscript}"',
                                    style: const TextStyle(
                                      color: AuraColors.skyCyan,
                                      fontStyle: FontStyle.italic,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  )
                                else if (c.voiceErrorBanner.isNotEmpty)
                                  Text(
                                    c.voiceErrorBanner,
                                    style: const TextStyle(
                                      color: AuraColors.flandersGoldDeep,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  )
                                else
                                  Text(
                                    'Spreek Nederlands — AURA antwoordt direct luidop.',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(fontSize: 13, height: 1.25),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 44),
                                backgroundColor:
                                    (c.isListening || c.isWhisperCapture)
                                    ? AuraColors.softCoral
                                    : AuraColors.auraTealDeep,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: c.onOrbTapped,
                              icon: Icon(
                                (c.isListening || c.isWhisperCapture)
                                    ? Icons.stop_rounded
                                    : (c.isSpeaking
                                          ? Icons.hearing_rounded
                                          : Icons.mic_rounded),
                              ),
                              label: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  (c.isListening || c.isWhisperCapture)
                                      ? 'STOP'
                                      : (c.isSpeaking
                                            ? 'ONDERBREEK'
                                            : 'SPREEK NU'),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            selected: c.continuousVoiceMode,
                            onSelected: (_) => c.toggleContinuousVoiceMode(),
                            label: const Text(
                              'Doorlopend',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Easy Starter Prompts (wrapped so all prompts are visible & clickable)
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final q in const [
                      'Wat betekent goesting?',
                      'Hallo AURA, oefen met mij op de markt',
                      'Ik heb buikpijn bij de dokter',
                      'Leg uit: wa doedegij?',
                    ])
                      ActionChip(
                        label: Text(
                          q,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onPressed: () {
                          c.sendUserMessage(q);
                          Future.delayed(const Duration(milliseconds: 140), () {
                            if (_scrollCtrl.hasClients) {
                              _scrollCtrl.animateTo(
                                _scrollCtrl.position.maxScrollExtent,
                                duration: const Duration(milliseconds: 260),
                                curve: Curves.easeOut,
                              );
                            }
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 8),
              ],

              // Large Readable Conversation Bubbles
              for (final msg in c.messages)
                _ChatTurnCard(
                  turn: msg,
                  controller: c,
                  isDark: isDark,
                  onInspectToken: (tok) => _showTokenModal(context, tok),
                ),
            ],
          ),
        ),

        // Big Typing, Quick-Mic & Send Dock (always reachable even scrolled down)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
          child: Row(
            children: [
              IconButton.filledTonal(
                tooltip: 'Spreek rechtstreeks',
                style: IconButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  backgroundColor: (c.isListening || c.isWhisperCapture)
                      ? AuraColors.softCoral
                      : AuraColors.auraTeal.withValues(alpha: 0.18),
                  foregroundColor: (c.isListening || c.isWhisperCapture)
                      ? Colors.white
                      : AuraColors.auraTealDeep,
                ),
                onPressed: c.onOrbTapped,
                icon: Icon(
                  (c.isListening || c.isWhisperCapture)
                      ? Icons.stop_rounded
                      : Icons.mic_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _textCtrl,
                  onSubmitted: (_) => _sendInput(),
                  style: const TextStyle(fontSize: 15.5),
                  decoration: InputDecoration(
                    hintText: 'Typ of stel uw vraag in Nederlands...',
                    filled: true,
                    fillColor: isDark
                        ? AuraColors.cardDark
                        : AuraColors.surfaceLight,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(52, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                onPressed: _sendInput,
                child: const Icon(Icons.send_rounded, size: 22),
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
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tok.surface,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              if (tok.standardEquivalent.isNotEmpty)
                Text(
                  'Duidelijk Nederlands: ${tok.standardEquivalent}',
                  style: const TextStyle(
                    color: AuraColors.auraTealDeep,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              if (tok.englishGloss.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Betekenis: ${tok.englishGloss}',
                  style: const TextStyle(
                    color: AuraColors.flandersGoldDeep,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ],
              if (tok.ruleNote != null && tok.ruleNote!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(tok.ruleNote!, style: const TextStyle(fontSize: 15.5)),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                  onPressed: () {
                    Navigator.pop(ctx);
                    widget.controller.speakText(
                      tok.surface,
                      overrideRate: 0.72,
                    );
                  },
                  icon: const Icon(Icons.volume_up_rounded),
                  label: const Text(
                    'Hoor traag in Vlaams',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        );
      },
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          constraints: const BoxConstraints(maxWidth: 300),
          decoration: BoxDecoration(
            color: AuraColors.auraTeal.withValues(alpha: isDark ? 0.24 : 0.16),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AuraColors.auraTeal.withValues(alpha: 0.55),
            ),
          ),
          child: Text(
            turn.text,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
      );
    }

    final decoded = turn.decoded;
    final isHighlightingThis = controller.activeTtsMessageId == turn.id;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AuraColors.cardDark : AuraColors.surfaceLight,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark ? AuraColors.borderDark : AuraColors.borderLight,
          width: 1.3,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.waves_rounded,
                size: 18,
                color: AuraColors.auraTealDeep,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'AURA Vlaams',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AuraColors.auraTealDeep,
                  ),
                ),
              ),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                ),
                onPressed: () =>
                    controller.speakText(turn.text, messageId: turn.id),
                icon: const Icon(Icons.volume_up_rounded, size: 18),
                label: const Text(
                  'Luister',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (decoded != null)
            XraySentenceStrip(
              decoded: decoded,
              highlightStart: isHighlightingThis
                  ? controller.highlightStart
                  : -1,
              highlightEnd: isHighlightingThis ? controller.highlightEnd : -1,
              showXrayBadges: controller.showXrayOverlay,
              onTokenTap: onInspectToken,
            )
          else
            Text(turn.text, style: const TextStyle(fontSize: 17, height: 1.4)),

          if (controller.showEnglishHints &&
              turn.englishHint != null &&
              turn.englishHint!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              turn.englishHint!,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(fontSize: 14.5, fontStyle: FontStyle.italic),
            ),
          ],

          if (turn.naturalUpgrade != null &&
              turn.naturalUpgrade!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AuraColors.flandersGold.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AuraColors.flandersGold.withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                turn.naturalUpgrade!,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],

          if (decoded != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => controller.triggerAcousticZoom(
                    decoded,
                    1,
                    messageId: turn.id,
                  ),
                  icon: const Icon(Icons.slow_motion_video_rounded, size: 18),
                  label: const Text(
                    'Traag (0.72x)',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => controller.triggerAcousticZoom(
                    decoded,
                    2,
                    messageId: turn.id,
                  ),
                  icon: const Icon(Icons.translate_rounded, size: 18),
                  label: const Text(
                    'Duidelijk NL',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: controller.markUnderstoodQuickly,
                  icon: const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 18,
                  ),
                  label: const Text(
                    'Verstaan!',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (controller.showXrayOverlay &&
                decoded.prosodicChunks.length > 1) ...[
              const SizedBox(height: 10),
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
