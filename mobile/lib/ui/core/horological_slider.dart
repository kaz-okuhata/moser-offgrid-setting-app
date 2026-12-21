import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Custom H. Moser & Cie. inspired horological precision gauge slider.
/// Features 36 engraved chronograph tick marks, fumé active glow trail,
/// brushed metallic crown-style indicator knob with lume slit, and per-step haptics.
class HorologicalGaugeSlider extends StatefulWidget {
  const HorologicalGaugeSlider({
    super.key,
    required this.value,
    required this.max,
    required this.accentColor,
    required this.onChanged,
  });

  final int value;
  final int max;
  final Color accentColor;
  final ValueChanged<int> onChanged;

  @override
  State<HorologicalGaugeSlider> createState() => _HorologicalGaugeSliderState();
}

class _HorologicalGaugeSliderState extends State<HorologicalGaugeSlider> {
  static const double _hPad = 14.0;
  static const Set<int> _majorIndices = {0, 4, 9, 14, 17, 23, 29, 35};
  static const List<(int, String)> _labels = [
    (0, '1m'),
    (14, '15m'),
    (17, '30m'),
    (23, '60m'),
    (35, '120m'),
  ];

  bool _dragging = false;

  void _updateFromLocalDx(double dx, double totalWidth) {
    final trackWidth = (totalWidth - _hPad * 2).clamp(1.0, double.infinity);
    final t = ((dx - _hPad) / trackWidth).clamp(0.0, 1.0);
    final next = (t * widget.max).round().clamp(0, widget.max);
    if (next != widget.value) {
      HapticFeedback.selectionClick();
      widget.onChanged(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _updateFromLocalDx(d.localPosition.dx, width),
              onHorizontalDragStart: (d) {
                setState(() => _dragging = true);
                _updateFromLocalDx(d.localPosition.dx, width);
              },
              onHorizontalDragUpdate: (d) => _updateFromLocalDx(d.localPosition.dx, width),
              onHorizontalDragEnd: (_) => setState(() => _dragging = false),
              onHorizontalDragCancel: () => setState(() => _dragging = false),
              child: SizedBox(
                height: 52,
                width: width,
                child: CustomPaint(
                  painter: _HorologicalGaugePainter(
                    value: widget.value,
                    max: widget.max,
                    accentColor: widget.accentColor,
                    dragging: _dragging,
                    hPad: _hPad,
                    majorIndices: _majorIndices,
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 2),
        LayoutBuilder(
          builder: (context, constraints) {
            final trackWidth = (constraints.maxWidth - _hPad * 2).clamp(1.0, double.infinity);
            return SizedBox(
              height: 16,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final (idx, text) in _labels)
                    Positioned(
                      left: idx == 0
                          ? _hPad - 4
                          : idx == widget.max
                              ? null
                              : (_hPad + (idx / widget.max) * trackWidth - 16),
                      right: idx == widget.max ? _hPad - 4 : null,
                      child: Text(
                        text,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: widget.value == idx ? FontWeight.w800 : FontWeight.w600,
                          color: widget.value == idx ? widget.accentColor : MoserPalette.muted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _HorologicalGaugePainter extends CustomPainter {
  const _HorologicalGaugePainter({
    required this.value,
    required this.max,
    required this.accentColor,
    required this.dragging,
    required this.hPad,
    required this.majorIndices,
  });

  final int value;
  final int max;
  final Color accentColor;
  final bool dragging;
  final double hPad;
  final Set<int> majorIndices;

  @override
  void paint(Canvas canvas, Size size) {
    final trackLeft = hPad;
    final trackRight = size.width - hPad;
    final trackW = (trackRight - trackLeft).clamp(1.0, double.infinity);
    final midY = size.height / 2;
    final frac = max > 0 ? (value / max).clamp(0.0, 1.0) : 0.0;
    final knobX = trackLeft + frac * trackW;

    // 1. Recessed instrument rail background
    final railRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(2, midY - 17, size.width - 4, 34),
      const Radius.circular(12),
    );
    canvas.drawRRect(railRect, Paint()..color = const Color(0xFF080C14));
    canvas.drawRRect(
      railRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = Colors.white.withValues(alpha: 0.07),
    );

    // 2. Subtle fumé active glow trail inside rail
    if (frac > 0.001) {
      canvas.save();
      canvas.clipRRect(railRect);
      final glowRect = Rect.fromLTWH(2, midY - 17, (knobX - 2).clamp(0.0, size.width), 34);
      final glowPaint = Paint()
        ..shader = LinearGradient(
          colors: [
            accentColor.withValues(alpha: 0.04),
            accentColor.withValues(alpha: 0.18),
          ],
        ).createShader(glowRect);
      canvas.drawRect(glowRect, glowPaint);
      canvas.restore();
    }

    // 3. 36 precision chronograph tick marks
    for (var i = 0; i <= max; i++) {
      final x = trackLeft + (i / max) * trackW;
      final isMajor = majorIndices.contains(i);
      final isActive = i <= value;
      final halfH = isMajor ? 9.5 : 5.0;
      final tickPaint = Paint()
        ..strokeWidth = isMajor ? 1.8 : 1.15
        ..strokeCap = StrokeCap.round
        ..color = isActive
            ? (isMajor ? accentColor : accentColor.withValues(alpha: 0.68))
            : Colors.white.withValues(alpha: isMajor ? 0.32 : 0.14);
      canvas.drawLine(Offset(x, midY - halfH), Offset(x, midY + halfH), tickPaint);
    }

    // 4. Active hairline centerline linking start to knob
    if (frac > 0.001) {
      canvas.drawLine(
        Offset(trackLeft, midY),
        Offset(knobX, midY),
        Paint()
          ..color = accentColor.withValues(alpha: 0.45)
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round,
      );
    }

    // 5. Brushed metallic Moser crown-style vertical indicator knob
    final knobW = dragging ? 15.0 : 13.5;
    final knobH = dragging ? 34.0 : 30.0;
    final knobRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(knobX, midY), width: knobW, height: knobH),
      Radius.circular(knobW / 2),
    );

    // Soft halo glow when dragging or resting
    canvas.drawRRect(
      knobRect.inflate(dragging ? 4.0 : 1.5),
      Paint()
        ..color = accentColor.withValues(alpha: dragging ? 0.34 : 0.16)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, dragging ? 8 : 4),
    );

    // Drop shadow
    canvas.drawRRect(
      knobRect.shift(const Offset(0, 2)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Metallic body gradient
    final bodyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFF8FAFC), Color(0xFFCBD5E1), Color(0xFF94A3B8)],
      ).createShader(knobRect.outerRect);
    canvas.drawRRect(knobRect, bodyPaint);

    // Subtle specular border
    canvas.drawRRect(
      knobRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Colors.white.withValues(alpha: 0.75),
    );

    // Razor-thin glowing lume center slit in accent color
    canvas.drawLine(
      Offset(knobX, midY - 7.5),
      Offset(knobX, midY + 7.5),
      Paint()
        ..color = accentColor
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _HorologicalGaugePainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.dragging != dragging;
}
