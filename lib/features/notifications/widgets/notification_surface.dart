import 'package:flutter/material.dart';

import '../utils/notification_colors.dart';

/// Shared card container used across all notification widgets.
class NotificationSurface extends StatelessWidget {
  const NotificationSurface({
    super.key,
    required this.colors,
    required this.child,
    this.padding,
  });

  final NotificationColors colors;
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
        boxShadow: [
          BoxShadow(
            color: colors.shadow,
            blurRadius: 42,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      padding: padding ?? const EdgeInsets.all(24),
      child: child,
    );
  }
}
