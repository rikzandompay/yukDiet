import 'package:flutter/material.dart';

class GoogleGIcon extends StatelessWidget {
  const GoogleGIcon({super.key, this.size = 18});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: const _GoogleGPainter(),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  const _GoogleGPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24.0, size.height / 24.0);

    final blue = Path()
      ..moveTo(23.64, 12.27)
      ..cubicTo(23.64, 11.48, 23.57, 10.73, 23.45, 10.0)
      ..lineTo(12.0, 10.0)
      ..lineTo(12.0, 14.51)
      ..lineTo(18.55, 14.51)
      ..cubicTo(18.26, 16.03, 17.41, 17.33, 16.15, 18.19)
      ..lineTo(16.15, 21.24)
      ..lineTo(20.03, 21.24)
      ..cubicTo(22.30, 19.15, 23.64, 16.07, 23.64, 12.27)
      ..close();

    final green = Path()
      ..moveTo(12.0, 24.0)
      ..cubicTo(15.24, 24.0, 17.95, 22.92, 19.93, 21.09)
      ..lineTo(16.05, 18.04)
      ..cubicTo(14.97, 18.76, 13.60, 19.20, 12.0, 19.20)
      ..cubicTo(8.88, 19.20, 6.23, 17.09, 5.28, 14.24)
      ..lineTo(1.29, 14.24)
      ..lineTo(1.29, 17.38)
      ..cubicTo(3.26, 21.30, 7.31, 24.0, 12.0, 24.0)
      ..close();

    final yellow = Path()
      ..moveTo(5.28, 14.24)
      ..cubicTo(5.04, 13.52, 4.90, 12.75, 4.90, 12.0)
      ..cubicTo(4.90, 11.25, 5.04, 10.48, 5.28, 9.76)
      ..lineTo(5.28, 6.62)
      ..lineTo(1.29, 6.62)
      ..cubicTo(0.47, 8.24, 0.0, 10.06, 0.0, 12.0)
      ..cubicTo(0.0, 13.94, 0.47, 15.76, 1.29, 17.38)
      ..lineTo(5.28, 14.24)
      ..close();

    final red = Path()
      ..moveTo(12.0, 4.75)
      ..cubicTo(13.77, 4.75, 15.35, 5.36, 16.60, 6.55)
      ..lineTo(20.02, 3.13)
      ..cubicTo(17.95, 1.19, 15.24, 0.0, 12.0, 0.0)
      ..cubicTo(7.31, 0.0, 3.26, 2.70, 1.29, 6.62)
      ..lineTo(5.28, 9.76)
      ..cubicTo(6.23, 6.91, 8.88, 4.75, 12.0, 4.75)
      ..close();

    canvas.drawPath(blue, Paint()..color = const Color(0xFF4285F4));
    canvas.drawPath(green, Paint()..color = const Color(0xFF34A853));
    canvas.drawPath(yellow, Paint()..color = const Color(0xFFFBBC05));
    canvas.drawPath(red, Paint()..color = const Color(0xFFEA4335));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
