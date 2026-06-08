import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../auth/data/auth_session_store.dart';
import '../../discover/utils/discover_colors.dart';
import '../../discover/widgets/discover_avatar.dart';
import '../data/notification_api_service.dart';
import '../data/notification_models.dart';

enum NotificationFilter { all, unread, action, locked }

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, NotificationRepository? repository})
    : _repository = repository;

  final NotificationRepository? _repository;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationRepository _repository;
  late final bool _ownsRepository;

  NotificationPageData? _data;
  NotificationFilter _activeFilter = NotificationFilter.all;
  bool _isLoading = true;
  bool _isMarkingAllRead = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repository = widget._repository ?? NotificationApiService();
    _ownsRepository = widget._repository == null;
    _loadNotifications();
    unawaited(_repository.markAllSeen());
  }

  @override
  void dispose() {
    if (_ownsRepository) _repository.close();
    super.dispose();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await _repository.fetchNotifications();
      if (!mounted) return;
      setState(() => _data = data);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _notificationErrorMessage(error));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _markAllRead() async {
    final data = _data;
    if (data == null || data.unreadCount == 0 || _isMarkingAllRead) return;

    setState(() {
      _isMarkingAllRead = true;
      _data = NotificationPageData(
        items: data.items
            .map(
              (item) => item.isRead
                  ? item
                  : item.copyWith(isRead: true, readAt: DateTime.now()),
            )
            .toList(growable: false),
      );
    });

    try {
      await _repository.markAllRead();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _data = data;
        _error = _notificationErrorMessage(error);
      });
    } finally {
      if (mounted) setState(() => _isMarkingAllRead = false);
    }
  }

  Future<void> _markRead(TierloomNotification item) async {
    if (item.isRead) return;
    final data = _data;
    if (data == null) return;

    setState(() {
      _data = NotificationPageData(
        items: data.items
            .map(
              (candidate) => candidate.id == item.id
                  ? candidate.copyWith(isRead: true, readAt: DateTime.now())
                  : candidate,
            )
            .toList(growable: false),
      );
    });

    try {
      await _repository.markRead(item.id);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _data = data;
        _error = _notificationErrorMessage(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = _NotificationColors.of(context);
    final data = _data ?? const NotificationPageData(items: []);
    final visibleItems = _filteredItems(data.items);
    final groups = _groupItems(visibleItems);

    return Material(
      color: colors.background,
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _loadNotifications,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: _NotificationsTopBar(
                  colors: colors,
                  title: 'Notifications',
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(0, 8, 0, 0),
                sliver: SliverToBoxAdapter(
                  child: _TriageCard(
                    colors: colors,
                    data: data,
                    activeFilter: _activeFilter,
                    isMarkingAllRead: _isMarkingAllRead,
                    onFilterChanged: (filter) =>
                        setState(() => _activeFilter = filter),
                    onMarkAllRead: _markAllRead,
                  ),
                ),
              ),
              if (_isLoading)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(0, 10, 0, 20),
                  sliver: SliverList.builder(
                    itemCount: 3,
                    itemBuilder: (_, index) =>
                        _NotificationSkeleton(colors: colors),
                  ),
                )
              else if (_error != null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _NotificationState(
                    colors: colors,
                    title: 'We could not open notifications.',
                    body: _error!,
                    actionLabel: 'Try again',
                    onAction: _loadNotifications,
                  ),
                )
              else if (visibleItems.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _NotificationState(
                    colors: colors,
                    title: 'No notifications here.',
                    body:
                        'New alerts, campaign updates, and system messages will appear here.',
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(0, 10, 0, 28),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, groupIndex) {
                      final group = groups[groupIndex];
                      return _NotificationGroupCard(
                        colors: colors,
                        label: group.label,
                        items: group.items,
                        onMarkRead: _markRead,
                      );
                    }, childCount: groups.length),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<TierloomNotification> _filteredItems(List<TierloomNotification> items) {
    return items
        .where((item) {
          return switch (_activeFilter) {
            NotificationFilter.unread => !item.isRead,
            NotificationFilter.action => item.actionUrl != null && !item.locked,
            NotificationFilter.locked => item.locked,
            NotificationFilter.all => true,
          };
        })
        .toList(growable: false);
  }

  List<_NotificationGroup> _groupItems(List<TierloomNotification> items) {
    final groups = <_NotificationGroup>[];
    for (final item in items) {
      final label = notificationDateBucket(item.createdAt);
      if (groups.isEmpty || groups.last.label != label) {
        groups.add(_NotificationGroup(label, [item]));
      } else {
        groups.last.items.add(item);
      }
    }
    return groups;
  }
}

class _NotificationGroup {
  _NotificationGroup(this.label, this.items);

  final String label;
  final List<TierloomNotification> items;
}

class _NotificationsTopBar extends StatelessWidget {
  const _NotificationsTopBar({required this.colors, required this.title});

  final _NotificationColors colors;
  final String title;

  @override
  Widget build(BuildContext context) {
    final user = authSessionStore.user;
    final displayName = user?.displayName.isNotEmpty == true
        ? user!.displayName
        : 'Tierloom';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.chrome,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 7, 16, 8),
        child: SizedBox(
          height: 44,
          child: Row(
            children: [
              Tooltip(
                message: 'Open user menu',
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Scaffold.maybeOf(context)?.openDrawer(),
                  child: DiscoverAvatar(
                    name: displayName,
                    imageUrl: user?.avatarUrl,
                    size: 36,
                    colors: DiscoverColors.of(context),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleLarge.copyWith(
                    color: colors.text,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TriageCard extends StatelessWidget {
  const _TriageCard({
    required this.colors,
    required this.data,
    required this.activeFilter,
    required this.isMarkingAllRead,
    required this.onFilterChanged,
    required this.onMarkAllRead,
  });

  final _NotificationColors colors;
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

    return _Surface(
      colors: colors,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'TRIAGE',
                style: TextStyle(
                  color: colors.faint,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(width: 8),
              _LivePill(colors: colors),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: data.unreadCount == 0 || isMarkingAllRead
                    ? null
                    : onMarkAllRead,
                icon: Icon(
                  isMarkingAllRead
                      ? Icons.hourglass_empty_rounded
                      : Icons.done_all_rounded,
                  size: 16,
                ),
                label: const Text('Read all'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.text,
                  side: BorderSide(color: colors.border),
                  shape: const StadiumBorder(),
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                '${data.unreadCount} unread',
                style: TextStyle(
                  color: colors.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final filter in filters) ...[
                        _FilterChip(
                          colors: colors,
                          filter: filter,
                          selected: activeFilter == filter.value,
                          onTap: () => onFilterChanged(filter.value),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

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

  final _NotificationColors colors;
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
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
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationGroupCard extends StatelessWidget {
  const _NotificationGroupCard({
    required this.colors,
    required this.label,
    required this.items,
    required this.onMarkRead,
  });

  final _NotificationColors colors;
  final String label;
  final List<TierloomNotification> items;
  final ValueChanged<TierloomNotification> onMarkRead;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _Surface(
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
              _NotificationRow(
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

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({
    required this.colors,
    required this.item,
    required this.onTap,
  });

  final _NotificationColors colors;
  final TierloomNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = _ToneStyle.from(colors, item.tone);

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

class _KindPill extends StatelessWidget {
  const _KindPill({required this.label, required this.style});

  final String label;
  final _ToneStyle style;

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

  final _NotificationColors colors;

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

  final _ToneStyle style;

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

  final _NotificationColors colors;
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

class _NotificationState extends StatelessWidget {
  const _NotificationState({
    required this.colors,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  final _NotificationColors colors;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: _Surface(
          colors: colors,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.notifications_none_rounded, color: colors.primary),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: colors.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                body,
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.textSecondary, height: 1.45),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 18),
                FilledButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationSkeleton extends StatelessWidget {
  const _NotificationSkeleton({required this.colors});

  final _NotificationColors colors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: _Surface(
        colors: colors,
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: colors.searchFill,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(width: 140, height: 10, color: colors.searchFill),
                  const SizedBox(height: 9),
                  Container(
                    width: double.infinity,
                    height: 12,
                    color: colors.searchFill,
                  ),
                  const SizedBox(height: 7),
                  Container(width: 190, height: 10, color: colors.searchFill),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Surface extends StatelessWidget {
  const _Surface({required this.colors, required this.child, this.padding});

  final _NotificationColors colors;
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
        boxShadow: [
          BoxShadow(
            color: colors.shadow,
            blurRadius: 42,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      padding: padding ?? const EdgeInsets.all(12),
      child: child,
    );
  }
}

class _LivePill extends StatelessWidget {
  const _LivePill({required this.colors});

  final _NotificationColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: colors.green.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.green.withValues(alpha: 0.42)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: Text(
        'Live',
        style: TextStyle(
          color: colors.green,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _ToneStyle {
  const _ToneStyle({
    required this.icon,
    required this.iconBg,
    required this.badgeBg,
    required this.badgeBorder,
    required this.accent,
    required this.unreadFill,
  });

  final Color icon;
  final Color iconBg;
  final Color badgeBg;
  final Color badgeBorder;
  final Color accent;
  final Color unreadFill;

  factory _ToneStyle.from(_NotificationColors colors, NotificationTone tone) {
    return switch (tone) {
      NotificationTone.amber => _tone(colors, const Color(0xFFD97706)),
      NotificationTone.emerald => _tone(colors, const Color(0xFF059669)),
      NotificationTone.violet => _tone(colors, const Color(0xFF7C3AED)),
      NotificationTone.rose => _tone(colors, const Color(0xFFE11D48)),
      NotificationTone.gold => _tone(colors, colors.gold),
      NotificationTone.cyan => _tone(colors, colors.primary),
    };
  }

  static _ToneStyle _tone(_NotificationColors colors, Color accent) {
    return _ToneStyle(
      icon: accent,
      iconBg: accent.withValues(alpha: colors.isDark ? 0.16 : 0.12),
      badgeBg: accent.withValues(alpha: colors.isDark ? 0.13 : 0.08),
      badgeBorder: accent.withValues(alpha: colors.isDark ? 0.28 : 0.25),
      accent: accent,
      unreadFill: accent.withValues(alpha: colors.isDark ? 0.06 : 0.055),
    );
  }
}

class _NotificationColors {
  const _NotificationColors({
    required this.background,
    required this.chrome,
    required this.card,
    required this.searchFill,
    required this.border,
    required this.text,
    required this.textSecondary,
    required this.muted,
    required this.faint,
    required this.primary,
    required this.gold,
    required this.green,
    required this.shadow,
    required this.isDark,
  });

  final Color background;
  final Color chrome;
  final Color card;
  final Color searchFill;
  final Color border;
  final Color text;
  final Color textSecondary;
  final Color muted;
  final Color faint;
  final Color primary;
  final Color gold;
  final Color green;
  final Color shadow;
  final bool isDark;

  static _NotificationColors of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return const _NotificationColors(
        background: Color(0xFF071320),
        chrome: Color(0xFF081321),
        card: Color(0xFF0F1A2E),
        searchFill: Color(0xFF172235),
        border: Color(0x1FFFFFFF),
        text: Color(0xFFFFFFFF),
        textSecondary: Color(0xFFCBD5E1),
        muted: Color(0xFF94A3B8),
        faint: Color(0xFF64748B),
        primary: Color(0xFF22D3EE),
        gold: Color(0xFFF59E0B),
        green: Color(0xFF34D399),
        shadow: Color(0x66000000),
        isDark: true,
      );
    }

    return const _NotificationColors(
      background: Color(0xFFF3F4F6),
      chrome: Color(0xFFFFFFFF),
      card: Color(0xFFFFFFFF),
      searchFill: Color(0xFFF1F5F9),
      border: Color(0xFFE2E8F0),
      text: Color(0xFF0F172A),
      textSecondary: Color(0xFF475569),
      muted: Color(0xFF64748B),
      faint: Color(0xFF718096),
      primary: Color(0xFF0EA5E9),
      gold: Color(0xFFF59E0B),
      green: Color(0xFF10B981),
      shadow: Color(0x14020A17),
      isDark: false,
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

String _notificationErrorMessage(Object error) {
  if (error is ApiException) return error.message;
  if (error is TimeoutException) return 'The server took too long to respond.';
  return 'We could not open notifications right now.';
}
