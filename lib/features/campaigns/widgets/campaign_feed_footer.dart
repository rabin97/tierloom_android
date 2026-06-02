import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../utils/campaign_colors.dart';

class CampaignFeedFooter extends StatelessWidget {
  const CampaignFeedFooter({
    super.key,
    required this.colors,
    required this.isLoading,
    required this.error,
    required this.onRetry,
  });

  final CampaignColors colors;
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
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
            const SizedBox(height: 8),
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
