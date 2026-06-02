import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../utils/discover_colors.dart';

class DiscoverEmptyState extends StatelessWidget {
  const DiscoverEmptyState({super.key, required this.colors});

  final DiscoverColors colors;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.explore_outlined, color: colors.textMuted, size: 42),
            const SizedBox(height: 12),
            Text(
              'No Discover posts yet',
              style: AppTextStyles.titleMedium.copyWith(
                color: colors.textPrimary,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Fresh creator and brand updates will appear here.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: colors.textMuted,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
