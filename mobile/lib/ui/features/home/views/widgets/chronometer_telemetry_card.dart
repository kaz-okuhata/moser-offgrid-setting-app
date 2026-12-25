import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/watch_models.dart';
import '../../../../core/i18n.dart';
import '../../../../core/moser_icons.dart';
import '../../../../core/theme.dart';

class ChronometerTelemetryCard extends StatelessWidget {
  const ChronometerTelemetryCard({
    super.key,
    required this.summary,
    required this.strings,
    required this.palette,
    required this.onClear,
  });

  final WatchTelemetrySummary summary;
  final AppStrings strings;
  final MoserPalette palette;
  final VoidCallback onClear;

  static String _formatSignedInt(int val) {
    if (val == 0) return '±0s';
    return val > 0 ? '+${val}s' : '${val}s';
  }

  static String _formatRate(double rate) {
    final abs = rate.abs();
    if (abs < 0.05) return '±0.0 s/d';
    final sign = rate > 0 ? '+' : '-';
    return '$sign${abs.toStringAsFixed(1)} s/d';
  }

  @override
  Widget build(BuildContext context) {
    final hasData = summary.sampleCount > 0;
    final latestDriftText =
        summary.latestDriftSec != null ? _formatSignedInt(summary.latestDriftSec!) : '—';
    final avgDriftText = summary.meanAbsDriftSec != null
        ? '${strings.telemetryAvgLabel} ${summary.meanAbsDriftSec!.toStringAsFixed(1)}s'
        : '${strings.telemetryAvgLabel} —';
    final rateText = summary.dailyRateSecPerDay != null
        ? '${strings.telemetryRateLabel} ${_formatRate(summary.dailyRateSecPerDay!)}'
        : '${strings.telemetryRateLabel} —';
    final latestBatText =
        summary.latestBatteryPercent != null ? '${summary.latestBatteryPercent}%' : '—';
    final estDaysText = summary.estimatedDaysRemaining != null
        ? strings.telemetryEstDays(summary.estimatedDaysRemaining!)
        : '—';

    return Card(
      key: const ValueKey('chronometer-telemetry-card'),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                MoserIcon(MoserSvgs.clock, size: 15, color: palette.accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    strings.telemetryTitle,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: MoserPalette.muted,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (hasData) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: palette.accentSoft,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: palette.accent.withValues(alpha: 0.35), width: 0.7),
                    ),
                    child: Text(
                      strings.telemetryRecords(summary.sampleCount),
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: palette.accent,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: onClear,
                    child: Text(
                      strings.telemetryClearBtn,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: MoserPalette.muted,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            if (!hasData)
              Text(
                strings.telemetryEmptyHint,
                style: const TextStyle(
                  fontSize: 12,
                  color: MoserPalette.muted,
                  height: 1.45,
                ),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: _MetricTile(
                      label: strings.telemetryDriftLabel,
                      value: latestDriftText,
                      sub1: avgDriftText,
                      sub2: rateText,
                      accent: palette.accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MetricTile(
                      label: strings.telemetryBatteryLabel,
                      value: latestBatText,
                      sub1: estDaysText,
                      sub2: '',
                      accent: palette.accent,
                    ),
                  ),
                ],
              ),
              if (summary.driftSeries.isNotEmpty) ...[
                const SizedBox(height: 14),
                _SparklineBlock(
                  title: strings.telemetryDriftLabel,
                  palette: palette,
                  painter: _DriftSparklinePainter(
                    values: summary.driftSeries,
                    accent: palette.accent,
                  ),
                ),
              ],
              if (summary.batterySeries.isNotEmpty) ...[
                const SizedBox(height: 10),
                _SparklineBlock(
                  title: strings.telemetryBatteryLabel,
                  palette: palette,
                  painter: _BatterySparklinePainter(
                    values: summary.batterySeries,
                    accent: palette.accent,
                    accent2: palette.accent2,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.sub1,
    required this.sub2,
    required this.accent,
  });

  final String label;
  final String value;
  final String sub1;
  final String sub2;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: MoserPalette.bg.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MoserPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: MoserPalette.muted,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: accent,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            sub2.isEmpty ? sub1 : '$sub1 · $sub2',
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: MoserPalette.muted,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _SparklineBlock extends StatelessWidget {
  const _SparklineBlock({
    required this.title,
    required this.palette,
    required this.painter,
  });

  final String title;
  final MoserPalette palette;
  final CustomPainter painter;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF04070D).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.accent.withValues(alpha: 0.22), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: MoserPalette.muted.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 46,
            width: double.infinity,
            child: CustomPaint(painter: painter),
          ),
        ],
      ),
    );
  }
}

class _DriftSparklinePainter extends CustomPainter {
  _DriftSparklinePainter({required this.values, required this.accent});

  final List<int> values;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final maxAbs = math.max(3, values.map((v) => v.abs()).reduce(math.max));
    final midY = size.height / 2;

    // Dashed 0s center baseline
    final dashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..strokeWidth = 0.8;
    const dashW = 3.0;
    const gap = 3.0;
    for (double x = 0; x < size.width; x += dashW + gap) {
      canvas.drawLine(Offset(x, midY), Offset(math.min(x + dashW, size.width), midY), dashPaint);
    }

    final padX = 4.0;
    final padY = 5.0;
    final usableW = math.max(1.0, size.width - padX * 2);
    final usableH = math.max(1.0, size.height - padY * 2);

    Offset pt(int i) {
      final x = values.length == 1
          ? size.width / 2
          : padX + (i / (values.length - 1)) * usableW;
      final norm = values[i] / maxAbs;
      final y = midY - norm * (usableH / 2);
      return Offset(x, y);
    }

    if (values.length >= 2) {
      final path = Path()..moveTo(pt(0).dx, pt(0).dy);
      for (var i = 1; i < values.length; i++) {
        final p = pt(i);
        path.lineTo(p.dx, p.dy);
      }
      final glowPaint = Paint()
        ..color = accent.withValues(alpha: 0.30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(path, glowPaint);

      final linePaint = Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(path, linePaint);
    }

    final dotPaint = Paint()..color = accent;
    for (var i = 0; i < values.length; i++) {
      final p = pt(i);
      final isLast = i == values.length - 1;
      if (isLast) {
        canvas.drawCircle(p, 5.0, Paint()..color = accent.withValues(alpha: 0.28));
      }
      canvas.drawCircle(p, isLast ? 2.6 : 1.7, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DriftSparklinePainter old) =>
      old.values != values || old.accent != accent;
}

class _BatterySparklinePainter extends CustomPainter {
  _BatterySparklinePainter({
    required this.values,
    required this.accent,
    required this.accent2,
  });

  final List<int> values;
  final Color accent;
  final Color accent2;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final padX = 4.0;
    final padY = 5.0;
    final usableW = math.max(1.0, size.width - padX * 2);
    final usableH = math.max(1.0, size.height - padY * 2);

    // Subtle 50% horizontal guide
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.10)
        ..strokeWidth = 0.7,
    );

    Offset pt(int i) {
      final x = values.length == 1
          ? size.width / 2
          : padX + (i / (values.length - 1)) * usableW;
      final pct = values[i].clamp(0, 100) / 100.0;
      final y = padY + (1.0 - pct) * usableH;
      return Offset(x, y);
    }

    if (values.length >= 2) {
      final linePath = Path()..moveTo(pt(0).dx, pt(0).dy);
      for (var i = 1; i < values.length; i++) {
        final p = pt(i);
        linePath.lineTo(p.dx, p.dy);
      }
      final fillPath = Path.from(linePath)
        ..lineTo(pt(values.length - 1).dx, size.height)
        ..lineTo(pt(0).dx, size.height)
        ..close();

      canvas.drawPath(
        fillPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              accent.withValues(alpha: 0.28),
              accent2.withValues(alpha: 0.02),
            ],
          ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
      );

      canvas.drawPath(
        linePath,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    final lastPt = pt(values.length - 1);
    canvas.drawCircle(lastPt, 5.0, Paint()..color = accent.withValues(alpha: 0.28));
    canvas.drawCircle(lastPt, 2.6, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(covariant _BatterySparklinePainter old) =>
      old.values != values || old.accent != accent || old.accent2 != accent2;
}
