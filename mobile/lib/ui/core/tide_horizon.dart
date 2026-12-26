import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/models/astronomy.dart';
import 'solar_horizon.dart';
import 'theme.dart';

/// Haute-horlogerie Maréographe (Lunar Tide) complication matching SolarHorizonWidget
/// in exact height and 3-column symmetry for a zero-jank 3D flip on the Hero Dial Card.
class TideHorizonWidget extends StatelessWidget {
  const TideHorizonWidget({
    super.key,
    required this.tide,
    required this.palette,
    required this.highLabel,
    required this.lowLabel,
    required this.cycleLabel,
  });

  final TideInfo tide;
  final MoserPalette palette;
  final String highLabel;
  final String lowLabel;
  final String cycleLabel;

  @override
  Widget build(BuildContext context) {
    final accent = palette.accent;
    final marineAccent = Color.lerp(const Color(0xFF38BDF8), accent, 0.55)!;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 64,
          width: double.infinity,
          child: CustomPaint(
            painter: _TideHorizonPainter(
              tide: tide,
              accent: marineAccent,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Left: Next High Tide (or Tidal Force for inland cities)
            _TideEndpointColumn(
              isHigh: true,
              label: highLabel,
              valueText: tide.isCoastal ? tide.nextHighText : '${tide.tidalForcePercent}%',
              accent: marineAccent,
              alignment: CrossAxisAlignment.start,
            ),
            const Spacer(),
            // Center: Identical 34px Antique Moon Face linking lunar phase to tidal pull
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 34,
                  height: 34,
                  child: CustomPaint(
                    painter: AntiqueMoonFacePainter(
                      phase: tide.moonPhase,
                      accent: accent,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'TIDE',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                        color: MoserPalette.muted.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      cycleLabel,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        color: MoserPalette.text,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Spacer(),
            // Right: Next Low Tide (or Tidal Trend for inland)
            _TideEndpointColumn(
              isHigh: false,
              label: lowLabel,
              valueText: tide.isCoastal ? tide.nextLowText : (tide.isRising ? '↗' : '↘'),
              accent: marineAccent,
              alignment: CrossAxisAlignment.end,
            ),
          ],
        ),
      ],
    );
  }
}

class _TideEndpointColumn extends StatelessWidget {
  const _TideEndpointColumn({
    required this.isHigh,
    required this.label,
    required this.valueText,
    required this.accent,
    required this.alignment,
  });

  final bool isHigh;
  final String label;
  final String valueText;
  final Color accent;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      isHigh ? Icons.waves_rounded : Icons.water_rounded,
      size: 15,
      color: isHigh ? accent : MoserPalette.muted.withValues(alpha: 0.85),
    );
    final labelText = Text(
      label,
      style: TextStyle(
        fontSize: 8.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.8,
        color: MoserPalette.muted.withValues(alpha: 0.85),
      ),
    );
    return Column(
      crossAxisAlignment: alignment,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: isHigh
              ? [icon, const SizedBox(width: 5), labelText]
              : [labelText, const SizedBox(width: 5), icon],
        ),
        const SizedBox(height: 2),
        Text(
          valueText,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
            color: MoserPalette.text,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 14), // Matches optional golden-hour line height on Solar side
      ],
    );
  }
}

class _TideHorizonPainter extends CustomPainter {
  const _TideHorizonPainter({
    required this.tide,
    required this.accent,
  });

  final TideInfo tide;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const padX = 14.0;
    const topY = 10.0;
    final botY = h - 10.0;
    final midY = (topY + botY) * 0.5;
    final spanX = math.max(1.0, w - padX * 2);
    final ampY = (botY - topY) * 0.5;

    // Mean sea-level dashed hairline (aligns visually with Solar horizon line)
    final dashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;
    var dx = 0.0;
    while (dx < w) {
      canvas.drawLine(
        Offset(dx, midY),
        Offset(math.min(w, dx + 3.0), midY),
        dashPaint,
      );
      dx += 7.0;
    }

    final samples = tide.curve24h;
    if (samples.length < 2) return;

    Offset samplePt(int i) {
      final frac = i / (samples.length - 1);
      final x = padX + spanX * frac;
      final y = botY - samples[i] * (ampY * 2.0);
      return Offset(x, y);
    }

    // Build smooth cubic path across 24h tide curve
    final wavePath = Path();
    final fillPath = Path();
    final p0 = samplePt(0);
    wavePath.moveTo(p0.dx, p0.dy);
    fillPath.moveTo(p0.dx, h);
    fillPath.lineTo(p0.dx, p0.dy);

    for (var i = 0; i < samples.length - 1; i++) {
      final a = samplePt(i);
      final b = samplePt(i + 1);
      final cx = (a.dx + b.dx) * 0.5;
      wavePath.cubicTo(cx, a.dy, cx, b.dy, b.dx, b.dy);
      fillPath.cubicTo(cx, a.dy, cx, b.dy, b.dx, b.dy);
    }
    fillPath
      ..lineTo(samplePt(samples.length - 1).dx, h)
      ..close();

    // Deep marine Fumé gradient under wave
    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(alpha: tide.isCoastal ? 0.24 : 0.12),
            accent.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTRB(padX, topY, w - padX, h)),
    );

    // Subtle ambient glow + crisp wave stroke
    canvas.drawPath(
      wavePath,
      Paint()
        ..color = accent.withValues(alpha: 0.24)
        ..strokeWidth = 6.0
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
    canvas.drawPath(
      wavePath,
      Paint()
        ..color = accent.withValues(alpha: tide.isCoastal ? 0.92 : 0.55)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    // Mark local peaks & troughs with subtle watchmaker dots
    for (var i = 1; i < samples.length - 1; i++) {
      final isPeak = samples[i] > samples[i - 1] && samples[i] >= samples[i + 1];
      final isTrough = samples[i] < samples[i - 1] && samples[i] <= samples[i + 1];
      if (isPeak || isTrough) {
        final pt = samplePt(i);
        canvas.drawCircle(
          pt,
          2.6,
          Paint()..color = isPeak ? MoserPalette.text.withValues(alpha: 0.85) : accent.withValues(alpha: 0.65),
        );
      }
    }

    // Current-time luminous marine pearl on the wave
    final curX = padX + spanX * tide.currentDayProgress;
    final curY = botY - tide.normalizedLevel * (ampY * 2.0);
    final curPt = Offset(curX, curY);

    canvas.drawCircle(
      curPt,
      16.0,
      Paint()
        ..shader = RadialGradient(
          colors: [accent.withValues(alpha: 0.54), accent.withValues(alpha: 0.0)],
        ).createShader(Rect.fromCircle(center: curPt, radius: 16.0)),
    );
    canvas.drawCircle(curPt, 5.5, Paint()..color = MoserPalette.text);
    canvas.drawCircle(
      curPt,
      5.5,
      Paint()
        ..color = accent
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _TideHorizonPainter oldDelegate) =>
      oldDelegate.tide.currentDayProgress != tide.currentDayProgress ||
      oldDelegate.tide.normalizedLevel != tide.normalizedLevel ||
      oldDelegate.accent != accent;
}
