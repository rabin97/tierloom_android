import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/theme/app_colors.dart';
import '../data/shortlist_models.dart';

class CreatorCard extends StatelessWidget {
  const CreatorCard({
    super.key,
    required this.creator,
    this.isLockedPreview = false,
    this.onStatusChange,
  });

  final CreatorShortlistItem creator;
  final bool isLockedPreview;
  final ValueChanged<CreatorShortlistStatus>? onStatusChange;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _buildCoverAndAvatar(isDark),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 40, 16, 16),
            child: Column(
              children: [
                _buildStatusAndFit(isDark),
                const SizedBox(height: 12),
                _buildProfileInfo(isDark),
                const SizedBox(height: 12),
                _buildNicheTags(isDark),
                const SizedBox(height: 16),
                _buildMetricsRow(isDark),
                if (!isLockedPreview) const SizedBox(height: 20),
                if (!isLockedPreview) _buildActionButtons(isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoverAndAvatar(bool isDark) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: [
        Container(
          height: 120,
          width: double.infinity,
          color: AppColors.primaryContainerDark,
          child: creator.coverImageUrl != null
              ? CachedNetworkImage(
                  imageUrl: creator.coverImageUrl!,
                  fit: BoxFit.cover,
                )
              : null,
        ),
        Positioned(
          top: 12,
          right: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${creator.matchScore}% match',
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -32,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
              shape: BoxShape.circle,
            ),
            child: CircleAvatar(
              radius: 32,
              backgroundColor: AppColors.primaryContainerLight,
              backgroundImage: creator.avatarUrl != null
                  ? CachedNetworkImageProvider(creator.avatarUrl!)
                  : null,
              child: creator.avatarUrl == null
                  ? Text(
                      creator.name.isNotEmpty ? creator.name[0].toUpperCase() : '?',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusAndFit(bool isDark) {
    Color statusColor;
    switch (creator.status) {
      case CreatorShortlistStatus.priority:
        statusColor = Colors.cyan;
        break;
      case CreatorShortlistStatus.negotiating:
        statusColor = Colors.orange;
        break;
      case CreatorShortlistStatus.awaitingBrief:
        statusColor = Colors.purple;
        break;
      case CreatorShortlistStatus.backup:
        statusColor = Colors.grey;
        break;
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: statusColor.withValues(alpha: 0.3)),
          ),
          child: Text(
            creator.status.label.toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: statusColor,
              letterSpacing: 1.2,
            ),
          ),
        ),
        if (creator.fit == ShortlistFitLevel.high) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.successLight.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.successLight.withValues(alpha: 0.3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.check_circle_rounded, size: 12, color: AppColors.successLight),
                SizedBox(width: 4),
                Text(
                  'HIGH FIT',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppColors.successLight,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ]
      ],
    );
  }

  Widget _buildProfileInfo(bool isDark) {
    return Column(
      children: [
        Text(
          creator.name,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Text(
          '@${creator.username} • ${creator.primaryPlatform} • ${creator.location}',
          style: TextStyle(
            fontSize: 14,
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 12),
        Text(
          creator.headline,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildNicheTags(bool isDark) {
    final tags = [creator.niche, ...creator.formats]
        .where((t) => t.isNotEmpty && t != '–')
        .take(3)
        .toList();

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: tags.map((tag) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceElevatedDark : AppColors.surfaceElevatedLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
          ),
          child: Text(
            tag,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMetricsRow(bool isDark) {
    Widget metricColumn(String label, String value) {
      return Expanded(
        child: Column(
          children: [
            Text(
              label.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isLockedPreview ? '***' : value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
            width: 1,
            style: BorderStyle.solid,
          ),
        ),
      ),
      child: Row(
        children: [
          metricColumn('Followers', creator.formattedFollowers),
          Container(
            height: 30,
            width: 1,
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
          metricColumn('Audience', '${creator.audienceMatch}%'),
          Container(
            height: 30,
            width: 1,
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
          metricColumn('Engage', creator.engagementRate),
        ],
      ),
    );
  }

  Widget _buildActionButtons(bool isDark) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        ElevatedButton.icon(
          onPressed: () {},
          style: ElevatedButton.styleFrom(
            backgroundColor: isDark ? AppColors.white : AppColors.black,
            foregroundColor: isDark ? AppColors.black : AppColors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            minimumSize: Size.zero,
          ),
          icon: const Icon(Icons.arrow_outward_rounded, size: 14),
          label: const Text('View profile', style: TextStyle(fontSize: 12)),
        ),
        OutlinedButton.icon(
          onPressed: () {},
          style: OutlinedButton.styleFrom(
            foregroundColor: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            side: BorderSide(color: isDark ? AppColors.borderDark : AppColors.borderLight),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            minimumSize: Size.zero,
          ),
          icon: const Icon(Icons.chat_bubble_outline_rounded, size: 14),
          label: const Text('Message', style: TextStyle(fontSize: 12)),
        ),
        if (creator.status == CreatorShortlistStatus.priority && onStatusChange != null)
          TextButton(
            onPressed: () => onStatusChange!(CreatorShortlistStatus.negotiating),
            style: TextButton.styleFrom(
              backgroundColor: Colors.orange.withValues(alpha: 0.1),
              foregroundColor: Colors.orange,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              minimumSize: Size.zero,
            ),
            child: const Text('Create offer', style: TextStyle(fontSize: 12)),
          ),
      ],
    );
  }
}
