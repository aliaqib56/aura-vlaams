import 'package:flutter/material.dart';

import '../../core/models/vlaams_models.dart';
import '../theme/aura_theme.dart';

/// Visual X-Ray sentence strip:
/// - Highlights the exact word range currently spoken by Android nl-BE TTS
/// - Shows glowing Morph Bridges above Tussentaal reductions & Belgicisms
/// - Tapping any token opens an inline breakdown pill or callback.
class XraySentenceStrip extends StatelessWidget {
  const XraySentenceStrip({
    super.key,
    required this.decoded,
    this.highlightStart = -1,
    this.highlightEnd = -1,
    this.showXrayBadges = true,
    this.onTokenTap,
  });

  final DecodedSentence decoded;
  final int highlightStart;
  final int highlightEnd;
  final bool showXrayBadges;
  final void Function(DecodedToken token)? onTokenTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tokens = decoded.tokens;

    // Compute approximate character offsets for each token so Android TTS
    // UtteranceProgressListener.onRangeStart highlights the live spoken word.
    int cursor = 0;
    final tokenWidgets = <Widget>[];

    for (final tok in tokens) {
      final idx = decoded.rawText.indexOf(tok.surface, cursor);
      final start = idx >= 0 ? idx : cursor;
      final end = start + tok.surface.length;
      cursor = end;

      final isCurrentlySpoken =
          highlightStart >= 0 &&
          highlightEnd > highlightStart &&
          highlightStart < end &&
          highlightEnd > start;

      final isAnnotated = tok.isReduction || tok.isBelgicism;
      final accent = tok.isReduction
          ? AuraColors.flandersGold
          : (tok.isBelgicism ? AuraColors.auraTeal : AuraColors.skyCyan);

      tokenWidgets.add(
        GestureDetector(
          onTap: onTokenTap != null ? () => onTokenTap!(tok) : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
            decoration: BoxDecoration(
              color: isCurrentlySpoken
                  ? AuraColors.auraTeal.withValues(alpha: 0.30)
                  : (showXrayBadges && isAnnotated
                        ? accent.withValues(alpha: isDark ? 0.14 : 0.12)
                        : Colors.transparent),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isCurrentlySpoken
                    ? AuraColors.auraTeal
                    : (showXrayBadges && isAnnotated
                          ? accent.withValues(alpha: 0.55)
                          : Colors.transparent),
                width: isCurrentlySpoken ? 1.5 : 1.0,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showXrayBadges && isAnnotated)
                  Text(
                    tok.standardEquivalent,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: accent,
                      height: 1.1,
                    ),
                  ),
                Text(
                  tok.surface,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: isCurrentlySpoken || isAnnotated
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: isCurrentlySpoken
                        ? (isDark ? Colors.white : AuraColors.auraTealDeep)
                        : Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Wrap(spacing: 4, runSpacing: 6, children: tokenWidgets);
  }
}

/// Prosodic rhythm chunk visualizer showing breath pauses for easier listening.
class ProsodicChunkBar extends StatelessWidget {
  const ProsodicChunkBar({
    super.key,
    required this.chunks,
    required this.onChunkTap,
  });

  final List<String> chunks;
  final void Function(String chunk) onChunkTap;

  @override
  Widget build(BuildContext context) {
    if (chunks.isEmpty) return const SizedBox.shrink();
    final palette = [
      AuraColors.auraTeal,
      AuraColors.skyCyan,
      AuraColors.flandersGold,
      AuraColors.auraViolet,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ademgroepen (tik om traag te horen)',
          style: Theme.of(context).textTheme.labelMedium,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (int i = 0; i < chunks.length; i++)
              InkWell(
                onTap: () => onChunkTap(chunks[i]),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: palette[i % palette.length].withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: palette[i % palette.length].withValues(
                        alpha: 0.45,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.play_arrow_rounded,
                        size: 15,
                        color: palette[i % palette.length],
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          chunks[i],
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
