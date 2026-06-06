import 'package:flutter/material.dart';

import '../utils/notification_colors.dart';
import 'notification_surface.dart';

class NotificationSkeleton extends StatelessWidget {
  const NotificationSkeleton({super.key, required this.colors});

  final NotificationColors colors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: NotificationSurface(
        colors: colors,
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: colors.searchFill,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(width: 140, height: 10, color: colors.searchFill),
                  const SizedBox(height: 9),
                  Container(
                    width: double.infinity,
                    height: 12,
                    color: colors.searchFill,
                  ),
                  const SizedBox(height: 7),
                  Container(width: 190, height: 10, color: colors.searchFill),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
