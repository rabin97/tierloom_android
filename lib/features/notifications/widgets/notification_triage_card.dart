import 'package:flutter/material.dart';

import '../data/notification_models.dart';
import '../utils/notification_colors.dart';
import 'notification_surface.dart';

enum NotificationFilter { all, unread, action, locked }

class NotificationTriageCard extends StatelessWidget {
  const NotificationTriageCard({
    super.key,
    required this.colors,
    required this.data,
    required this.activeFilter,
    required this.isMarkingAllRead,
    required this.onFilterChanged,
    required this.onMarkAllRead,
  });

  final NotificationColors colors;
  final NotificationPageData data;
  final NotificationFilter activeFilter;
  final bool isMarkingAllRead;
  final ValueChanged<NotificationFilter> onFilterChanged;
  final VoidCallback onMarkAllRead;

  @override
  Widget build(BuildContext context) {
    final filters = [
      _FilterMeta(NotificationFilter.all, 'All', data.items.length),
      _FilterMeta(NotificationFilter.unread, 'Unread', data.unreadCount),
      _FilterMeta(NotificationFilter.action, 'Action', data.actionCount),
      if (data.lockedCount > 0)
        _FilterMeta(NotificationFilter.locked, 'Premium', data.lockedCount),
    ];

    return NotificationSurface(
      colors: colors,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'TRIAGE',
                          style: TextStyle(
                            color: colors.faint,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2.4,
                          ),
                        ),
                        const SizedBox(width: 10),
                        _LivePill(colors: colors),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${data.unreadCount} unread',
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: data.unreadCount == 0 || isMarkingAllRead
                    ? null
                    : onMarkAllRead,
                icon: Icon(
                  isMarkingAllRead
                      ? Icons.hourglass_empty_rounded
                      : Icons.done_all_rounded,
                  size: 18,
                ),
                label: const Text('Read all'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.text,
                  side: BorderSide(color: colors.border),
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: filters
                .map(
                  (filter) => _FilterChip(
                    colors: colors,
                    filter: filter,
                    selected: activeFilter == filter.value,
                    onTap: () => onFilterChanged(filter.value),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Private sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _FilterMeta {
  const _FilterMeta(this.value, this.label, this.count);

  final NotificationFilter value;
  final String label;
  final int count;
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.colors,
    required this.filter,
    required this.selected,
    required this.onTap,
  });

  final NotificationColors colors;
  final _FilterMeta filter;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isPremium = filter.value == NotificationFilter.locked;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        decoration: BoxDecoration(
          color: selected
              ? (isPremium ? colors.gold : colors.primary)
              : colors.card,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? (isPremium ? colors.gold : colors.primary)
                : colors.border,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isPremium) ...[
              Icon(
                Icons.lock_outline_rounded,
                size: 16,
                color: selected ? Colors.white : colors.gold,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              filter.label,
              style: TextStyle(
                color: selected ? Colors.white : colors.textSecondary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LivePill extends StatelessWidget {
  const _LivePill({required this.colors});

  final NotificationColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: colors.green.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.green.withValues(alpha: 0.42)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Text(
        'Live',
        style: TextStyle(
          color: colors.green,
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
