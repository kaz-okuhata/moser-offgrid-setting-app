import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models/astronomy.dart';
import 'theme.dart';

/// Geneva-inspired 24-hour horological time scrubber for the GMT World Time tab.
/// Highlights the multi-city business-hours overlap ("Sweet Spot") as a soft Fumé light band
/// and scrubs all registered GMT cities in 15-minute snapped increments with subtle haptics.
class WorldTimeScrubber extends StatelessWidget {
  const WorldTimeScrubber({
    super.key,
    required this.offsetMinutes,
    required this.sweetSpot,
    required this.palette,
    required this.title,
    required this.nowLabel,
    required this.businessLabel,
    required this.bestLabel,
    required this.overlapLegendLabel,
    required this.sweetSpotLabel,
    required this.onChanged,
    required this.onResetNow,
  });

  final int offsetMinutes; // 0 .. 1440 (15-min steps)
  final WorldTimeSweetSpot sweetSpot;
  final MoserPalette palette;
  final String title;
  final String nowLabel;
  final String businessLabel;
  final String bestLabel;
  final String overlapLegendLabel;
  final String? sweetSpotLabel;
  final ValueChanged<int> onChanged;
  final VoidCallback onResetNow;

  static const int _maxMinutes = 24 * 60;
  static const int _stepMinutes = WorldTimeSweetSpot.slotMinutes;

  String _offsetBadge() {
    if (offsetMinutes == 0) return nowLabel;
    final h = offsetMinutes ~/ 60;
    final m = offsetMinutes % 60;
    if (m == 0) return '+${h}h';
    return '+${h}h ${m.toString().padLeft(2, '0')}m';
  }

  void _updateFromDx(double dx, double width) {
    if (width <= 0) return;
    final frac = (dx / width).clamp(0.0, 1.0);
    final raw = (frac * _maxMinutes).round();
    final snapped = ((raw / _stepMinutes).round() * _stepMinutes).clamp(0, _maxMinutes);
    if (snapped != offsetMinutes) {
      HapticFeedback.selectionClick();
      onChanged(snapped);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPreview = offsetMinutes > 0;
    final accent = palette.accent;
    final bestStart = sweetSpot.bestStartOffsetMin;
    final slotIdx = (offsetMinutes ~/ _stepMinutes).clamp(0, WorldTimeSweetSpot.totalSlots - 1);
    final activeMatches = sweetSpot.slotMatches.isNotEmpty ? sweetSpot.slotMatches[slotIdx] : 0;
    final isAtAllMatch = sweetSpot.totalCities >= 2 && activeMatches == sweetSpot.totalCities;
    final isAtPeak = sweetSpot.maxMatches >= 2 && activeMatches == sweetSpot.maxMatches;
    final peakColor = sweetSpot.isAllCitiesOverlap ? MoserPalette.emerald : accent;
    final counterColor = isAtAllMatch
        ? MoserPalette.emerald
        : (isAtPeak ? accent : MoserPalette.muted);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: MoserPalette.bg.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isPreview ? accent.withValues(alpha: 0.45) : MoserPalette.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.3,
                          color: MoserPalette.muted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: isPreview ? palette.accentSoft : Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _offsetBadge(),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: isPreview ? accent : MoserPalette.text,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isPreview)
                InkWell(
                  key: const Key('world-scrubber-now-btn'),
                  borderRadius: BorderRadius.circular(999),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    onResetNow();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: palette.accentSoft,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: accent.withValues(alpha: 0.48)),
                    ),
                    child: Text(
                      nowLabel,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: accent,
                      ),
                    ),
                  ),
                )
              else if (sweetSpotLabel != null && bestStart != null)
                Flexible(
                  child: InkWell(
                    key: const Key('world-scrubber-sweetspot-btn'),
                    borderRadius: BorderRadius.circular(999),
                    onTap: () {
                      HapticFeedback.lightImpact();
                      onChanged(bestStart);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: MoserPalette.emerald.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: MoserPalette.emerald.withValues(alpha: 0.42)),
                      ),
                      child: Text(
                        sweetSpotLabel!,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: MoserPalette.emerald,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (_, constraints) {
              final width = constraints.maxWidth;
              return GestureDetector(
                key: const Key('world-time-scrubber-track'),
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => _updateFromDx(d.localPosition.dx, width),
                onHorizontalDragStart: (d) => _updateFromDx(d.localPosition.dx, width),
                onHorizontalDragUpdate: (d) => _updateFromDx(d.localPosition.dx, width),
                child: SizedBox(
                  height: 36,
                  width: width,
                  child: CustomPaint(
                    painter: _WorldTimeScrubberPainter(
                      progress: (offsetMinutes / _maxMinutes).clamp(0.0, 1.0),
                      sweetSpot: sweetSpot,
                      accent: accent,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 4),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('0h', style: TextStyle(fontSize: 9.5, color: MoserPalette.muted, fontFeatures: [FontFeature.tabularFigures()])),
              Text('+6h', style: TextStyle(fontSize: 9.5, color: MoserPalette.muted, fontFeatures: [FontFeature.tabularFigures()])),
              Text('+12h', style: TextStyle(fontSize: 9.5, color: MoserPalette.muted, fontFeatures: [FontFeature.tabularFigures()])),
              Text('+18h', style: TextStyle(fontSize: 9.5, color: MoserPalette.muted, fontFeatures: [FontFeature.tabularFigures()])),
              Text('+24h', style: TextStyle(fontSize: 9.5, color: MoserPalette.muted, fontFeatures: [FontFeature.tabularFigures()])),
            ],
          ),
          if (sweetSpot.totalCities >= 2) ...[
            const SizedBox(height: 7),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Live counter of cities in business hours at the scrubbed time
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: counterColor,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '$activeMatches/${sweetSpot.totalCities} $businessLabel',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: counterColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                // Minimal 2-item hairline legend for bar color bands
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 6,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(2),
                        border: Border.all(color: accent.withValues(alpha: 0.35), width: 0.6),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      overlapLegendLabel,
                      style: const TextStyle(fontSize: 9.5, color: MoserPalette.muted),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 10,
                      height: 6,
                      decoration: BoxDecoration(
                        color: peakColor.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(2),
                        border: Border.all(color: peakColor, width: 0.9),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$bestLabel (${sweetSpot.maxMatches}/${sweetSpot.totalCities})',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: peakColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _WorldTimeScrubberPainter extends CustomPainter {
  const _WorldTimeScrubberPainter({
    required this.progress,
    required this.sweetSpot,
    required this.accent,
  });

  final double progress;
  final WorldTimeSweetSpot sweetSpot;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final trackY = h * 0.5;
    final trackRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, trackY - 12, w, 24),
      const Radius.circular(12),
    );

    // Base obsidian rail
    canvas.drawRRect(
      trackRect,
      Paint()..color = const Color(0xFF070C17),
    );
    canvas.drawRRect(
      trackRect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.08)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Clear 3-tier contrast bands across the 96 slots:
    // 0-1 cities = obsidian | 2+ cities = soft tint | Peak Sweet Spot = vivid fill + crisp top/bottom hairline
    if (sweetSpot.slotMatches.isNotEmpty && sweetSpot.maxMatches >= 2) {
      final slotW = w / WorldTimeSweetSpot.totalSlots;
      canvas.save();
      canvas.clipRRect(trackRect);
      for (var i = 0; i < sweetSpot.slotMatches.length; i++) {
        final m = sweetSpot.slotMatches[i];
        if (m < 2) continue;
        final isPeak = m == sweetSpot.maxMatches;
        final x0 = i * slotW;
        if (isPeak) {
          final color = sweetSpot.isAllCitiesOverlap ? MoserPalette.emerald : accent;
          canvas.drawRect(
            Rect.fromLTWH(x0, trackY - 12, slotW + 0.6, 24),
            Paint()..color = color.withValues(alpha: sweetSpot.isAllCitiesOverlap ? 0.50 : 0.44),
          );
          canvas.drawRect(
            Rect.fromLTWH(x0, trackY - 12, slotW + 0.6, 2.0),
            Paint()..color = color.withValues(alpha: 0.92),
          );
          canvas.drawRect(
            Rect.fromLTWH(x0, trackY + 10, slotW + 0.6, 2.0),
            Paint()..color = color.withValues(alpha: 0.92),
          );
        } else {
          canvas.drawRect(
            Rect.fromLTWH(x0, trackY - 12, slotW + 0.6, 24),
            Paint()..color = accent.withValues(alpha: 0.16),
          );
        }
      }
      canvas.restore();
    }

    // 24-hour fine horological ticks (major every 3h, minor every 1h)
    for (var hr = 0; hr <= 24; hr++) {
      final x = (hr / 24.0) * w;
      final isMajor = hr % 6 == 0;
      final isMid = hr % 3 == 0;
      final halfLen = isMajor ? 7.0 : (isMid ? 5.0 : 3.2);
      canvas.drawLine(
        Offset(x, trackY - halfLen),
        Offset(x, trackY + halfLen),
        Paint()
          ..color = Colors.white.withValues(alpha: isMajor ? 0.36 : (isMid ? 0.22 : 0.12))
          ..strokeWidth = isMajor ? 1.2 : 0.9
          ..strokeCap = StrokeCap.round,
      );
    }

    // Active indicator needle / crown thumb
    final thumbX = (progress * w).clamp(8.0, w - 8.0);
    canvas.drawCircle(
      Offset(thumbX, trackY),
      13.0,
      Paint()..color = accent.withValues(alpha: 0.22),
    );
    final thumbRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(thumbX, trackY), width: 10, height: 24),
      const Radius.circular(5),
    );
    canvas.drawRRect(thumbRect, Paint()..color = MoserPalette.text);
    canvas.drawRRect(
      thumbRect,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(covariant _WorldTimeScrubberPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.accent != accent ||
      oldDelegate.sweetSpot.maxMatches != sweetSpot.maxMatches;
}
