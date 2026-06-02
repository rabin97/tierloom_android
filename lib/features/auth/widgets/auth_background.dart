import 'package:flutter/material.dart';

import '../utils/auth_colors.dart';

class AuthBackground extends StatelessWidget {
  final AuthColors colors;

  const AuthBackground({super.key, required this.colors});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: AuthBackgroundPainter(colors),
      child: const SizedBox.expand(),
    );
  }
}

class AuthBackgroundPainter extends CustomPainter {
  final AuthColors colors;

  const AuthBackgroundPainter(this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors.pageGradient,
        ).createShader(rect),
    );

    _paintRadialWash(
      canvas,
      size,
      center: Offset(size.width * -0.08, size.height * 0.05),
      radius: size.shortestSide * 0.9,
      color: colors.cyanWash,
    );
    _paintRadialWash(
      canvas,
      size,
      center: Offset(size.width * 1.04, size.height * 0.08),
      radius: size.shortestSide * 0.72,
      color: colors.amberWash,
    );
    _paintRadialWash(
      canvas,
      size,
      center: Offset(size.width * 0.18, size.height * 0.72),
      radius: size.shortestSide * 0.82,
      color: colors.purpleWash,
    );

    final gridPaint = Paint()
      ..color = colors.gridLine
      ..strokeWidth = 1;
    const step = 72.0;

    for (var x = 0.0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = 0.0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  void _paintRadialWash(
    Canvas canvas,
    Size size, {
    required Offset center,
    required double radius,
    required Color color,
  }) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  @override
  bool shouldRepaint(covariant AuthBackgroundPainter oldDelegate) {
    return oldDelegate.colors != colors;
  }
}
