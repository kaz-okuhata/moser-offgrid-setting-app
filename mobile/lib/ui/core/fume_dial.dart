import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Minimalist circular Moser Fumé dial with signature leaf hands (no watch case or straps).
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
    final radius = size.width / 2 - 2;

    // Fumé radial gradient dial
    final dialPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.2),
        radius: 0.95,
        colors: [palette.dial0, palette.dial1, palette.dial2, const Color(0xFF04070C)],
        stops: const [0.0, 0.48, 0.84, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, dialPaint);

    // Subtle outer & inner rings
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withValues(alpha: 0.16),
    );
    canvas.drawCircle(
      center,
      radius * 0.91,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Colors.white.withValues(alpha: 0.14),
    );

    // 12 / 3 / 6 / 9 baton indices
    for (var i = 0; i < 4; i++) {
      final angle = i * math.pi / 2 - math.pi / 2;
      final isTwelve = i == 0;
      final p1 = center + Offset(math.cos(angle), math.sin(angle)) * (radius * 0.88);
      final p2 = center + Offset(math.cos(angle), math.sin(angle)) * (radius * 0.72);
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = isTwelve ? const Color(0xFFF8FAFC) : const Color(0xFFE2E8F0)
          ..strokeWidth = isTwelve ? 2.4 : 1.7
          ..strokeCap = StrokeCap.round,
      );
    }

    // Moser leaf hour & minute hands
    final hourAngle = ((time.hour % 12) + time.minute / 60.0) * (math.pi / 6);
    final minAngle = time.minute * (math.pi / 30);

    _drawLeafHand(canvas, center, hourAngle, radius * 0.56, radius * 0.08, const Color(0xFFF8FAFC));
    _drawLeafHand(canvas, center, minAngle, radius * 0.77, radius * 0.065, const Color(0xFFE0F2FE));

    // Center cap
    canvas.drawCircle(center, 3.6, Paint()..color = const Color(0xFFF8FAFC));
    canvas.drawCircle(
      center,
      3.6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = const Color(0xFF080B10),
    );
  }

  void _drawLeafHand(
    Canvas canvas,
    Offset center,
    double angleRad,
    double length,
    double halfWidth,
    Color color,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angleRad);
    final path = Path()
      ..moveTo(0, 0)
      ..cubicTo(-halfWidth, -length * 0.35, -halfWidth * 0.7, -length * 0.7, 0, -length)
      ..cubicTo(halfWidth * 0.7, -length * 0.7, halfWidth, -length * 0.35, 0, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FumeDialPainter oldDelegate) =>
      oldDelegate.time.hour != time.hour ||
      oldDelegate.time.minute != time.minute ||
      oldDelegate.palette != palette;
}
