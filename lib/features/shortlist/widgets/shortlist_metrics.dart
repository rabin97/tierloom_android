import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class ShortlistMetrics extends StatelessWidget {
  const ShortlistMetrics({
    super.key,
    required this.shortlistedCount,
    required this.priorityCount,
    required this.averageMatch,
    required this.negotiatingCount,
    required this.fastestReply,
  });

  final int shortlistedCount;
  final int priorityCount;
  final int averageMatch;
  final int negotiatingCount;
  final String fastestReply;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          _buildMetricCard(
            isDark: isDark,
            label: 'SHORTLISTED',
            value: '$shortlistedCount',
            detail: '$priorityCount priority creators in the current score-ranked list.',
            icon: Icons.people_alt_rounded,
          ),
          const SizedBox(width: 12),
          _buildMetricCard(
            isDark: isDark,
            label: 'AVG MATCH',
            value: '$averageMatch%',
            detail: 'Fit score from audience, niche, format, and budget signals.',
            icon: Icons.star_rounded,
          ),
          const SizedBox(width: 12),
          _buildMetricCard(
            isDark: isDark,
            label: 'NEGOTIATING',
            value: '$negotiatingCount',
            detail: 'Creators already discussing rates, scope, or timing.',
            icon: Icons.monetization_on_rounded,
          ),
          const SizedBox(width: 12),
          _buildMetricCard(
            isDark: isDark,
            label: 'FASTEST REPLY',
            value: fastestReply,
            detail: 'Response signal from the top-matched creator.',
            icon: Icons.access_time_filled_rounded,
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required bool isDark,
    required String label,
    required String value,
    required String detail,
    required IconData icon,
  }) {
    return Container(
      width: 240,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceElevatedDark : AppColors.surfaceElevatedLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
