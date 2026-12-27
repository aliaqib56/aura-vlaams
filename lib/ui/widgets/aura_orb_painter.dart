import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/aura_theme.dart';

enum OrbVisualState { idle, listening, speaking, liveFullDuplex, thinking }

class AuraAcousticOrb extends StatefulWidget {
  const AuraAcousticOrb({
    super.key,
    required this.state,
    required this.energy,
    required this.onTap,
    this.size = 164,
    this.caption = '',
  });

  final OrbVisualState state;
  final double energy; // 0.0 .. 1.0
  final VoidCallback onTap;
  final double size;
  final String caption;

  @override
  State<AuraAcousticOrb> createState() => _AuraAcousticOrbState();
}

class _AuraAcousticOrbState extends State<AuraAcousticOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: widget.onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: widget.size,
            height: widget.size,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: _AuraOrbPainter(
                    phase: _controller.value * math.pi * 2,
                    state: widget.state,
                    energy: widget.energy.clamp(0.0, 1.0),
                    isDark: isDark,
                  ),
                  child: Center(
                    child: Icon(
                      _iconForState(widget.state),
                      size: widget.size * 0.24,
                      color: Colors.white,
                    ),
                  ),
                );
              },
            ),
          ),
          if (widget.caption.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              widget.caption,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: _primaryColor(widget.state),
              ),
            ),
          ],
        ],
      ),
    );
  }

  static IconData _iconForState(OrbVisualState s) {
    switch (s) {
      case OrbVisualState.idle:
        return Icons.mic_none_rounded;
      case OrbVisualState.listening:
        return Icons.graphic_eq_rounded;
      case OrbVisualState.speaking:
        return Icons.volume_up_rounded;
      case OrbVisualState.liveFullDuplex:
        return Icons.auto_awesome_rounded;
      case OrbVisualState.thinking:
        return Icons.hourglass_top_rounded;
    }
  }

  static Color _primaryColor(OrbVisualState s) {
    switch (s) {
      case OrbVisualState.idle:
        return AuraColors.auraTeal;
      case OrbVisualState.listening:
        return AuraColors.skyCyan;
      case OrbVisualState.speaking:
        return AuraColors.flandersGold;
      case OrbVisualState.liveFullDuplex:
        return AuraColors.auraViolet;
      case OrbVisualState.thinking:
        return AuraColors.auraTeal;
    }
  }
}

class _AuraOrbPainter extends CustomPainter {
  _AuraOrbPainter({
    required this.phase,
    required this.state,
    required this.energy,
    required this.isDark,
  });

  final double phase;
  final OrbVisualState state;
  final double energy;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseR = size.width * 0.31;

    final Color primary;
    final Color secondary;
    switch (state) {
      case OrbVisualState.idle:
        primary = AuraColors.auraTeal;
        secondary = AuraColors.skyCyan;
      case OrbVisualState.listening:
        primary = AuraColors.skyCyan;
        secondary = AuraColors.auraTeal;
      case OrbVisualState.speaking:
        primary = AuraColors.flandersGold;
        secondary = AuraColors.auraTeal;
      case OrbVisualState.liveFullDuplex:
        primary = AuraColors.auraViolet;
        secondary = AuraColors.auraTeal;
      case OrbVisualState.thinking:
        primary = AuraColors.auraTeal;
        secondary = AuraColors.flandersGold;
    }

    final pulseBoost = switch (state) {
      OrbVisualState.idle => 0.04 * math.sin(phase * 2),
      OrbVisualState.listening => 0.12 * energy + 0.04 * math.sin(phase * 4),
      OrbVisualState.speaking => 0.09 + 0.06 * math.sin(phase * 5),
      OrbVisualState.liveFullDuplex =>
        0.10 * math.max(energy, 0.4) + 0.05 * math.sin(phase * 4),
      OrbVisualState.thinking => 0.06 * math.sin(phase * 6),
    };

    // Outer ambient halo
    final haloPaint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              primary.withValues(alpha: isDark ? 0.34 : 0.24),
              secondary.withValues(alpha: 0.09),
              Colors.transparent,
            ],
            stops: const [0.25, 0.68, 1.0],
          ).createShader(
            Rect.fromCircle(center: center, radius: size.width * 0.52),
          );
    canvas.drawCircle(center, size.width * 0.52, haloPaint);

    // Three harmonic wave rings around the core
    for (int ring = 0; ring < 3; ring++) {
      final path = Path();
      final ringRadius = baseR * (1.16 + ring * 0.13 + pulseBoost);
      final freq = 5 + ring * 2;
      final amp =
          (state == OrbVisualState.idle ? 2.2 : 5.5 + energy * 8.0) /
          (ring + 1);
      final direction = ring.isEven ? 1.0 : -1.0;

      const steps = 96;
      for (int i = 0; i <= steps; i++) {
        final theta = (i / steps) * math.pi * 2;
        final wave =
            math.sin(theta * freq + phase * direction * (ring + 1)) * amp +
            math.cos(theta * (freq - 2) - phase * 2) * (amp * 0.4);
        final r = ringRadius + wave;
        final pt = Offset(
          center.dx + r * math.cos(theta),
          center.dy + r * math.sin(theta),
        );
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();

      final ringColor = ring == 1 ? secondary : primary;
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = ring == 0 ? 2.2 : 1.4
          ..color = ringColor.withValues(alpha: 0.58 - ring * 0.15),
      );
    }

    // Core biomorphic sphere
    final coreR = baseR * (0.96 + pulseBoost * 0.45);
    final corePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.32, -0.35),
        radius: 1.05,
        colors: [
          Color.lerp(primary, Colors.white, 0.25)!,
          primary,
          secondary.withValues(alpha: 0.90),
          const Color(0xFF0A1726),
        ],
        stops: const [0.0, 0.42, 0.78, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: coreR));
    canvas.drawCircle(center, coreR, corePaint);

    // Subtle specular highlight rim
    canvas.drawCircle(
      center,
      coreR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withValues(alpha: 0.26),
    );
  }

  @override
  bool shouldRepaint(covariant _AuraOrbPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.state != state ||
        oldDelegate.energy != energy ||
        oldDelegate.isDark != isDark;
  }
}
