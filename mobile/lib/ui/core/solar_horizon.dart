import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/models/astronomy.dart';
import 'theme.dart';

/// Spacious haute-horlogerie Solar Horizon & Moon Phase complication for the app's Hero Dial Card.
/// Shares the exact same Dark Luminous Glass + Fumé tone & manner as the iOS Medium widget,
/// scaled up to showcase the sweeping solar arc, rising/setting sun emblems, and large 30px moon phase.
class SolarHorizonWidget extends StatelessWidget {
  const SolarHorizonWidget({
    super.key,
    required this.astro,
    required this.palette,
    required this.isActive,
  });

  final AstronomyInfo astro;
  final MoserPalette palette;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final accent = palette.accent;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 64,
          width: double.infinity,
          child: CustomPaint(
            painter: _SolarHorizonPainter(
              astro: astro,
              accent: accent,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Left: Sunrise emblem + label + time
            _SolarEndpointColumn(
              isSunrise: true,
              label: 'SUNRISE',
              timeText: astro.sunriseText,
              accent: accent,
              alignment: CrossAxisAlignment.start,
            ),
            const Spacer(),
            // Center: Large sculptural 30px Moon Phase disc + exact lunar age
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 30,
                  height: 30,
                  child: CustomPaint(
                    painter: _MoonPhasePainter(
                      phase: astro.moonPhase,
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
                      'LUNAR',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                        color: MoserPalette.muted.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      astro.moonLabel,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        color: MoserPalette.text,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Spacer(),
            // Right: Sunset emblem + label + time
            _SolarEndpointColumn(
              isSunrise: false,
              label: 'SUNSET',
              timeText: astro.sunsetText,
              accent: accent,
              alignment: CrossAxisAlignment.end,
            ),
          ],
        ),
      ],
    );
  }
}

class _SolarEndpointColumn extends StatelessWidget {
  const _SolarEndpointColumn({
    required this.isSunrise,
    required this.label,
    required this.timeText,
    required this.accent,
    required this.alignment,
  });

  final bool isSunrise;
  final String label;
  final String timeText;
  final Color accent;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final icon = SizedBox(
      width: 18,
      height: 18,
      child: CustomPaint(
        painter: _SunHorizonIconPainter(
          isSunrise: isSunrise,
          accent: accent,
        ),
      ),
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
          children: isSunrise
              ? [icon, const SizedBox(width: 5), labelText]
              : [labelText, const SizedBox(width: 5), icon],
        ),
        const SizedBox(height: 2),
        Text(
          timeText,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
            color: MoserPalette.text,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _SunHorizonIconPainter extends CustomPainter {
  const _SunHorizonIconPainter({
    required this.isSunrise,
    required this.accent,
  });

  final bool isSunrise;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final horizonY = h * 0.72;
    final sunR = w * 0.24;

    // Horizon line
    canvas.drawLine(
      Offset(w * 0.1, horizonY),
      Offset(w * 0.9, horizonY),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );

    // Rising / setting sun dome clipped above horizon
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, w, horizonY));
    final sunCenter = Offset(cx, horizonY + (isSunrise ? 0.5 : 1.5));
    canvas.drawCircle(
      sunCenter,
      sunR,
      Paint()
        ..color = accent
        ..style = PaintingStyle.fill,
    );
    // 5 crisp upper rays
    final rayPaint = Paint()
      ..color = accent.withValues(alpha: 0.9)
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.round;
    for (final deg in const [-155.0, -125.0, -90.0, -55.0, -25.0]) {
      final rad = deg * math.pi / 180.0;
      canvas.drawLine(
        Offset(sunCenter.dx + math.cos(rad) * (sunR + 1.8), sunCenter.dy + math.sin(rad) * (sunR + 1.8)),
        Offset(sunCenter.dx + math.cos(rad) * (sunR + 4.0), sunCenter.dy + math.sin(rad) * (sunR + 4.0)),
        rayPaint,
      );
    }
    canvas.restore();

    // Subtle directional chevron below horizon (up for sunrise, down for sunset)
    final arrowY = horizonY + 3.2;
    final arrowPath = Path();
    if (isSunrise) {
      arrowPath.moveTo(cx - 2.6, arrowY + 1.6);
      arrowPath.lineTo(cx, arrowY - 1.0);
      arrowPath.lineTo(cx + 2.6, arrowY + 1.6);
    } else {
      arrowPath.moveTo(cx - 2.6, arrowY - 1.0);
      arrowPath.lineTo(cx, arrowY + 1.6);
      arrowPath.lineTo(cx + 2.6, arrowY - 1.0);
    }
    canvas.drawPath(
      arrowPath,
      Paint()
        ..color = accent.withValues(alpha: 0.85)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _SunHorizonIconPainter oldDelegate) =>
      oldDelegate.isSunrise != isSunrise || oldDelegate.accent != accent;
}

class _SolarHorizonPainter extends CustomPainter {
  const _SolarHorizonPainter({
    required this.astro,
    required this.accent,
  });

  final AstronomyInfo astro;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const padX = 18.0;
    final horizonY = h - 7.0;
    const peakY = 14.0;
    final spanW = math.max(1.0, w - padX * 2);
    final arcH = math.max(1.0, horizonY - peakY);

    Offset arcPoint(double t) {
      final c = t.clamp(0.0, 1.0);
      return Offset(padX + spanW * c, horizonY - math.sin(c * math.pi) * arcH);
    }

    // Dashed horizon hairline
    final horizonPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..strokeWidth = 0.9
      ..style = PaintingStyle.stroke;
    const dashW = 3.5;
    const dashGap = 3.5;
    double x = 4.0;
    while (x < w - 4.0) {
      canvas.drawLine(
        Offset(x, horizonY),
        Offset(math.min(x + dashW, w - 4.0), horizonY),
        horizonPaint,
      );
      x += dashW + dashGap;
    }

    // Subtle zenith noon tick above peak
    final peakPt = arcPoint(0.5);
    canvas.drawLine(
      Offset(peakPt.dx, peakPt.dy - 6.5),
      Offset(peakPt.dx, peakPt.dy - 3.0),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.25)
        ..strokeWidth = 1.0
        ..strokeCap = StrokeCap.round,
    );

    // Full trajectory track
    const steps = 64;
    final trackPath = Path();
    for (var i = 0; i <= steps; i++) {
      final pt = arcPoint(i / steps);
      if (i == 0) {
        trackPath.moveTo(pt.dx, pt.dy);
      } else {
        trackPath.lineTo(pt.dx, pt.dy);
      }
    }
    canvas.drawPath(
      trackPath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.13)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    // Sunrise & Sunset horizon anchor nodes
    final anchorRing = Paint()
      ..color = accent.withValues(alpha: 0.55)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final anchorFill = Paint()..color = MoserPalette.text.withValues(alpha: 0.85);
    for (final endT in const [0.0, 1.0]) {
      final pt = arcPoint(endT);
      canvas.drawCircle(pt, 3.6, anchorRing);
      canvas.drawCircle(pt, 2.0, anchorFill);
    }

    if (astro.isDaytime) {
      final prog = astro.solarProgress;
      final progSteps = math.max(2, (steps * prog).round());
      final traveledPath = Path();
      final fillPath = Path()..moveTo(arcPoint(0).dx, horizonY);

      for (var i = 0; i <= progSteps; i++) {
        final pt = arcPoint((i / progSteps) * prog);
        if (i == 0) {
          traveledPath.moveTo(pt.dx, pt.dy);
        } else {
          traveledPath.lineTo(pt.dx, pt.dy);
        }
        fillPath.lineTo(pt.dx, pt.dy);
      }
      final sunPt = arcPoint(prog);
      fillPath
        ..lineTo(sunPt.dx, horizonY)
        ..close();

      // Soft luminous Fumé atmosphere fill under traveled solar path
      canvas.drawPath(
        fillPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              accent.withValues(alpha: 0.18),
              accent.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromLTRB(padX, peakY, w - padX, horizonY)),
      );

      canvas.drawPath(
        traveledPath,
        Paint()
          ..color = accent
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );

      // Luminous Sun orb with 12 alternating watchmaker sunburst rays
      const haloR = 19.0;
      canvas.drawCircle(
        sunPt,
        haloR,
        Paint()
          ..shader = RadialGradient(
            colors: [accent.withValues(alpha: 0.52), accent.withValues(alpha: 0.0)],
          ).createShader(Rect.fromCircle(center: sunPt, radius: haloR)),
      );

      for (var ray = 0; ray < 12; ray++) {
        final angle = ray * (math.pi / 6.0);
        final isMajor = ray % 2 == 0;
        final inner = 8.0;
        final outer = isMajor ? 12.2 : 10.4;
        canvas.drawLine(
          Offset(sunPt.dx + math.cos(angle) * inner, sunPt.dy + math.sin(angle) * inner),
          Offset(sunPt.dx + math.cos(angle) * outer, sunPt.dy + math.sin(angle) * outer),
          Paint()
            ..color = accent.withValues(alpha: isMajor ? 0.95 : 0.65)
            ..strokeWidth = isMajor ? 1.4 : 1.0
            ..strokeCap = StrokeCap.round,
        );
      }

      canvas.drawCircle(sunPt, 6.2, Paint()..color = MoserPalette.text);
      canvas.drawCircle(
        sunPt,
        6.2,
        Paint()
          ..color = accent.withValues(alpha: 0.45)
          ..strokeWidth = 1.2
          ..style = PaintingStyle.stroke,
      );
    } else {
      final prog = astro.lunarNightProgress;
      final progSteps = math.max(2, (steps * prog).round());
      final traveledPath = Path();
      for (var i = 0; i <= progSteps; i++) {
        final pt = arcPoint((i / progSteps) * prog);
        if (i == 0) {
          traveledPath.moveTo(pt.dx, pt.dy);
        } else {
          traveledPath.lineTo(pt.dx, pt.dy);
        }
      }
      canvas.drawPath(
        traveledPath,
        Paint()
          ..color = accent.withValues(alpha: 0.55)
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );

      final moonPt = arcPoint(prog);
      const haloR = 15.0;
      canvas.drawCircle(
        moonPt,
        haloR,
        Paint()
          ..shader = RadialGradient(
            colors: [Colors.white.withValues(alpha: 0.34), Colors.transparent],
          ).createShader(Rect.fromCircle(center: moonPt, radius: haloR)),
      );
      canvas.drawCircle(moonPt, 5.2, Paint()..color = MoserPalette.text);
    }
  }

  @override
  bool shouldRepaint(covariant _SolarHorizonPainter oldDelegate) {
    return oldDelegate.astro.currentMinutes != astro.currentMinutes ||
        oldDelegate.astro.sunriseText != astro.sunriseText ||
        oldDelegate.accent != accent;
  }
}

class _MoonPhasePainter extends CustomPainter {
  const _MoonPhasePainter({
    required this.phase,
    required this.accent,
  });

  final double phase;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2 - 1.5;

    // Soft ambient lunar halo
    canvas.drawCircle(
      center,
      r + 3.0,
      Paint()
        ..shader = RadialGradient(
          colors: [accent.withValues(alpha: 0.24), Colors.transparent],
        ).createShader(Rect.fromCircle(center: center, radius: r + 3.0)),
    );

    // Deep obsidian lunar shadow side
    canvas.drawCircle(center, r, Paint()..color = const Color(0xFF0B1120));

    var normalized = phase % 1.0;
    if (normalized < 0) normalized += 1.0;
    final waxing = normalized <= 0.5;
    final k = math.cos(normalized * 2.0 * math.pi);

    const steps = 48;
    final litPath = Path();
    for (var i = 0; i <= steps; i++) {
      final theta = -math.pi / 2.0 + (i / steps) * math.pi;
      final xEdge = waxing ? math.cos(theta) * r : -math.cos(theta) * r;
      final y = math.sin(theta) * r;
      if (i == 0) {
        litPath.moveTo(center.dx + xEdge, center.dy + y);
      } else {
        litPath.lineTo(center.dx + xEdge, center.dy + y);
      }
    }
    for (var i = steps; i >= 0; i--) {
      final theta = -math.pi / 2.0 + (i / steps) * math.pi;
      final termX = (waxing ? k : -k) * math.cos(theta) * r;
      final y = math.sin(theta) * r;
      litPath.lineTo(center.dx + termX, center.dy + y);
    }
    litPath.close();

    // Pearl-silver radial shading on lit hemisphere
    canvas.drawPath(
      litPath,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.25, -0.25),
          radius: 1.05,
          colors: const [Color(0xFFFFFFFF), Color(0xFFDCE6F4)],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );

    // Delicate lunar maria clipped to lit side
    canvas.save();
    canvas.clipPath(litPath);
    final mariaPaint = Paint()..color = const Color(0xFF1E293B).withValues(alpha: 0.20);
    const craters = [
      (-0.24, -0.18, 0.25),
      (0.22, -0.06, 0.20),
      (-0.08, 0.25, 0.17),
      (0.16, 0.28, 0.12),
      (-0.32, 0.12, 0.11),
    ];
    for (final c in craters) {
      canvas.drawCircle(
        Offset(center.dx + r * c.$1, center.dy + r * c.$2),
        r * c.$3,
        mariaPaint,
      );
    }
    canvas.restore();

    // Fine metallic horological bezel
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.34)
        ..strokeWidth = 1.0
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _MoonPhasePainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.accent != accent;
}
