import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme.dart';

/// Google "G" on a white tile, drawn so no logo file is needed.
class GoogleMark extends StatelessWidget {
  const GoogleMark({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: 28,
    height: 28,
    padding: const EdgeInsets.all(5),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(Space.radiusSm),
    ),
    child: const CustomPaint(painter: _GooglePainter()),
  );
}

class _GooglePainter extends CustomPainter {
  const _GooglePainter();

  static const _red = Color(0xFFEA4335);
  static const _yellow = Color(0xFFFBBC05);
  static const _green = Color(0xFF34A853);
  static const _blue = Color(0xFF4285F4);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.21;
    final ring = (Offset.zero & size).deflate(stroke / 2);
    void arc(double from, double sweep, Color color) => canvas.drawArc(
      ring,
      from * math.pi / 180,
      sweep * math.pi / 180,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    arc(200, 118, _red);
    arc(150, 50, _yellow);
    arc(45, 105, _green);
    arc(0, 45, _blue);
    canvas.drawRect(
      Rect.fromLTRB(
        size.width / 2,
        (size.height - stroke) / 2,
        size.width,
        (size.height + stroke) / 2,
      ),
      Paint()..color = _blue,
    );
  }

  @override
  bool shouldRepaint(_GooglePainter old) => false;
}
