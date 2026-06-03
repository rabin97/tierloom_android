import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../utils/messaging_colors.dart';

/// Empty state shown when the inbox has no conversations.
class InboxEmptyState extends StatelessWidget {
  const InboxEmptyState({super.key, required this.colors});

  final MessagingColors colors;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: colors.primaryMuted,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.chat_bubble_outline_rounded,
                size: 38,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 24),

            // Headline
            Text(
              'No messages yet',
              textAlign: TextAlign.center,
              style: AppTextStyles.headlineSmall.copyWith(
                color: colors.textPrimary,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 10),

            // Body
            Text(
              'Your conversations will appear here when messages arrive.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: colors.textSecondary,
                letterSpacing: 0,
                height: 1.55,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Empty state shown when a search returns no results.
class InboxSearchEmptyState extends StatelessWidget {
  const InboxSearchEmptyState({
    super.key,
    required this.query,
    required this.colors,
  });

  final String query;
  final MessagingColors colors;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 52,
              color: colors.textTertiary,
            ),
            const SizedBox(height: 16),
            Text(
              'No results for "$query"',
              textAlign: TextAlign.center,
              style: AppTextStyles.titleMedium.copyWith(
                color: colors.textPrimary,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try a different name or check your spelling.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: colors.textSecondary,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Inline error state with retry action.
class InboxErrorState extends StatelessWidget {
  const InboxErrorState({
    super.key,
    required this.message,
    required this.colors,
    required this.onRetry,
  });

  final String message;
  final MessagingColors colors;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 52, color: colors.textTertiary),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: colors.textSecondary,
                letterSpacing: 0,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Try again'),
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.primary,
                side: BorderSide(color: colors.primary.withValues(alpha: 0.4)),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
