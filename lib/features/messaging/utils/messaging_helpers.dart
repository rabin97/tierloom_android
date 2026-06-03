import '../data/messaging_models.dart';

/// Formats a timestamp for display in the conversation list or chat header.
String messagingRelativeTime(DateTime value) {
  final now = DateTime.now();
  final diff = now.difference(value);

  if (diff.inSeconds < 60) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';

  final today = DateTime(now.year, now.month, now.day);
  final msgDay = DateTime(value.year, value.month, value.day);
  final dayDiff = today.difference(msgDay).inDays;

  if (dayDiff == 1) return 'Yesterday';
  if (dayDiff < 7) return _weekdayName(value.weekday);

  // Same year: show "Jun 3"
  if (value.year == now.year) {
    return '${_monthName(value.month)} ${value.day}';
  }

  // Different year: show "Jun 3, 2025"
  return '${_monthName(value.month)} ${value.day}, ${value.year}';
}

/// Full time string for message timestamps inside the chat (e.g. "2:35 PM").
String messagingTimeLabel(DateTime value) {
  final hour = value.hour;
  final minute = value.minute.toString().padLeft(2, '0');
  final period = hour < 12 ? 'AM' : 'PM';
  final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
  return '$displayHour:$minute $period';
}

/// Groups a flat list of messages by date for section headers.
/// Returns a list of either [String] (date header) or [ChatMessage].
List<Object> groupMessagesByDate(List<ChatMessage> messages) {
  if (messages.isEmpty) return const [];

  final result = <Object>[];
  String? lastBucket;

  // Messages come newest-first from the API; display oldest-first in the chat.
  final ordered = messages.reversed.toList();

  for (final message in ordered) {
    final bucket = _dateBucket(message.createdAt);
    if (bucket != lastBucket) {
      result.add(bucket); // date header
      lastBucket = bucket;
    }
    result.add(message);
  }

  return result;
}

/// Returns a short preview string suitable for the conversation list.
String messagePreview(ChatMessage? message, {required bool isMe}) {
  if (message == null) return 'No messages yet';

  final prefix = isMe ? 'You: ' : '';
  switch (message.messageKind) {
    case MessageKind.offerCard:
      return '${prefix}Sent an offer';
    case MessageKind.deliveryCard:
      return '${prefix}Submitted deliverable';
    case MessageKind.text:
    case MessageKind.unknown:
      final content = message.content.trim();
      if (content.isEmpty) {
        return message.hasMedia ? '${prefix}Sent an attachment' : '…';
      }
      return '$prefix$content';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Private helpers
// ─────────────────────────────────────────────────────────────────────────────

String _dateBucket(DateTime value) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final msgDay = DateTime(value.year, value.month, value.day);
  final dayDiff = today.difference(msgDay).inDays;

  if (dayDiff == 0) return 'Today';
  if (dayDiff == 1) return 'Yesterday';
  if (dayDiff < 7) return _weekdayName(value.weekday);
  if (value.year == now.year) {
    return '${_monthName(value.month)} ${value.day}';
  }
  return '${_monthName(value.month)} ${value.day}, ${value.year}';
}

String _weekdayName(int weekday) {
  const names = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  return names[(weekday - 1).clamp(0, 6)];
}

String _monthName(int month) {
  const names = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return names[(month - 1).clamp(0, 11)];
}
