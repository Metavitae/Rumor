import 'package:flutter/material.dart';

/// Vero's mark, coded vector per the design spec (100x100 viewBox).
class VeroMark extends StatelessWidget {
  const VeroMark({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _VeroMarkPainter()),
    );
  }
}

class _VeroMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    final white = Paint()..color = Colors.white;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 100, 100),
        const Radius.circular(26),
      ),
      Paint()..color = const Color(0xFF150A20),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(4, 34, 40, 27),
        const Radius.circular(13),
      ),
      white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(56, 34, 40, 27),
        const Radius.circular(13),
      ),
      white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(41, 41, 18, 7),
        const Radius.circular(3.5),
      ),
      white,
    );
    final lips = Path()
      ..moveTo(32, 74)
      ..cubicTo(37, 66, 45, 66, 50, 70)
      ..cubicTo(55, 66, 63, 66, 68, 74)
      ..cubicTo(63, 84, 37, 84, 32, 74)
      ..close();
    canvas.drawPath(lips, Paint()..color = const Color(0xFFFF4FA3));
    canvas.drawCircle(const Offset(74, 66), 3.4, white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
