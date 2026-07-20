import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';

/// Gold scales of justice inside a laurel wreath.
class LawyerLegalEmblem extends StatelessWidget {
  const LawyerLegalEmblem({super.key, this.size = 76});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _LaurelScalesPainter(size: size),
      ),
    );
  }
}

class _LaurelScalesPainter extends CustomPainter {
  _LaurelScalesPainter({required this.size});

  final double size;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final center = Offset(canvasSize.width / 2, canvasSize.height / 2);
    final radius = size * 0.4;

    _drawWreath(canvas, center, radius);
    _drawScales(canvas, center, size * 0.32);
  }

  void _drawWreath(Canvas canvas, Offset center, double radius) {
    const leafCount = 16;
    final leafPaint = Paint()
      ..color = HomeColors.gold.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * 0.022
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < leafCount; i++) {
      final angle = (i / leafCount) * math.pi * 2 - math.pi / 2;
      final leafCenter = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      _drawLeaf(canvas, leafCenter, angle + math.pi / 2, size * 0.1, leafPaint);
    }
  }

  void _drawLeaf(
    Canvas canvas,
    Offset center,
    double angle,
    double length,
    Paint paint,
  ) {
    final path = Path();
    final tip = Offset(
      center.dx + math.cos(angle) * length,
      center.dy + math.sin(angle) * length,
    );
    final left = Offset(
      center.dx + math.cos(angle - 0.5) * length * 0.5,
      center.dy + math.sin(angle - 0.5) * length * 0.5,
    );
    final right = Offset(
      center.dx + math.cos(angle + 0.5) * length * 0.5,
      center.dy + math.sin(angle + 0.5) * length * 0.5,
    );
    path.moveTo(center.dx, center.dy);
    path.quadraticBezierTo(left.dx, left.dy, tip.dx, tip.dy);
    path.moveTo(center.dx, center.dy);
    path.quadraticBezierTo(right.dx, right.dy, tip.dx, tip.dy);
    canvas.drawPath(path, paint);
  }

  void _drawScales(Canvas canvas, Offset center, double scaleWidth) {
    final stroke = Paint()
      ..color = HomeColors.gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * 0.022
      ..strokeCap = StrokeCap.round;

    final topY = center.dy - scaleWidth * 0.24;
    final beamY = center.dy - scaleWidth * 0.04;
    final panY = center.dy + scaleWidth * 0.26;
    final halfBeam = scaleWidth * 0.32;

    canvas.drawLine(
      Offset(center.dx, topY),
      Offset(center.dx, beamY + scaleWidth * 0.06),
      stroke,
    );
    canvas.drawLine(
      Offset(center.dx - halfBeam, beamY),
      Offset(center.dx + halfBeam, beamY),
      stroke,
    );

    for (final sign in [-1.0, 1.0]) {
      final panX = center.dx + sign * halfBeam;
      canvas.drawLine(Offset(panX, beamY), Offset(panX, panY), stroke);
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(panX, panY + scaleWidth * 0.04),
          width: scaleWidth * 0.26,
          height: scaleWidth * 0.11,
        ),
        math.pi,
        math.pi,
        false,
        stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Brain AI logo with concentric gold rings — matches the reference.
class LawyerAiBrainIcon extends StatelessWidget {
  const LawyerAiBrainIcon({super.key, this.size = 56});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _AiBrainPainter(size: size),
      ),
    );
  }
}

class _AiBrainPainter extends CustomPainter {
  _AiBrainPainter({required this.size});

  final double size;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final center = Offset(canvasSize.width / 2, canvasSize.height / 2);

    for (var i = 3; i >= 1; i--) {
      final ringPaint = Paint()
        ..color = HomeColors.gold.withValues(alpha: 0.1 + i * 0.05)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      canvas.drawCircle(center, size * (0.28 + i * 0.1), ringPaint);
    }

    final outerPaint = Paint()
      ..color = HomeColors.gold.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * 0.016;
    canvas.drawCircle(center, size * 0.36, outerPaint);

    final fillPaint = Paint()..color = Colors.white.withValues(alpha: 0.06);
    canvas.drawCircle(center, size * 0.36, fillPaint);

    _drawBrain(canvas, center, size * 0.28);

    final textPainter = TextPainter(
      text: TextSpan(
        text: 'AI',
        style: TextStyle(
          color: HomeColors.gold,
          fontSize: size * 0.17,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      center - Offset(textPainter.width / 2, textPainter.height / 2 - size * 0.01),
    );
  }

  void _drawBrain(Canvas canvas, Offset center, double radius) {
    final paint = Paint()
      ..color = HomeColors.gold.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * 0.011;

    final path = Path();
    path.moveTo(center.dx - radius * 0.55, center.dy + radius * 0.15);
    path.quadraticBezierTo(
      center.dx - radius * 0.7,
      center.dy - radius * 0.45,
      center.dx - radius * 0.1,
      center.dy - radius * 0.55,
    );
    path.quadraticBezierTo(
      center.dx + radius * 0.35,
      center.dy - radius * 0.65,
      center.dx + radius * 0.55,
      center.dy - radius * 0.05,
    );
    path.quadraticBezierTo(
      center.dx + radius * 0.65,
      center.dy + radius * 0.45,
      center.dx + radius * 0.05,
      center.dy + radius * 0.55,
    );
    path.quadraticBezierTo(
      center.dx - radius * 0.35,
      center.dy + radius * 0.65,
      center.dx - radius * 0.55,
      center.dy + radius * 0.15,
    );
    canvas.drawPath(path, paint);

    canvas.drawLine(
      Offset(center.dx - radius * 0.15, center.dy - radius * 0.35),
      Offset(center.dx + radius * 0.2, center.dy - radius * 0.1),
      paint,
    );
    canvas.drawLine(
      Offset(center.dx - radius * 0.25, center.dy + radius * 0.05),
      Offset(center.dx + radius * 0.15, center.dy + radius * 0.25),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
