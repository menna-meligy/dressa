import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Paints a line-drawn clothes hanger: hook, shoulders and (optionally)
/// the bottom bar. Without the bar it doubles as the circumflex in the
/// wordmark.
class HangerPainter extends CustomPainter {
  HangerPainter({required this.color, this.strokeWidth = 1.5, this.bar = true});

  final Color color;
  final double strokeWidth;
  final bool bar;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final hook = h * 0.42; // height taken by the hook
    final r = hook * 0.36;

    final path = Path()
      // Hook: a small open curl above the apex.
      ..moveTo(cx - r, hook * 0.45)
      ..arcToPoint(Offset(cx + r, hook * 0.45), radius: Radius.circular(r))
      ..quadraticBezierTo(cx + r, hook * 0.8, cx, hook)
      // Shoulders.
      ..moveTo(0, h)
      ..lineTo(cx, hook)
      ..lineTo(w, h);
    if (bar) {
      path
        ..moveTo(0, h)
        ..lineTo(w, h);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(HangerPainter old) =>
      old.color != color || old.strokeWidth != strokeWidth || old.bar != bar;
}

/// A metal rail with a row of empty hangers. Used for empty states and as
/// the top edge of closet sections.
class EmptyRail extends StatelessWidget {
  const EmptyRail({super.key, this.hangers = 5});

  final int hangers;

  @override
  Widget build(BuildContext context) {
    final metal = context.colors.metal;
    return SizedBox(
      height: 44,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 6,
            child: Container(height: 2, color: metal),
          ),
          Positioned.fill(
            top: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (var i = 0; i < hangers; i++)
                  CustomPaint(
                    size: const Size(44, 30),
                    painter: HangerPainter(color: metal),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
