class NotificationPageData {
  const NotificationPageData({required this.items});

  final List<TierloomNotification> items;

  int get unreadCount => items.where((item) => !item.isRead).length;

  int get actionCount =>
      items.where((item) => item.actionUrl != null && !item.locked).length;

  int get lockedCount => items.where((item) => item.locked).length;

  List<NotificationFeedBreakdown> get feedBreakdown {
    final counts = <String, int>{};
    for (final item in items) {
      final label = item.locked ? 'Premium' : item.kindLabel;
      counts[label] = (counts[label] ?? 0) + 1;
    }
    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries
        .take(4)
        .map((entry) => NotificationFeedBreakdown(entry.key, entry.value))
        .toList(growable: false);
  }
}

class NotificationFeedBreakdown {
  const NotificationFeedBreakdown(this.label, this.count);

  final String label;
  final int count;
}

class TierloomNotification {
  const TierloomNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.actionUrl,
    required this.isRead,
    required this.readAt,
    required this.createdAt,
    required this.requiredTier,
    required this.locked,
  });

  final String id;
  final String type;
  final String title;
  final String? body;
  final String? actionUrl;
  final bool isRead;
  final DateTime? readAt;
  final DateTime createdAt;
  final String requiredTier;
  final bool locked;

  String get kindLabel => notificationKindLabel(type, locked: locked);

  NotificationTone get tone => notificationTone(type, locked: locked);

  TierloomNotification copyWith({bool? isRead, DateTime? readAt}) {
    return TierloomNotification(
      id: id,
      type: type,
      title: title,
      body: body,
      actionUrl: actionUrl,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt,
      requiredTier: requiredTier,
      locked: locked,
    );
  }

  factory TierloomNotification.fromJson(Map<String, dynamic> json) {
    return TierloomNotification(
      id: _string(json['id']) ?? '',
      type: _string(json['type']) ?? 'SYSTEM_ALERT',
      title: _string(json['title']) ?? 'Notification',
      body: _string(json['body']),
      actionUrl: _string(json['actionUrl']),
      isRead: _bool(json['isRead']),
      readAt: _date(json['readAt']),
      createdAt: _date(json['createdAt']) ?? DateTime.now(),
      requiredTier: _string(json['requiredTier']) ?? 'FREE',
      locked: _bool(json['locked']),
    );
  }
}

enum NotificationTone { cyan, amber, emerald, violet, rose, gold }

String notificationKindLabel(String type, {bool locked = false}) {
  if (locked) {
    return switch (type) {
      'PROFILE_VIEW' => 'Profile View',
      'MEDIA_KIT_VIEWED' => 'Media Kit',
      'INTENT_SIGNAL' => 'Intent Signal',
      'SEARCH_INSIGHT' => 'Search Insight',
      _ => 'Premium',
    };
  }

  return switch (type) {
    'CAMPAIGN_INVITE' => 'Campaign',
    'APPLICATION_UPDATE' => 'Application',
    'NEW_MESSAGE' => 'Message',
    'DEAL_UPDATE' => 'Deal',
    'PAYMENT_UPDATE' => 'Payment',
    'CONTRACT_SIGNED' => 'Contract',
    'SYSTEM_ALERT' => 'System',
    'REVIEW_RECEIVED' => 'Review',
    'ENDORSEMENT_RECEIVED' => 'Endorsement',
    'BADGE_EARNED' => 'Badge',
    'TIER_UPGRADED' => 'Plan',
    'ENGAGEMENT' => 'Engagement',
    'MENTION' => 'Mention',
    'MILESTONE' => 'Milestone',
    'PROFILE_VIEW' => 'Profile View',
    'MEDIA_KIT_VIEWED' => 'Media Kit',
    'INTENT_SIGNAL' => 'Intent Signal',
    'SEARCH_INSIGHT' => 'Search Insight',
    'CONTENT_APPROVED' => 'Content',
    _ => 'Alert',
  };
}

NotificationTone notificationTone(String type, {bool locked = false}) {
  if (locked) return NotificationTone.gold;
  return switch (type) {
    'CAMPAIGN_INVITE' || 'MENTION' || 'SEARCH_INSIGHT' => NotificationTone.rose,
    'APPLICATION_UPDATE' ||
    'CONTRACT_SIGNED' ||
    'ENDORSEMENT_RECEIVED' ||
    'MILESTONE' ||
    'CONTENT_APPROVED' => NotificationTone.emerald,
    'DEAL_UPDATE' ||
    'SYSTEM_ALERT' ||
    'REVIEW_RECEIVED' ||
    'INTENT_SIGNAL' => NotificationTone.amber,
    'PAYMENT_UPDATE' ||
    'BADGE_EARNED' ||
    'TIER_UPGRADED' ||
    'MEDIA_KIT_VIEWED' => NotificationTone.violet,
    _ => NotificationTone.cyan,
  };
}

String notificationDateBucket(DateTime value) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final date = DateTime(value.year, value.month, value.day);
  final diff = today.difference(date).inDays;
  if (diff <= 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (diff < 7) return 'Earlier this week';
  return 'Earlier';
}

String notificationRelativeTime(DateTime value) {
  final diff = DateTime.now().difference(value);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays == 1) return 'Yesterday';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return '${_monthName(value.month)} ${value.day}';
}

String? _string(Object? value) {
  if (value is String && value.trim().isNotEmpty) return value.trim();
  if (value is num && value.isFinite) return value.toString();
  return null;
}

bool _bool(Object? value) {
  if (value is bool) return value;
  if (value is String) return value.toLowerCase() == 'true';
  return false;
}

DateTime? _date(Object? value) {
  if (value is DateTime) return value;
  if (value is String && value.trim().isNotEmpty) {
    return DateTime.tryParse(value)?.toLocal();
  }
  return null;
}

String _monthName(int month) {
  const names = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return names[(month - 1).clamp(0, 11)];
}
