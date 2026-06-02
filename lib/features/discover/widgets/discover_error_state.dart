import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../utils/discover_colors.dart';

class DiscoverErrorState extends StatelessWidget {
  const DiscoverErrorState({
    super.key,
    required this.colors,
    required this.message,
    required this.onRetry,
  });

  final DiscoverColors colors;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, color: colors.textMuted, size: 42),
            const SizedBox(height: 12),
            Text(
              'Could not load Discover',
              style: AppTextStyles.titleMedium.copyWith(
                color: colors.textPrimary,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: colors.textMuted,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
