import 'package:flutter/material.dart';

import '../data/notification_models.dart';
import '../utils/notification_colors.dart';
import 'notification_surface.dart';

class NotificationGroupCard extends StatelessWidget {
  const NotificationGroupCard({
    super.key,
    required this.colors,
    required this.label,
    required this.items,
    required this.onMarkRead,
  });

  final NotificationColors colors;
  final String label;
  final List<TierloomNotification> items;
  final ValueChanged<TierloomNotification> onMarkRead;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: NotificationSurface(
        colors: colors,
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              child: Text(
                label,
                style: TextStyle(
                  color: colors.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Divider(height: 1, color: colors.border),
            for (final item in items)
              NotificationRow(
                colors: colors,
                item: item,
                onTap: () => onMarkRead(item),
              ),
          ],
        ),
      ),
    );
  }
}

class NotificationRow extends StatelessWidget {
  const NotificationRow({
    super.key,
    required this.colors,
    required this.item,
    required this.onTap,
  });

  final NotificationColors colors;
  final TierloomNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = ToneStyle.from(colors, item.tone);

    return InkWell(
      onTap: item.locked ? null : onTap,
      child: Container(
        decoration: BoxDecoration(
          color: item.isRead ? Colors.transparent : style.unreadFill,
          border: Border(left: BorderSide(color: style.accent, width: 2)),
        ),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: style.iconBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _notificationIcon(item),
                    color: style.icon,
                    size: 20,
                  ),
                ),
                if (item.locked)
                  const Positioned(
                    right: -4,
                    bottom: -4,
                    child: CircleAvatar(
                      radius: 9,
                      backgroundColor: Color(0xFFF59E0B),
                      child: Icon(
                        Icons.lock_rounded,
                        size: 11,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _KindPill(label: item.kindLabel, style: style),
                      if (item.locked)
                        _PremiumPill(colors: colors)
                      else if (!item.isRead)
                        _UnreadLabel(style: style),
                      _TimeLabel(colors: colors, item: item),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.text,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (item.body != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.body!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 13,
                        height: 1.25,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                  if (item.locked) ...[
                    const SizedBox(height: 14),
                    Container(
                      decoration: BoxDecoration(
                        color: colors.gold,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      child: const Text(
                        'Unlock with Premium',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Private sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _KindPill extends StatelessWidget {
  const _KindPill({required this.label, required this.style});

  final String label;
  final ToneStyle style;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: style.badgeBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: style.badgeBorder),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: style.icon,
          fontSize: 9,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.4,
        ),
      ),
    );
  }
}

class _PremiumPill extends StatelessWidget {
  const _PremiumPill({required this.colors});

  final NotificationColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: colors.gold,
        borderRadius: BorderRadius.circular(999),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      child: const Text(
        'PREMIUM',
        style: TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w900,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class _UnreadLabel extends StatelessWidget {
  const _UnreadLabel({required this.style});

  final ToneStyle style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(radius: 3.5, backgroundColor: style.accent),
        const SizedBox(width: 5),
        const Text(
          'Unread',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}

class _TimeLabel extends StatelessWidget {
  const _TimeLabel({required this.colors, required this.item});

  final NotificationColors colors;
  final TierloomNotification item;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.schedule_rounded, color: colors.faint, size: 14),
        const SizedBox(width: 4),
        Text(
          notificationRelativeTime(item.createdAt),
          style: TextStyle(color: colors.faint, fontSize: 11),
        ),
      ],
    );
  }
}

IconData _notificationIcon(TierloomNotification item) {
  if (item.locked) return Icons.lock_outline_rounded;
  return switch (item.type) {
    'CAMPAIGN_INVITE' => Icons.campaign_outlined,
    'APPLICATION_UPDATE' => Icons.auto_awesome_rounded,
    'NEW_MESSAGE' || 'MENTION' => Icons.chat_bubble_outline_rounded,
    'DEAL_UPDATE' => Icons.business_center_outlined,
    'PAYMENT_UPDATE' => Icons.account_balance_wallet_outlined,
    'CONTRACT_SIGNED' || 'CONTENT_APPROVED' => Icons.verified_outlined,
    'REVIEW_RECEIVED' => Icons.star_border_rounded,
    'ENDORSEMENT_RECEIVED' => Icons.thumb_up_alt_outlined,
    'BADGE_EARNED' => Icons.workspace_premium_outlined,
    'TIER_UPGRADED' => Icons.bolt_rounded,
    'ENGAGEMENT' => Icons.favorite_border_rounded,
    'MILESTONE' => Icons.emoji_events_outlined,
    'PROFILE_VIEW' => Icons.visibility_outlined,
    'MEDIA_KIT_VIEWED' => Icons.download_outlined,
    'INTENT_SIGNAL' => Icons.trending_up_rounded,
    'SEARCH_INSIGHT' => Icons.search_rounded,
    _ => Icons.notifications_none_rounded,
  };
}
