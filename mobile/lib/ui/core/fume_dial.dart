import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Authentic H. Moser & Cie. Off-Grid circular Fumé dial:
/// crisp white outer ring, 12 bold rounded-pill batons (double at 12),
/// calligraphic "H. Moser & Cie." signature, stepped syringe hands, and concentric center hub.
class FumeDial extends StatelessWidget {
  const FumeDial({
    super.key,
    required this.time,
    required this.palette,
    this.size = 112,
    this.onTap,
  });

  final DateTime time;
  final MoserPalette palette;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _FumeDialPainter(time: time, palette: palette),
        ),
      ),
    );
  }
}

class _FumeDialPainter extends CustomPainter {
  _FumeDialPainter({required this.time, required this.palette});

  final DateTime time;
  final MoserPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 2;

    // 1. Fumé radial gradient dial (darker towards rim for crisp Off-Grid contrast)
    final dialPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.05),
        radius: 0.92,
        colors: [
          palette.dial0.withValues(alpha: 0.58),
          palette.dial1.withValues(alpha: 0.85),
          palette.dial2,
          const Color(0xFF04060A),
        ],
        stops: const [0.0, 0.36, 0.72, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawCircle(center, r, dialPaint);

    // 2. Crisp white outer dial ring (signature Off-Grid subdial border)
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (r * 0.032).clamp(1.2, 2.2)
        ..color = Colors.white.withValues(alpha: 0.92),
    );

    // 3. 12 bold rounded-pill white batons (double parallel baton at 12 o'clock)
    final indexPaint = Paint()
      ..color = Colors.white
      ..strokeCap = StrokeCap.round;

    // 12 o'clock double baton
    final twelveWidth = (r * 0.072).clamp(1.6, 4.6);
    final twelveGap = r * 0.056;
    indexPaint.strokeWidth = twelveWidth;
    canvas.drawLine(
      Offset(center.dx - twelveGap, center.dy - r * 0.84),
      Offset(center.dx - twelveGap, center.dy - r * 0.62),
      indexPaint,
    );
    canvas.drawLine(
      Offset(center.dx + twelveGap, center.dy - r * 0.84),
      Offset(center.dx + twelveGap, center.dy - r * 0.62),
      indexPaint,
    );

    // 1..11 o'clock single bold rounded batons
    indexPaint.strokeWidth = (r * 0.078).clamp(1.7, 5.0);
    for (var i = 1; i < 12; i++) {
      final angle = i * (math.pi / 6) - math.pi / 2;
      final dir = Offset(math.cos(angle), math.sin(angle));
      final pOuter = center + dir * (r * 0.83);
      final pInner = center + dir * (r * 0.66);
      canvas.drawLine(pOuter, pInner, indexPaint);
    }

    // 4. Calligraphic "H. Moser & Cie." script logo in upper half (visible on Hero dial)
    if (size.width >= 72) {
      final tp = TextPainter(
        text: TextSpan(
          text: 'H. Moser & Cie.',
          style: TextStyle(
            fontFamily: 'Snell Roundhand',
            fontFamilyFallback: const ['Apple Chancery', 'Zapfino', 'Georgia', 'serif'],
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w500,
            fontSize: r * 0.22,
            letterSpacing: 0.2,
            color: Colors.white.withValues(alpha: 0.90),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(center.dx - tp.width / 2, center.dy - r * 0.42),
      );
    }

    // 5. Iconic Off-Grid stepped syringe white hands
    final hourAngle = ((time.hour % 12) + time.minute / 60.0) * (math.pi / 6);
    final minAngle = time.minute * (math.pi / 30);

    _drawSteppedHand(
      canvas,
      center,
      angleRad: hourAngle,
      bodyLen: r * 0.36,
      totalLen: r * 0.54,
      bodyWidth: (r * 0.115).clamp(2.4, 7.2),
      tipWidth: (r * 0.062).clamp(1.4, 4.0),
    );
    _drawSteppedHand(
      canvas,
      center,
      angleRad: minAngle,
      bodyLen: r * 0.54,
      totalLen: r * 0.77,
      bodyWidth: (r * 0.105).clamp(2.2, 6.6),
      tipWidth: (r * 0.056).clamp(1.3, 3.6),
    );

    // 6. Concentric center pinion hub (white collar -> dark ring -> white center dot)
    canvas.drawCircle(center, r * 0.135, Paint()..color = Colors.white);
    canvas.drawCircle(center, r * 0.072, Paint()..color = const Color(0xFF070A0F));
    canvas.drawCircle(center, r * 0.036, Paint()..color = Colors.white);
  }

  void _drawSteppedHand(
    Canvas canvas,
    Offset center, {
    required double angleRad,
    required double bodyLen,
    required double totalLen,
    required double bodyWidth,
    required double tipWidth,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angleRad);

    // Broad main body segment
    canvas.drawLine(
      Offset.zero,
      Offset(0, -bodyLen),
      Paint()
        ..color = Colors.white
        ..strokeWidth = bodyWidth
        ..strokeCap = StrokeCap.round,
    );
    // Stepped slimmer syringe tip segment
    canvas.drawLine(
      Offset(0, -(bodyLen - bodyWidth * 0.25)),
      Offset(0, -totalLen),
      Paint()
        ..color = Colors.white
        ..strokeWidth = tipWidth
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FumeDialPainter oldDelegate) =>
      oldDelegate.time.hour != time.hour ||
      oldDelegate.time.minute != time.minute ||
      oldDelegate.palette != palette;
}
