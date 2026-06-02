import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../utils/auth_colors.dart';

class AuthCard extends StatelessWidget {
  final Widget child;

  const AuthCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = AuthColors.of(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: colors.cardGradient,
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: colors.cardBorder, width: 0.5),
              boxShadow: [
                BoxShadow(
                  color: colors.shadow,
                  blurRadius: 60,
                  offset: const Offset(0, 24),
                ),
              ],
            ),
          ),
          Positioned(
            right: -72,
            top: -56,
            width: 210,
            height: 210,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.primary.withValues(
                      alpha: colors.isLight ? 0.16 : 0.08,
                    ),
                    AppColors.primary.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: -64,
            bottom: -52,
            width: 190,
            height: 190,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.warningLight.withValues(
                      alpha: colors.isLight ? 0.14 : 0.06,
                    ),
                    AppColors.warningLight.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: CustomPaint(painter: _AuthCardGridPainter(colors)),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: colors.innerHighlight,
                    width: 0.7,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _AuthCardGridPainter extends CustomPainter {
  final AuthColors colors;

  const _AuthCardGridPainter(this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = colors.cardGridLine
      ..strokeWidth = 1;
    const step = 72.0;

    for (var x = 0.0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AuthCardGridPainter oldDelegate) {
    return oldDelegate.colors != colors;
  }
}
