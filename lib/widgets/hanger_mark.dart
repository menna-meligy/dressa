import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The logo mark: a clothes hanger drawn as one line. It is drawn in code
/// so it stays sharp at any size and takes any colour.
class HangerMark extends StatelessWidget {
  const HangerMark({super.key, this.size = 32, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _HangerPainter(color ?? Theme.of(context).colorScheme.primary),
    );
  }
}

class _HangerPainter extends CustomPainter {
  _HangerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 100-unit grid, then scaled to the box.
    final k = size.shortestSide / 100;
    canvas.scale(k);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final hook = Path()
      ..moveTo(50, 44)
      ..lineTo(50, 36)
      ..arcTo(
        Rect.fromCircle(center: const Offset(50, 27), radius: 9),
        math.pi / 2,
        -1.5 * math.pi,
        false,
      );
    final shoulders = Path()
      ..moveTo(50, 44)
      ..lineTo(12, 72)
      ..lineTo(88, 72)
      ..close();
    canvas.drawPath(hook, paint);
    canvas.drawPath(shoulders, paint);
  }

  @override
  bool shouldRepaint(_HangerPainter old) => old.color != color;
}
