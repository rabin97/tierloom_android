import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../utils/discover_colors.dart';

class DiscoverFeedFooter extends StatelessWidget {
  const DiscoverFeedFooter({
    super.key,
    required this.colors,
    required this.error,
    required this.isLoading,
    required this.onRetry,
  });

  final DiscoverColors colors;
  final String? error;
  final bool isLoading;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        child: Column(
          children: [
            Text(
              error!,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: colors.textMuted,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: isLoading
            ? CircularProgressIndicator(strokeWidth: 2, color: colors.accent)
            : const SizedBox.shrink(),
      ),
    );
  }
}
