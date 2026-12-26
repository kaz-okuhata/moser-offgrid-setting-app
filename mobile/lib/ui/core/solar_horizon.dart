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
    this.showGoldenHour = false,
  });

  final AstronomyInfo astro;
  final MoserPalette palette;
  final bool isActive;
  final bool showGoldenHour;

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
              showGoldenHour: showGoldenHour,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Left: Sunrise emblem + label + time (+ optional morning golden hour)
            _SolarEndpointColumn(
              isSunrise: true,
              label: 'SUNRISE',
              timeText: astro.sunriseText,
              goldenRangeText: showGoldenHour ? astro.goldenMorningRangeText : null,
              accent: accent,
              alignment: CrossAxisAlignment.start,
            ),
            const Spacer(),
            // Center: Large sculptural 30px Moon Phase disc + exact lunar age
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 34,
                  height: 34,
                  child: CustomPaint(
                    painter: AntiqueMoonFacePainter(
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
            // Right: Sunset emblem + label + time (+ optional evening golden hour)
            _SolarEndpointColumn(
              isSunrise: false,
              label: 'SUNSET',
              timeText: astro.sunsetText,
              goldenRangeText: showGoldenHour ? astro.goldenEveningRangeText : null,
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
    this.goldenRangeText,
    required this.accent,
    required this.alignment,
  });

  final bool isSunrise;
  final String label;
  final String timeText;
  final String? goldenRangeText;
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
        if (goldenRangeText != null) ...[
          const SizedBox(height: 2),
          Text(
            isSunrise ? '✦ $goldenRangeText' : '$goldenRangeText ✦',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
              color: const Color(0xFFFCD34D).withValues(alpha: 0.84),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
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
    this.showGoldenHour = false,
  });

  final AstronomyInfo astro;
  final Color accent;
  final bool showGoldenHour;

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

    // Seamless camera-inspired color-temperature gradient across the full solar arc:
    // Deep Sunset Orange -> Warm Gold -> Champagne -> Clear Sky/Accent -> Champagne -> Warm Gold -> Deep Sunset Orange
    final arcRect = Rect.fromLTRB(padX, peakY, w - padX, horizonY);
    final gEnd = astro.goldenMorningProgressEnd.clamp(0.06, 0.22);
    final gStart = astro.goldenEveningProgressStart.clamp(0.78, 0.94);
    final daySkyColor = Color.lerp(const Color(0xFF7DD3FC), accent, 0.45)!;

    Shader buildTempArcShader(double opacity) => LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          stops: [0.0, gEnd * 0.65, gEnd + 0.06, 0.5, gStart - 0.06, 1.0 - (1.0 - gStart) * 0.65, 1.0],
          colors: [
            const Color(0xFFEA580C).withValues(alpha: opacity),
            const Color(0xFFF59E0B).withValues(alpha: opacity),
            const Color(0xFFFDE68A).withValues(alpha: opacity),
            daySkyColor.withValues(alpha: opacity),
            const Color(0xFFFDE68A).withValues(alpha: opacity),
            const Color(0xFFF59E0B).withValues(alpha: opacity),
            const Color(0xFFEA580C).withValues(alpha: opacity),
          ],
        ).createShader(arcRect);

    if (showGoldenHour && astro.isDaytime) {
      // Subtle Blue Hour royal twilight whispers extending just outside sunrise/sunset horizon edges
      const blueHourCol = Color(0xFF3B82F6);
      canvas.drawLine(
        Offset(math.max(2.0, padX - 11), horizonY + 2.5),
        Offset(padX, horizonY),
        Paint()
          ..color = blueHourCol.withValues(alpha: 0.55)
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        Offset(w - padX, horizonY),
        Offset(math.min(w - 2.0, w - padX + 11), horizonY + 2.5),
        Paint()
          ..color = blueHourCol.withValues(alpha: 0.55)
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );

      // Soft ambient glow under full color-temperature arc
      canvas.drawPath(
        trackPath,
        Paint()
          ..shader = buildTempArcShader(0.22)
          ..strokeWidth = 6.5
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
      // Full color-temperature arc (gentle opacity for upcoming portion)
      canvas.drawPath(
        trackPath,
        Paint()
          ..shader = buildTempArcShader(0.55)
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    } else {
      final isBlueHour = astro.solarPhase == SolarPhaseKind.blueMorning ||
          astro.solarPhase == SolarPhaseKind.blueEvening;
      canvas.drawPath(
        trackPath,
        Paint()
          ..color = (isBlueHour ? const Color(0xFF60A5FA) : Colors.white)
              .withValues(alpha: isBlueHour ? 0.34 : 0.13)
          ..strokeWidth = isBlueHour ? 2.4 : 2.0
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }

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

      final inGolden = showGoldenHour &&
          (astro.solarPhase == SolarPhaseKind.goldenMorning ||
              astro.solarPhase == SolarPhaseKind.goldenEvening);
      final orbTint = inGolden ? const Color(0xFFF59E0B) : accent;

      // Soft luminous atmosphere fill under traveled solar path
      canvas.drawPath(
        fillPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              orbTint.withValues(alpha: 0.16),
              orbTint.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromLTRB(padX, peakY, w - padX, horizonY)),
      );

      // Vivid traveled portion of the seamless color-temperature arc
      canvas.drawPath(
        traveledPath,
        Paint()
          ..shader = showGoldenHour ? buildTempArcShader(1.0) : null
          ..color = accent
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );

      // Luminous Sun orb with 12 alternating watchmaker sunburst rays (preserves signature Off-Grid+ sun!)
      const haloR = 19.0;
      canvas.drawCircle(
        sunPt,
        haloR,
        Paint()
          ..shader = RadialGradient(
            colors: [orbTint.withValues(alpha: 0.56), orbTint.withValues(alpha: 0.0)],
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
            ..color = orbTint.withValues(alpha: isMajor ? 0.95 : 0.65)
            ..strokeWidth = isMajor ? 1.4 : 1.0
            ..strokeCap = StrokeCap.round,
        );
      }

      canvas.drawCircle(sunPt, 6.2, Paint()..color = MoserPalette.text);
      canvas.drawCircle(
        sunPt,
        6.2,
        Paint()
          ..color = orbTint.withValues(alpha: 0.55)
          ..strokeWidth = 1.2
          ..style = PaintingStyle.stroke,
      );
    } else {
      // Nighttime: deep midnight night-sky dome + crisp constellation stars;
      // 3D Moon Phase complication below takes center stage.
      final domePath = Path()..moveTo(arcPoint(0).dx, horizonY);
      for (var i = 0; i <= steps; i++) {
        final pt = arcPoint(i / steps);
        domePath.lineTo(pt.dx, pt.dy);
      }
      domePath
        ..lineTo(arcPoint(1).dx, horizonY)
        ..close();
      canvas.drawPath(
        domePath,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xD602040A),
              Color(0x80050914),
              Color(0x00050914),
            ],
          ).createShader(Rect.fromLTRB(padX, peakY, w - padX, horizonY)),
      );

      // Subtle dusk afterglow at right (sunset) anchor
      final sunsetPt = arcPoint(1.0);
      const duskR = 13.0;
      canvas.drawCircle(
        sunsetPt,
        duskR,
        Paint()
          ..shader = RadialGradient(
            colors: [accent.withValues(alpha: 0.28), accent.withValues(alpha: 0.0)],
          ).createShader(Rect.fromCircle(center: sunsetPt, radius: duskR)),
      );

      // Seasonal & hemisphere-aware constellation inside the night sky dome
      final spec = seasonalConstellationSpec(astro.constellation);
      final pts = spec.stars
          .map((st) => Offset(padX + spanW * st.$1, horizonY - arcH * st.$2))
          .toList();

      // Delicate constellation lines
      final linePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.24)
        ..strokeWidth = 0.85
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      for (final edge in spec.edges) {
        canvas.drawLine(pts[edge.$1], pts[edge.$2], linePaint);
      }

      // Subtle background stardust near dome flanks
      for (final bg in const [(0.19, 0.34, 1.1), (0.83, 0.32, 1.1)]) {
        canvas.drawCircle(
          Offset(padX + spanW * bg.$1, horizonY - arcH * bg.$2),
          bg.$3,
          Paint()..color = Colors.white.withValues(alpha: 0.42),
        );
      }

      // Constellation stars (major stars with 4-point sparkle + Fumé halo)
      for (var i = 0; i < spec.stars.length; i++) {
        final pt = pts[i];
        final isMajor = spec.stars[i].$3;
        final r = isMajor ? 3.8 : 1.7;
        if (isMajor) {
          canvas.drawCircle(
            pt,
            r * 2.4,
            Paint()
              ..shader = RadialGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.42),
                  accent.withValues(alpha: 0.20),
                  Colors.transparent,
                ],
              ).createShader(Rect.fromCircle(center: pt, radius: r * 2.4)),
          );
          final rayPaint = Paint()
            ..color = Colors.white.withValues(alpha: 0.96)
            ..strokeWidth = 1.15
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(Offset(pt.dx, pt.dy - r * 1.45), Offset(pt.dx, pt.dy + r * 1.45), rayPaint);
          canvas.drawLine(Offset(pt.dx - r * 1.45, pt.dy), Offset(pt.dx + r * 1.45, pt.dy), rayPaint);
        }
        canvas.drawCircle(
          pt,
          isMajor ? 1.8 : r,
          Paint()..color = Colors.white.withValues(alpha: isMajor ? 1.0 : 0.84),
        );
      }

      // Horological dial-style micro constellation engraving in upper right
      final tp = TextPainter(
        text: TextSpan(
          text: astro.constellation.label,
          style: TextStyle(
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
            color: Colors.white.withValues(alpha: 0.54),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(w - padX - tp.width + 4, 2));
    }
  }

  @override
  bool shouldRepaint(covariant _SolarHorizonPainter oldDelegate) {
    return oldDelegate.astro.currentMinutes != astro.currentMinutes ||
        oldDelegate.astro.sunriseText != astro.sunriseText ||
        oldDelegate.astro.constellation != astro.constellation ||
        oldDelegate.accent != accent;
  }
}

/// Shared seasonal constellation star & edge definitions (Northern & Southern hemispheres).
({List<(double, double, bool)> stars, List<(int, int)> edges}) seasonalConstellationSpec(
  SeasonalConstellation c,
) {
  switch (c) {
    case SeasonalConstellation.orion:
      return (
        stars: const [
          (0.38, 0.82, true),
          (0.60, 0.78, false),
          (0.45, 0.50, false),
          (0.50, 0.53, true),
          (0.55, 0.56, false),
          (0.40, 0.20, false),
          (0.62, 0.24, true),
        ],
        edges: const [
          (0, 1),
          (0, 2),
          (1, 4),
          (2, 3),
          (3, 4),
          (2, 5),
          (4, 6),
          (5, 6),
        ],
      );
    case SeasonalConstellation.ursaMajor:
      return (
        stars: const [
          (0.26, 0.62, false),
          (0.35, 0.68, false),
          (0.44, 0.60, false),
          (0.53, 0.52, true),
          (0.55, 0.26, false),
          (0.71, 0.28, false),
          (0.73, 0.58, true),
        ],
        edges: const [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 3)],
      );
    case SeasonalConstellation.cygnus:
      return (
        stars: const [
          (0.50, 0.86, true),
          (0.50, 0.54, true),
          (0.50, 0.18, false),
          (0.31, 0.60, false),
          (0.69, 0.48, false),
        ],
        edges: const [(0, 1), (1, 2), (3, 1), (1, 4)],
      );
    case SeasonalConstellation.cassiopeia:
      return (
        stars: const [
          (0.28, 0.68, false),
          (0.39, 0.34, true),
          (0.50, 0.60, true),
          (0.61, 0.32, false),
          (0.72, 0.70, true),
        ],
        edges: const [(0, 1), (1, 2), (2, 3), (3, 4)],
      );
    case SeasonalConstellation.crux:
      return (
        stars: const [
          (0.50, 0.84, true),
          (0.50, 0.20, true),
          (0.38, 0.54, true),
          (0.62, 0.58, false),
          (0.44, 0.38, false),
        ],
        edges: const [(0, 1), (2, 3)],
      );
    case SeasonalConstellation.scorpius:
      return (
        stars: const [
          (0.30, 0.72, false),
          (0.37, 0.62, true),
          (0.45, 0.52, false),
          (0.51, 0.34, false),
          (0.60, 0.22, false),
          (0.69, 0.28, true),
          (0.72, 0.42, false),
        ],
        edges: const [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6)],
      );
  }
}

/// Reusable Antique Horological Moon Face painter shared by the Hero card and Watch Passport.
class AntiqueMoonFacePainter extends CustomPainter {
  const AntiqueMoonFacePainter({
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

    // Pitch-obsidian lunar shadow side (clearly darker than card background so waning/waxing shadow stands out)
    canvas.drawCircle(center, r, Paint()..color = const Color(0xFF03050A));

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

    // Antique horological Moon Face engraving clipped to the illuminated hemisphere.
    // Expression evolves gracefully across the lunar cycle:
    //   New (slumbering) -> Waxing (awakening) -> Full (radiant serene smile) -> Waning (drowsy repose).
    canvas.save();
    canvas.clipPath(litPath);

    final inkColor = const Color(0xFF0F172A).withValues(alpha: 0.68);
    final softInk = const Color(0xFF1E293B).withValues(alpha: 0.36);
    final cheekColor = const Color(0xFF64748B).withValues(alpha: 0.16);

    final isFullWindow = normalized >= 0.42 && normalized <= 0.58;
    final isWaxingWindow = normalized > 0.06 && normalized < 0.42;
    // Waning (0.58..0.94) and New (<0.06 or >0.94) use serene closed/drowsy eyelids

    final strokeFine = Paint()
      ..color = inkColor
      ..strokeWidth = math.max(0.85, r * 0.065)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final browPaint = Paint()
      ..color = softInk
      ..strokeWidth = math.max(0.7, r * 0.052)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Subtle sculpted cheek shading near the outer contour (antique relief feel)
    canvas.drawCircle(Offset(center.dx - r * 0.52, center.dy + r * 0.16), r * 0.16, Paint()..color = cheekColor);
    canvas.drawCircle(Offset(center.dx + r * 0.52, center.dy + r * 0.16), r * 0.16, Paint()..color = cheekColor);

    // Wide, graceful arched antique eyebrows
    for (final side in const [-1.0, 1.0]) {
      final brow = Path()
        ..moveTo(center.dx + side * r * 0.17, center.dy - r * 0.34)
        ..quadraticBezierTo(
          center.dx + side * r * 0.37,
          center.dy - r * 0.48,
          center.dx + side * r * 0.58,
          center.dy - r * 0.31,
        );
      canvas.drawPath(brow, browPaint);
    }

    // Eyes: generously spaced, evolving by lunar phase
    if (isFullWindow) {
      // Full Moon: poised, serene open antique eyes with fine upper lid & pupil
      for (final side in const [-1.0, 1.0]) {
        final ex = center.dx + side * r * 0.37;
        final ey = center.dy - r * 0.15;
        final lid = Path()
          ..moveTo(ex - r * 0.17, ey + r * 0.03)
          ..quadraticBezierTo(ex, ey - r * 0.12, ex + r * 0.17, ey + r * 0.03);
        canvas.drawPath(lid, strokeFine);
        canvas.drawCircle(Offset(ex, ey + r * 0.01), r * 0.062, Paint()..color = inkColor);
      }
    } else if (isWaxingWindow) {
      // Waxing: gentle awakening half-open eyes (upward almond curve + subtle iris)
      for (final side in const [-1.0, 1.0]) {
        final ex = center.dx + side * r * 0.37;
        final ey = center.dy - r * 0.14;
        final lid = Path()
          ..moveTo(ex - r * 0.16, ey + r * 0.03)
          ..quadraticBezierTo(ex, ey - r * 0.08, ex + r * 0.16, ey + r * 0.03);
        canvas.drawPath(lid, strokeFine);
        canvas.drawCircle(Offset(ex, ey + r * 0.02), r * 0.045, Paint()..color = inkColor.withValues(alpha: 0.85));
      }
    } else {
      // Waning & New: peaceful sleeping / drowsy downward-curved eyelids
      for (final side in const [-1.0, 1.0]) {
        final ex = center.dx + side * r * 0.37;
        final ey = center.dy - r * 0.13;
        final closedLid = Path()
          ..moveTo(ex - r * 0.17, ey - r * 0.02)
          ..quadraticBezierTo(ex, ey + r * 0.11, ex + r * 0.17, ey - r * 0.02);
        canvas.drawPath(closedLid, strokeFine);
      }
    }

    // Classic delicate nose bridge (subtle antique curve)
    final nose = Path()
      ..moveTo(center.dx, center.dy - r * 0.22)
      ..quadraticBezierTo(center.dx - r * 0.06, center.dy + r * 0.07, center.dx + r * 0.05, center.dy + r * 0.14);
    canvas.drawPath(nose, browPaint);

    // Mouth: warm serene smile spaced lower for classic antique proportions
    final mouthY = center.dy + r * 0.38;
    final smileDepth = isFullWindow ? r * 0.16 : (isWaxingWindow ? r * 0.12 : r * 0.07);
    final mouthW = isFullWindow ? r * 0.29 : r * 0.23;
    final mouth = Path()
      ..moveTo(center.dx - mouthW, mouthY - r * 0.03)
      ..quadraticBezierTo(center.dx, mouthY + smileDepth, center.dx + mouthW, mouthY - r * 0.03);
    canvas.drawPath(mouth, strokeFine);

    // Subtle antique chin dimple contour
    final chin = Path()
      ..moveTo(center.dx - r * 0.11, center.dy + r * 0.59)
      ..quadraticBezierTo(center.dx, center.dy + r * 0.64, center.dx + r * 0.11, center.dy + r * 0.59);
    canvas.drawPath(chin, browPaint);

    canvas.restore();

    // Crisp metallic horological bezel so the full circular silhouette clearly reveals the dark shadowed portion
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.62)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant AntiqueMoonFacePainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.accent != accent;
}
