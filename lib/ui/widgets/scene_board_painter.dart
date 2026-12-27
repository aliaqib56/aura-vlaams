import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/models/vlaams_models.dart';
import '../theme/aura_theme.dart';

/// Interactive visual scene board for real-life Belgian situations:
/// renders custom vector scenery (market awning & crates, hospital anatomical
/// triage figure, pharmacy counter, bakery shelves, municipality desk, NMBS platform)
/// plus clickable bilingual hotspots so learners understand visually & fast.
class InteractiveSceneBoard extends StatelessWidget {
  const InteractiveSceneBoard({
    super.key,
    required this.scenario,
    required this.selectedHotspotId,
    required this.onHotspotTap,
  });

  final ScenarioDefinition scenario;
  final String? selectedHotspotId;
  final void Function(VisualHotspot hotspot) onHotspotTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = Color(scenario.accentHex);

    return Container(
      height: 230,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: accent.withValues(alpha: 0.38), width: 1.2),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF101A2E), const Color(0xFF0A111F)]
              : [const Color(0xFFEFF6FF), const Color(0xFFE2ECF8)],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(21),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _SceneBackdropPainter(
                      domain: scenario.domain,
                      accent: accent,
                      isDark: isDark,
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  top: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: (isDark ? Colors.black : Colors.white).withValues(
                        alpha: 0.55,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: accent.withValues(alpha: 0.45)),
                    ),
                    child: Text(
                      'Tik op een beeld voor Vlaams geluid',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ),
                ),
                for (final hs in scenario.hotspots)
                  Positioned(
                    left: (constraints.maxWidth * hs.normX - 54).clamp(
                      8.0,
                      math.max(8.0, constraints.maxWidth - 116),
                    ),
                    top: (constraints.maxHeight * hs.normY - 22).clamp(
                      34.0,
                      math.max(34.0, constraints.maxHeight - 52),
                    ),
                    child: _HotspotChip(
                      hotspot: hs,
                      accent: accent,
                      selected: hs.id == selectedHotspotId,
                      isDark: isDark,
                      onTap: () => onHotspotTap(hs),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HotspotChip extends StatelessWidget {
  const _HotspotChip({
    required this.hotspot,
    required this.accent,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  final VisualHotspot hotspot;
  final Color accent;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: selected
                ? accent
                : (isDark
                      ? const Color(0xFF172236).withValues(alpha: 0.92)
                      : Colors.white.withValues(alpha: 0.94)),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? Colors.white : accent.withValues(alpha: 0.65),
              width: selected ? 1.8 : 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: selected ? 0.35 : 0.12),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _iconForHotspot(hotspot.iconCode),
                size: 16,
                color: selected ? const Color(0xFF061312) : accent,
              ),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    hotspot.labelVlaams,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: selected
                          ? const Color(0xFF061312)
                          : (isDark ? Colors.white : const Color(0xFF0F172A)),
                    ),
                  ),
                  Text(
                    hotspot.english,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? const Color(0xFF0B2220)
                          : (isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static IconData _iconForHotspot(String code) {
    switch (code) {
      case 'potato':
      case 'onion':
      case 'chicory':
      case 'berry':
        return Icons.eco_rounded;
      case 'scale':
        return Icons.scale_rounded;
      case 'card':
        return Icons.credit_card_rounded;
      case 'desk':
        return Icons.local_hospital_rounded;
      case 'head':
        return Icons.thermostat_rounded;
      case 'chest':
        return Icons.air_rounded;
      case 'stomach':
        return Icons.medical_information_rounded;
      case 'doc':
        return Icons.description_rounded;
      case 'pill':
        return Icons.medication_rounded;
      case 'fridge':
        return Icons.kitchen_rounded;
      case 'clock':
        return Icons.schedule_rounded;
      case 'bread':
      case 'slice':
        return Icons.bakery_dining_rounded;
      case 'ticket':
        return Icons.receipt_long_rounded;
      case 'train':
        return Icons.train_rounded;
      case 'bus':
        return Icons.directions_bus_rounded;
      default:
        return Icons.record_voice_over_rounded;
    }
  }
}

class _SceneBackdropPainter extends CustomPainter {
  _SceneBackdropPainter({
    required this.domain,
    required this.accent,
    required this.isDark,
  });

  final ScenarioDomain domain;
  final Color accent;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final subtle = Paint()
      ..color = accent.withValues(alpha: isDark ? 0.14 : 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final fillSoft = Paint()
      ..color = accent.withValues(alpha: isDark ? 0.08 : 0.10)
      ..style = PaintingStyle.fill;

    switch (domain) {
      case ScenarioDomain.market:
        // Market stall striped awning along top + crates grid
        for (int i = 0; i < 8; i++) {
          final x = i * (size.width / 8);
          canvas.drawRect(
            Rect.fromLTWH(x, 0, size.width / 8, 28),
            Paint()
              ..color = (i.isEven ? accent : AuraColors.flandersGold)
                  .withValues(alpha: 0.16),
          );
        }
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              18,
              size.height * 0.24,
              size.width - 36,
              size.height * 0.64,
            ),
            const Radius.circular(14),
          ),
          fillSoft,
        );
        canvas.drawLine(
          Offset(18, size.height * 0.56),
          Offset(size.width - 18, size.height * 0.56),
          subtle,
        );
      case ScenarioDomain.hospital:
        // Clinical anatomical silhouette in center + triage cross
        final cx = size.width * 0.50;
        // Head
        canvas.drawCircle(Offset(cx, size.height * 0.36), 20, fillSoft);
        canvas.drawCircle(Offset(cx, size.height * 0.36), 20, subtle);
        // Torso
        final torso = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, size.height * 0.66),
            width: 64,
            height: 78,
          ),
          const Radius.circular(22),
        );
        canvas.drawRRect(torso, fillSoft);
        canvas.drawRRect(torso, subtle);
        // Cross watermark left
        canvas.drawRect(Rect.fromLTWH(24, 52, 8, 24), fillSoft);
        canvas.drawRect(Rect.fromLTWH(16, 60, 24, 8), fillSoft);
      case ScenarioDomain.pharmacy:
        // Medicine shelf horizontal lines + green cross motif
        for (int r = 1; r <= 3; r++) {
          final y = size.height * (0.22 * r + 0.15);
          canvas.drawLine(Offset(20, y), Offset(size.width - 20, y), subtle);
        }
        canvas.drawCircle(Offset(size.width * 0.88, 36), 16, fillSoft);
      case ScenarioDomain.bakery:
        // Bakery display rack arcs
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(size.width * 0.5, size.height * 0.95),
            width: size.width * 0.9,
            height: size.height * 1.1,
          ),
          3.14,
          3.14,
          false,
          subtle,
        );
      case ScenarioDomain.municipality:
        // Civic pillar columns
        for (final x in [0.16, 0.38, 0.62, 0.84]) {
          canvas.drawRect(
            Rect.fromLTWH(size.width * x - 8, 42, 16, size.height - 56),
            fillSoft,
          );
        }
      case ScenarioDomain.transit:
      case ScenarioDomain.daily:
        // Parallel railway track lines & platform sweep
        canvas.drawLine(
          Offset(16, size.height * 0.68),
          Offset(size.width - 16, size.height * 0.68),
          subtle,
        );
        canvas.drawLine(
          Offset(16, size.height * 0.78),
          Offset(size.width - 16, size.height * 0.78),
          subtle,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _SceneBackdropPainter oldDelegate) {
    return oldDelegate.domain != domain || oldDelegate.isDark != isDark;
  }
}
