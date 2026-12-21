import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Smooth, audio-reactive multi-ribbon undulating wave visualizer ("うにょうにょ")
/// inspired by modern AI voice assistants and styled for Moser Fumé palettes.
class VoiceWaveVisualizer extends StatefulWidget {
  const VoiceWaveVisualizer({
    super.key,
    required this.level,
    required this.primaryColor,
    required this.secondaryColor,
    this.height = 44,
  });

  /// Normalized microphone input level in [0.0, 1.0].
  final double level;
  final Color primaryColor;
  final Color secondaryColor;
  final double height;

  @override
  State<VoiceWaveVisualizer> createState() => _VoiceWaveVisualizerState();
}

class _VoiceWaveVisualizerState extends State<VoiceWaveVisualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _smoothLevel = 0.18;
  double _phase = 0.0;
  DateTime _lastTick = DateTime.now();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )
      ..addListener(_onTick)
      ..repeat();
  }

  void _onTick() {
    final now = DateTime.now();
    final dt = (now.difference(_lastTick).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastTick = now;
    // Target amplitude: gentle organic breathing when silent, lively swell when speaking
    final target = (0.18 + widget.level.clamp(0.0, 1.0) * 0.82);
    // Fast attack, smooth release
    final lerpFactor = target > _smoothLevel ? 0.28 : 0.12;
    _smoothLevel += (target - _smoothLevel) * lerpFactor;
    _phase += dt * (3.2 + _smoothLevel * 4.0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, _) => CustomPaint(
          painter: _VoiceWavePainter(
            phase: _phase,
            amplitude: _smoothLevel,
            primaryColor: widget.primaryColor,
            secondaryColor: widget.secondaryColor,
          ),
        ),
      ),
    );
  }
}

class _VoiceWavePainter extends CustomPainter {
  const _VoiceWavePainter({
    required this.phase,
    required this.amplitude,
    required this.primaryColor,
    required this.secondaryColor,
  });

  final double phase;
  final double amplitude;
  final Color primaryColor;
  final Color secondaryColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final midY = size.height / 2;
    final maxAmp = size.height * 0.42;

    // 3 layered undulating ribbons with distinct frequencies, phases, and glows
    _drawWave(
      canvas,
      size,
      midY,
      maxAmp * amplitude * 0.72,
      freq: 2.1,
      speed: 0.85,
      phaseOffset: 1.4,
      color: secondaryColor.withValues(alpha: 0.34),
      strokeWidth: 2.6,
      fillAlpha: 0.10,
    );
    _drawWave(
      canvas,
      size,
      midY,
      maxAmp * amplitude * 0.88,
      freq: 2.8,
      speed: -1.15,
      phaseOffset: 2.7,
      color: primaryColor.withValues(alpha: 0.55),
      strokeWidth: 2.2,
      fillAlpha: 0.14,
    );
    _drawWave(
      canvas,
      size,
      midY,
      maxAmp * amplitude,
      freq: 3.4,
      speed: 1.35,
      phaseOffset: 0.0,
      color: primaryColor,
      strokeWidth: 2.6,
      fillAlpha: 0.0,
      glow: true,
    );
  }

  void _drawWave(
    Canvas canvas,
    Size size,
    double midY,
    double amp, {
    required double freq,
    required double speed,
    required double phaseOffset,
    required Color color,
    required double strokeWidth,
    required double fillAlpha,
    bool glow = false,
  }) {
    final path = Path();
    final fillPath = Path();
    const steps = 72;

    for (var i = 0; i <= steps; i++) {
      final t = i / steps; // 0.0 .. 1.0
      final x = t * size.width;
      // Hanning-style envelope so both ends taper smoothly to 0
      final env = math.pow(math.sin(t * math.pi), 1.6).toDouble();
      final y1 = math.sin(t * math.pi * 2 * freq + phase * speed + phaseOffset);
      final y2 = math.sin(t * math.pi * 2 * (freq * 1.65) - phase * (speed * 0.7) + phaseOffset * 0.5) * 0.38;
      final y = midY + (y1 + y2) * 0.74 * amp * env;

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, midY);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    if (fillAlpha > 0) {
      fillPath.lineTo(size.width, midY);
      fillPath.close();
      final fillPaint = Paint()
        ..color = color.withValues(alpha: fillAlpha)
        ..style = PaintingStyle.fill;
      canvas.drawPath(fillPath, fillPaint);
    }

    if (glow) {
      final glowPaint = Paint()
        ..color = color.withValues(alpha: 0.38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 4.5
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      canvas.drawPath(path, glowPaint);
    }

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _VoiceWavePainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.amplitude != amplitude ||
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.secondaryColor != secondaryColor;
}
