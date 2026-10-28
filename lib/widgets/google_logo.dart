import 'package:flutter/material.dart';

/// Renders the official multi-color Google 'G' logo cleanly as a custom painter widget.
class GoogleLogo extends StatelessWidget {
  final double size;

  const GoogleLogo({super.key, this.size = 20.0});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GoogleLogoPainter(),
      ),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double cx = w / 2;
    final double cy = h / 2;
    final double r = w / 2;
    final strokeWidth = w * 0.22;
    final innerR = r - strokeWidth / 2;
    final innerRect = Rect.fromCircle(center: Offset(cx, cy), radius: innerR);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    // 1. Red arc (Top / Top-Left)
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(innerRect, -3.14159 * 0.75, 3.14159 * 0.55, false, paint);

    // 2. Yellow arc (Left / Bottom-Left)
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(innerRect, -3.14159 * 1.25, 3.14159 * 0.52, false, paint);

    // 3. Green arc (Bottom / Bottom-Right)
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(innerRect, 3.14159 * 0.25, 3.14159 * 0.55, false, paint);

    // 4. Blue arc (Right / Top-Right)
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(innerRect, -3.14159 * 0.2, 3.14159 * 0.45, false, paint);

    // 5. Blue horizontal center bar
    final fillPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;

    final barRect = Rect.fromLTRB(
      cx - (strokeWidth * 0.1),
      cy - (strokeWidth * 0.5),
      w,
      cy + (strokeWidth * 0.5),
    );
    canvas.drawRect(barRect, fillPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
