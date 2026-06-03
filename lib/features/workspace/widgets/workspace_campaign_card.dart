import 'package:flutter/material.dart';

import '../../campaigns/data/campaign_models.dart';

class WorkspaceCampaignCard extends StatelessWidget {
  const WorkspaceCampaignCard({
    super.key,
    required this.campaign,
    required this.onTap,
  });

  final CampaignRecord campaign;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = isDark ? const Color(0xFF111820) : Colors.white;
    final panel = isDark ? const Color(0xFF202830) : const Color(0xFFF8FAFC);
    final border = isDark
        ? const Color(0xFF2C3845)
        : Colors.black.withValues(alpha: 0.07);
    final primary = isDark ? const Color(0xFFF7F7FA) : const Color(0xFF171717);
    final secondary = isDark ? const Color(0xFFC3CAD6) : Colors.black54;
    final muted = isDark ? const Color(0xFF8EA0B8) : Colors.black45;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: _statusColor(campaign.status),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                _StatusPill(status: campaign.status),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${_typeText(campaign)} · ${campaign.typeLabel}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: muted,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Updated ${_relativeUpdatedAt(campaign.updatedAt)}',
                  style: TextStyle(
                    color: muted,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              campaign.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: primary,
                fontSize: 27,
                height: 1.18,
                fontWeight: FontWeight.w800,
                fontFamily: 'Georgia',
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _cleanText(campaign.description),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: secondary,
                fontSize: 17,
                height: 1.55,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
              decoration: BoxDecoration(
                color: panel,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: border),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _MetricText(
                          label: 'Deliverables',
                          value: _deliverablesSummary(campaign),
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: _MetricText(
                          label: 'Match score',
                          value: _matchScoreText(campaign),
                          valueColor: const Color(0xFF8CF0C5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _MetricText(
                          label: 'Creators',
                          value:
                              '${campaign.maxCreators} creator${campaign.maxCreators == 1 ? '' : 's'}',
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: _MetricText(
                          label: 'Budget',
                          value: campaign.budgetLabel,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Divider(color: border, height: 1),
            const SizedBox(height: 18),
            Row(
              children: [
                _FooterBadge(
                  label: campaign.product == null
                      ? 'Max ${campaign.maxCreators} applicants'
                      : 'Includes product pack',
                  isDark: isDark,
                ),
                const Spacer(),
                Text(
                  'Open preview',
                  style: TextStyle(
                    color: primary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right_rounded, color: primary, size: 24),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricText extends StatelessWidget {
  const _MetricText({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: isDark ? const Color(0xFF72849D) : Colors.black45,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color:
                valueColor ??
                (isDark ? const Color(0xFFF3F6FA) : const Color(0xFF222222)),
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: status.toUpperCase() == 'DRAFT'
              ? const Color(0xFFCBD5E1)
              : const Color(0xFFE8FFF6),
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.8,
        ),
      ),
    );
  }
}

class _FooterBadge extends StatelessWidget {
  const _FooterBadge({required this.label, required this.isDark});

  final String label;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 220),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.11)
            : Colors.black.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: isDark ? const Color(0xFFD5DCE6) : Colors.black87,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

Color _statusColor(String status) {
  switch (status.toUpperCase()) {
    case 'OPEN':
    case 'LIVE':
      return const Color(0xFF20D6A3);
    case 'DRAFT':
      return const Color(0xFF7B8794);
    case 'ARCHIVED':
    case 'PAUSED':
    case 'CLOSED':
    case 'COMPLETED':
      return const Color(0xFF6FA7FF);
    default:
      return const Color(0xFF66A6FF);
  }
}

String _typeText(CampaignRecord campaign) {
  if (!campaign.isPublic) return 'Private';
  return campaign.type == 'OPEN_CALL' ? 'Open call' : 'Open call';
}

String _deliverablesSummary(CampaignRecord campaign) {
  final deliverables = campaign.deliverables;
  final parts = <String>[];
  if (deliverables.reels > 0) {
    parts.add(
      '${deliverables.reels} reel${deliverables.reels == 1 ? '' : 's'}',
    );
  }
  if (deliverables.stories > 0) {
    parts.add(
      '${deliverables.stories} stor${deliverables.stories == 1 ? 'y' : 'ies'}',
    );
  }
  if (deliverables.posts > 0) {
    parts.add(
      '${deliverables.posts} post${deliverables.posts == 1 ? '' : 's'}',
    );
  }
  if (deliverables.videos > 0) {
    parts.add(
      '${deliverables.videos} video${deliverables.videos == 1 ? '' : 's'}',
    );
  }
  return parts.isEmpty ? 'Custom deliverables' : parts.join(' • ');
}

String _matchScoreText(CampaignRecord campaign) {
  if (campaign.matchScore <= 0) return '-';
  return '${campaign.matchScore}/100 fit';
}

String _relativeUpdatedAt(DateTime? updatedAt) {
  if (updatedAt == null) return 'recently';
  final diff = DateTime.now().difference(updatedAt);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 30) return '${diff.inDays}d ago';
  if (diff.inDays < 365) return '${(diff.inDays / 30).floor()}mo ago';
  return '${(diff.inDays / 365).floor()}y ago';
}

String _cleanText(String value) {
  final cleaned = value
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return cleaned;
}
