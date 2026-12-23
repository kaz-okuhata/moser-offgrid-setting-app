import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Pure acoustic ripple & fine RMS halo visualizer for live voice input.
/// No center icon or heavy orb — only delicate concentric soundwave ripples,
/// high-sensitivity RMS-reactive harmonic rings, and a fine horological scale.
class VoiceWaveVisualizer extends StatefulWidget {
  const VoiceWaveVisualizer({
    super.key,
    required this.level,
    required this.primaryColor,
    required this.secondaryColor,
    this.height = 92,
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
  double _smoothLevel = 0.04;
  double _fastLevel = 0.04;
  double _ripplePhase = 0.0;
  double _harmonicPhase = 0.0;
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

  /// High-sensitivity perceptual curve: keeps quiet room calm near 0,
  /// while boosting normal conversational speech strongly toward 0.7..1.0.
  double _boostVoiceLevel(double raw) {
    final clamped = raw.clamp(0.0, 1.0);
    final gated = ((clamped - 0.07) / 0.52).clamp(0.0, 1.0);
    return math.pow(gated, 0.72).toDouble();
  }

  void _onTick() {
    final now = DateTime.now();
    final dt = (now.difference(_lastTick).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastTick = now;
    final target = _boostVoiceLevel(widget.level);

    // Smooth envelope for expanding ripples (snappy rise, graceful decay)
    final slowLerp = target > _smoothLevel ? 0.42 : 0.14;
    _smoothLevel += (target - _smoothLevel) * slowLerp;

    // Ultra-snappy envelope for instantaneous RMS harmonic halo peaks
    final fastLerp = target > _fastLevel ? 0.72 : 0.24;
    _fastLevel += (target - _fastLevel) * fastLerp;

    // Calm slow pulse when silent; energetic acoustic propagation when speaking
    _ripplePhase = (_ripplePhase + dt * (0.36 + _smoothLevel * 1.15)) % 1.0;
    _harmonicPhase += dt * (3.6 + _fastLevel * 10.5);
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
          painter: _AcousticRipplePainter(
            ripplePhase: _ripplePhase,
            harmonicPhase: _harmonicPhase,
            smoothLevel: _smoothLevel,
            fastLevel: _fastLevel,
            primaryColor: widget.primaryColor,
            secondaryColor: widget.secondaryColor,
          ),
        ),
      ),
    );
  }
}

class _AcousticRipplePainter extends CustomPainter {
  const _AcousticRipplePainter({
    required this.ripplePhase,
    required this.harmonicPhase,
    required this.smoothLevel,
    required this.fastLevel,
    required this.primaryColor,
    required this.secondaryColor,
  });

  final double ripplePhase;
  final double harmonicPhase;
  final double smoothLevel;
  final double fastLevel;
  final Color primaryColor;
  final Color secondaryColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final maxBound = math.min(size.width, size.height) * 0.48;

    // 1. Dynamic Fumé atmospheric glow (calm when quiet, luminous bloom on speech)
    final glowR = maxBound * (0.48 + fastLevel * 0.56);
    canvas.drawCircle(
      center,
      glowR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            primaryColor.withValues(alpha: 0.12 + fastLevel * 0.42),
            secondaryColor.withValues(alpha: 0.04 + smoothLevel * 0.18),
            Colors.transparent,
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: glowR)),
    );

    // 2. Ultra-fine 24-tick horological acoustic reference ring (brightens on voice peaks)
    final tickInner = maxBound * 0.89;
    final tickOuter = maxBound * 0.98;
    for (var i = 0; i < 24; i++) {
      final angle = i * (math.pi / 12.0);
      final isMajor = i % 6 == 0;
      final isMid = i % 2 == 0;
      final r0 = isMajor ? tickInner - 2.2 : (isMid ? tickInner - 0.6 : tickInner + 0.6);
      canvas.drawLine(
        Offset(center.dx + math.cos(angle) * r0, center.dy + math.sin(angle) * r0),
        Offset(center.dx + math.cos(angle) * tickOuter, center.dy + math.sin(angle) * tickOuter),
        Paint()
          ..color = Color.lerp(Colors.white, primaryColor, fastLevel * 0.65)!.withValues(
            alpha: (isMajor ? 0.15 : 0.06) + fastLevel * (isMajor ? 0.45 : 0.22),
          )
          ..strokeWidth = isMajor ? (1.0 + fastLevel * 0.4) : 0.65
          ..strokeCap = StrokeCap.round,
      );
    }

    // 3. Five fine staggered concentric acoustic ripple rings with wide dynamic expansion
    const ringCount = 5;
    final startR = 3.0;
    final maxRippleR = maxBound * (0.50 + smoothLevel * 0.50);
    for (var i = 0; i < ringCount; i++) {
      final t = (ripplePhase + i / ringCount) % 1.0;
      final eased = 1.0 - math.pow(1.0 - t, 2.0).toDouble();
      final r = startR + (maxRippleR - startR) * eased;
      final fade = math.pow(1.0 - t, 1.45).toDouble();
      final alpha = (fade * (0.20 + smoothLevel * 0.78)).clamp(0.0, 0.98);
      final ringColor = i.isEven ? primaryColor : secondaryColor;

      if (alpha > 0.12) {
        canvas.drawCircle(
          center,
          r,
          Paint()
            ..color = ringColor.withValues(alpha: alpha * (0.26 + fastLevel * 0.26))
            ..strokeWidth = (2.2 + fastLevel * 1.4 - t * 1.3).clamp(0.8, 3.6)
            ..style = PaintingStyle.stroke
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0),
        );
      }

      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = ringColor.withValues(alpha: alpha)
          ..strokeWidth = (1.35 + fastLevel * 0.85 - t * 0.95).clamp(0.55, 2.2)
          ..style = PaintingStyle.stroke,
      );
    }

    // 4. Primary instantaneous RMS harmonic halo (dramatic organic soundwave vibration)
    _drawHarmonicHalo(
      canvas,
      center,
      baseR: maxBound * (0.21 + fastLevel * 0.50),
      wobbleAmp: 0.35 + fastLevel * 9.2,
      lobes: 5,
      phase: harmonicPhase,
      color: primaryColor.withValues(alpha: 0.34 + fastLevel * 0.64),
      strokeWidth: 1.15 + fastLevel * 1.15,
      glow: true,
    );

    // 5. Secondary counter-rotating harmonic halo for rich acoustic shimmer
    _drawHarmonicHalo(
      canvas,
      center,
      baseR: maxBound * (0.34 + smoothLevel * 0.44),
      wobbleAmp: 0.25 + fastLevel * 6.8,
      lobes: 7,
      phase: -harmonicPhase * 0.82 + 1.1,
      color: secondaryColor.withValues(alpha: 0.18 + fastLevel * 0.56),
      strokeWidth: 0.85 + fastLevel * 0.75,
      glow: fastLevel > 0.25,
    );

    // 6. Delicate pinpoint acoustic focal dot (pulses sharply on voice peaks)
    final dotR = 1.8 + fastLevel * 3.0;
    canvas.drawCircle(
      center,
      dotR + 3.0 + fastLevel * 5.0,
      Paint()
        ..color = primaryColor.withValues(alpha: 0.20 + fastLevel * 0.52)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0),
    );
    canvas.drawCircle(
      center,
      dotR,
      Paint()..color = Colors.white.withValues(alpha: 0.72 + fastLevel * 0.28),
    );
  }

  void _drawHarmonicHalo(
    Canvas canvas,
    Offset center, {
    required double baseR,
    required double wobbleAmp,
    required int lobes,
    required double phase,
    required Color color,
    required double strokeWidth,
    required bool glow,
  }) {
    const segments = 96;
    final path = Path();
    for (var i = 0; i <= segments; i++) {
      final theta = (i / segments) * 2.0 * math.pi;
      final mod = math.sin(theta * lobes + phase) * 0.60 +
          math.cos(theta * (lobes + 2) - phase * 1.4) * 0.40;
      final r = (baseR + mod * wobbleAmp).clamp(3.0, double.infinity);
      final x = center.dx + math.cos(theta) * r;
      final y = center.dy + math.sin(theta) * r;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();

    if (glow) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: color.a * 0.44)
          ..strokeWidth = strokeWidth + 2.6
          ..style = PaintingStyle.stroke
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _AcousticRipplePainter oldDelegate) =>
      oldDelegate.ripplePhase != ripplePhase ||
      oldDelegate.harmonicPhase != harmonicPhase ||
      oldDelegate.smoothLevel != smoothLevel ||
      oldDelegate.fastLevel != fastLevel ||
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.secondaryColor != secondaryColor;
}
