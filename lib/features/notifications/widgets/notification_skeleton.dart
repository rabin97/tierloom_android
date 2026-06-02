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
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: colors.searchFill,
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(width: 140, height: 14, color: colors.searchFill),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    height: 18,
                    color: colors.searchFill,
                  ),
                  const SizedBox(height: 10),
                  Container(width: 190, height: 14, color: colors.searchFill),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
