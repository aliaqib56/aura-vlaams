import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/aura_theme.dart';

/// Visual acoustic diagram comparing Soft Flemish G (smooth palatal airflow)
/// vs Harsh Northern Dutch G (throat uvular friction) so learners instantly
/// understand the acoustic shift.
class FlemishArticulationDiagram extends StatelessWidget {
  const FlemishArticulationDiagram({super.key, required this.showFlemishMode});

  final bool showFlemishMode;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AuraColors.cardDark : AuraColors.surfaceLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: (showFlemishMode ? AuraColors.auraTeal : AuraColors.softCoral)
              .withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.hearing_rounded,
                size: 18,
                color: showFlemishMode
                    ? AuraColors.auraTeal
                    : AuraColors.softCoral,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  showFlemishMode
                      ? 'Zachte Vlaamse G (Palataal • Zacht & Melodieus)'
                      : 'Harde Hollandse G (Keelklank • Ruw & Snel)',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 92,
            width: double.infinity,
            child: CustomPaint(
              painter: _ArticulationWavePainter(
                isFlemish: showFlemishMode,
                isDark: isDark,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            showFlemishMode
                ? 'In Vlaanderen ontspant de keel: de G klinkt zacht vooraan/midden op het gehemelte ("goeiedag", "goesting", "vertraging").'
                : 'In Nederland schuurt de G achteraan in de keel en ligt het spreektempo gemiddeld ~15% hoger.',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _ArticulationWavePainter extends CustomPainter {
  _ArticulationWavePainter({required this.isFlemish, required this.isDark});

  final bool isFlemish;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final color = isFlemish ? AuraColors.auraTeal : AuraColors.softCoral;
    final bgPaint = Paint()
      ..color = color.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      bgPaint,
    );

    // Draw anatomical vocal-tract resonance zone markers
    final zoneX = isFlemish ? size.width * 0.42 : size.width * 0.22;
    canvas.drawCircle(
      Offset(zoneX, size.height * 0.5),
      22,
      Paint()..color = color.withValues(alpha: 0.22),
    );

    // Draw acoustic airflow curve
    final wave = Path();
    final midY = size.height * 0.52;
    for (int i = 0; i <= 120; i++) {
      final t = i / 120.0;
      final x = 14 + t * (size.width - 28);
      final env = math.sin(t * math.pi);
      final dy = isFlemish
          ? math.sin(t * math.pi * 6) * 16 * env
          : (math.sin(t * math.pi * 24) * 18 + math.cos(t * math.pi * 39) * 8) *
                env;
      if (i == 0) {
        wave.moveTo(x, midY + dy);
      } else {
        wave.lineTo(x, midY + dy);
      }
    }

    canvas.drawPath(
      wave,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    final labelPainter = TextPainter(
      text: TextSpan(
        text: isFlemish ? 'Zacht gehemelte' : 'Achterin keel',
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: isDark ? Colors.white70 : Colors.black87,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    labelPainter.paint(
      canvas,
      Offset((zoneX - labelPainter.width / 2).clamp(8.0, size.width - 90), 8),
    );
  }

  @override
  bool shouldRepaint(covariant _ArticulationWavePainter oldDelegate) {
    return oldDelegate.isFlemish != isFlemish || oldDelegate.isDark != isDark;
  }
}

/// 6-axis Belgian situational comprehension mastery radar chart.
class MasteryRadarChart extends StatelessWidget {
  const MasteryRadarChart({
    super.key,
    required this.values,
    required this.labels,
  });

  final List<double> values; // 0..100 each, length 6
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: 220,
      width: double.infinity,
      child: CustomPaint(
        painter: _MasteryRadarPainter(
          values: values,
          labels: labels,
          isDark: isDark,
        ),
      ),
    );
  }
}

class _MasteryRadarPainter extends CustomPainter {
  _MasteryRadarPainter({
    required this.values,
    required this.labels,
    required this.isDark,
  });

  final List<double> values;
  final List<String> labels;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final n = math.min(values.length, labels.length);
    if (n < 3) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.34;
    final gridPaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withValues(alpha: 0.13)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // 3 concentric hex rings
    for (final scale in [0.33, 0.66, 1.0]) {
      final path = Path();
      for (int i = 0; i < n; i++) {
        final angle = -math.pi / 2 + (2 * math.pi * i / n);
        final pt = Offset(
          center.dx + radius * scale * math.cos(angle),
          center.dy + radius * scale * math.sin(angle),
        );
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    // Spokes + Axis labels
    for (int i = 0; i < n; i++) {
      final angle = -math.pi / 2 + (2 * math.pi * i / n);
      final outer = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      canvas.drawLine(center, outer, gridPaint);

      final labelPt = Offset(
        center.dx + (radius + 24) * math.cos(angle),
        center.dy + (radius + 18) * math.sin(angle),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(labelPt.dx - tp.width / 2, labelPt.dy - tp.height / 2),
      );
    }

    // Data polygon
    final dataPath = Path();
    for (int i = 0; i < n; i++) {
      final angle = -math.pi / 2 + (2 * math.pi * i / n);
      final norm = (values[i].clamp(8.0, 100.0)) / 100.0;
      final pt = Offset(
        center.dx + radius * norm * math.cos(angle),
        center.dy + radius * norm * math.sin(angle),
      );
      if (i == 0) {
        dataPath.moveTo(pt.dx, pt.dy);
      } else {
        dataPath.lineTo(pt.dx, pt.dy);
      }
    }
    dataPath.close();

    canvas.drawPath(
      dataPath,
      Paint()
        ..color = AuraColors.auraTeal.withValues(alpha: 0.28)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      dataPath,
      Paint()
        ..color = AuraColors.auraTeal
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
  }

  @override
  bool shouldRepaint(covariant _MasteryRadarPainter oldDelegate) {
    return true;
  }
}
