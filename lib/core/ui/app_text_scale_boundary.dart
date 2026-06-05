import 'package:flutter/material.dart';

class AppTextScaleBoundary extends StatelessWidget {
  const AppTextScaleBoundary({
    super.key,
    required this.child,
    this.minScaleFactor = 1,
    this.maxScaleFactor = 1,
  });

  final Widget child;
  final double minScaleFactor;
  final double maxScaleFactor;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      minScaleFactor: minScaleFactor,
      maxScaleFactor: maxScaleFactor,
      child: child,
    );
  }
}
