// ignore_for_file: avoid_positional_boolean_parameters

// ─────────────────────────────────────────────────────────────────────────────
// Tierloom Messaging — Data Models
// Maps the shape returned by:
//   GET  /api/v1/conversations
//   GET  /api/v1/conversations/:id/messages
// ─────────────────────────────────────────────────────────────────────────────

// ── Role-specific profile snapshots ─────────────────────────────────────────

class CreatorProfileSnap {
  const CreatorProfileSnap({
    this.tagline,
    this.careerTier,
    this.city,
    this.country,
  });

  final String? tagline;
  final String? careerTier;
  final String? city;
  final String? country;

  factory CreatorProfileSnap.fromJson(Map<String, dynamic> json) =>
      CreatorProfileSnap(
        tagline: _str(json['tagline']),
        careerTier: _str(json['careerTier']),
        city: _str(json['city']),
        country: _str(json['country']),
      );
}

class BrandProfileSnap {
  const BrandProfileSnap({this.companyName, this.tagline});

  final String? companyName;
  final String? tagline;

  factory BrandProfileSnap.fromJson(Map<String, dynamic> json) =>
      BrandProfileSnap(
        companyName: _str(json['companyName']),
        tagline: _str(json['tagline']),
      );
}

class AgencyProfileSnap {
  const AgencyProfileSnap({this.agencyName, this.tagline});

  final String? agencyName;
  final String? tagline;

  factory AgencyProfileSnap.fromJson(Map<String, dynamic> json) =>
      AgencyProfileSnap(
        agencyName: _str(json['agencyName']),
        tagline: _str(json['tagline']),
      );
}

// ── User embedded in conversation participants ───────────────────────────────

class ConversationUser {
  const ConversationUser({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.username,
    required this.systemRole,
    required this.createdAt,
    this.avatarUrl,
    this.creatorProfile,
    this.brandProfile,
    this.agencyProfile,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String username;
  final String systemRole;
  final DateTime createdAt;
  final String? avatarUrl;
  final CreatorProfileSnap? creatorProfile;
  final BrandProfileSnap? brandProfile;
  final AgencyProfileSnap? agencyProfile;

  String get displayName {
    final full = '$firstName $lastName'.trim();
    if (full.isNotEmpty) return full;
    return username;
  }

  String get roleLabel {
    switch (systemRole.toUpperCase()) {
      case 'BRAND':
        return 'Brand';
      case 'AGENCY':
        return 'Agency';
      case 'ADMIN':
        return 'Admin';
      default:
        return 'Creator';
    }
  }

  String get tagline {
    if (brandProfile?.companyName != null) return brandProfile!.companyName!;
    if (agencyProfile?.agencyName != null) return agencyProfile!.agencyName!;
    if (creatorProfile?.tagline != null) return creatorProfile!.tagline!;
    return roleLabel;
  }

  bool get isBrand => systemRole.toUpperCase() == 'BRAND';
  bool get isAgency => systemRole.toUpperCase() == 'AGENCY';
  bool get isCreator => systemRole.toUpperCase() == 'CREATOR';

  factory ConversationUser.fromJson(Map<String, dynamic> json) {
    final creatorProfileJson = json['creatorProfile'];
    final brandProfileJson = json['brandProfile'];
    final agencyProfileJson = json['agencyProfile'];

    return ConversationUser(
      id: _required(json, 'id'),
      firstName: _str(json['firstName']) ?? '',
      lastName: _str(json['lastName']) ?? '',
      username: _str(json['username']) ?? '',
      systemRole: _str(json['systemRole']) ?? 'CREATOR',
      createdAt: _date(json['createdAt']) ?? DateTime.now(),
      avatarUrl: _str(json['avatarUrl']),
      creatorProfile: creatorProfileJson is Map<String, dynamic>
          ? CreatorProfileSnap.fromJson(creatorProfileJson)
          : null,
      brandProfile: brandProfileJson is Map<String, dynamic>
          ? BrandProfileSnap.fromJson(brandProfileJson)
          : null,
      agencyProfile: agencyProfileJson is Map<String, dynamic>
          ? AgencyProfileSnap.fromJson(agencyProfileJson)
          : null,
    );
  }
}

// ── Conversation participant record ──────────────────────────────────────────

class ConversationParticipant {
  const ConversationParticipant({
    required this.userId,
    required this.user,
    required this.isArchived,
    required this.isMuted,
    this.lastReadAt,
  });

  final String userId;
  final ConversationUser user;
  final bool isArchived;
  final bool isMuted;
  final DateTime? lastReadAt;

  factory ConversationParticipant.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'];
    return ConversationParticipant(
      userId: _str(json['userId']) ?? '',
      user: userJson is Map<String, dynamic>
          ? ConversationUser.fromJson(userJson)
          : ConversationUser(
              id: '',
              firstName: 'Unknown',
              lastName: '',
              username: 'unknown',
              systemRole: 'CREATOR',
              createdAt: DateTime.now(),
            ),
      isArchived: _bool(json['isArchived']),
      isMuted: _bool(json['isMuted']),
      lastReadAt: _date(json['lastReadAt']),
    );
  }
}

// ── Offer snapshot for offer / delivery card messages ────────────────────────

class OfferSnapshot {
  const OfferSnapshot({
    required this.id,
    required this.status,
    required this.finalAmount,
    required this.currency,
    required this.description,
  });

  final String id;
  final String status;
  final double finalAmount;
  final String currency;
  final String description;

  String get formattedAmount {
    final symbol = _currencySymbol(currency);
    return '$symbol${finalAmount.toStringAsFixed(2)}';
  }

  factory OfferSnapshot.fromJson(Map<String, dynamic> json) => OfferSnapshot(
    id: _str(json['id']) ?? '',
    status: _str(json['status']) ?? 'PENDING',
    finalAmount: _double(json['finalAmount']),
    currency: _str(json['currency']) ?? 'USD',
    description: _str(json['description']) ?? '',
  );
}

// ── Sender summary embedded in every message ─────────────────────────────────

class MessageSender {
  const MessageSender({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.username,
    this.avatarUrl,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String username;
  final String? avatarUrl;

  String get displayName {
    final full = '$firstName $lastName'.trim();
    return full.isNotEmpty ? full : username;
  }

  factory MessageSender.fromJson(Map<String, dynamic> json) => MessageSender(
    id: _str(json['id']) ?? '',
    firstName: _str(json['firstName']) ?? '',
    lastName: _str(json['lastName']) ?? '',
    username: _str(json['username']) ?? '',
    avatarUrl: _str(json['avatarUrl']),
  );
}

// ── Message delivery/read status ─────────────────────────────────────────────

enum MessageStatus {
  /// Optimistic — not yet sent to server
  sending,

  /// Server confirmed, receiver offline
  sent,

  /// Receiver has received (deliveredAt set)
  delivered,

  /// Receiver has read (readAt set)
  read,

  /// Failed to send
  failed,
}

// ── Message type ──────────────────────────────────────────────────────────────

enum MessageKind {
  text,
  offerCard,
  deliveryCard,
  unknown;

  static MessageKind fromString(String? value) {
    switch (value?.toUpperCase()) {
      case 'OFFER_CARD':
        return MessageKind.offerCard;
      case 'DELIVERY_CARD':
        return MessageKind.deliveryCard;
      case 'TEXT':
        return MessageKind.text;
      default:
        return MessageKind.unknown;
    }
  }
}

// ── Chat message ──────────────────────────────────────────────────────────────

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.receiverId,
    required this.content,
    required this.mediaUrls,
    required this.messageKind,
    required this.isRead,
    required this.isDeleted,
    required this.createdAt,
    this.deliveredAt,
    this.readAt,
    this.sender,
    this.offer,
    this.isFailed = false,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String receiverId;
  final String content;
  final List<String> mediaUrls;
  final MessageKind messageKind;
  final bool isRead;
  final bool isDeleted;
  final DateTime? deliveredAt;
  final DateTime? readAt;
  final DateTime createdAt;
  final MessageSender? sender;
  final OfferSnapshot? offer;
  final bool isFailed;

  /// Optimistic messages have IDs starting with 'opt_'
  bool get isOptimistic => id.startsWith('opt_');

  bool get hasMedia => mediaUrls.isNotEmpty;

  MessageStatus get status {
    if (isFailed) return MessageStatus.failed;
    if (isOptimistic) return MessageStatus.sending;
    if (readAt != null) return MessageStatus.read;
    if (deliveredAt != null) return MessageStatus.delivered;
    return MessageStatus.sent;
  }

  ChatMessage copyWith({
    String? id,
    bool? isRead,
    DateTime? readAt,
    DateTime? deliveredAt,
    bool? isFailed,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      conversationId: conversationId,
      senderId: senderId,
      receiverId: receiverId,
      content: content,
      mediaUrls: mediaUrls,
      messageKind: messageKind,
      isRead: isRead ?? this.isRead,
      isDeleted: isDeleted,
      createdAt: createdAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      readAt: readAt ?? this.readAt,
      sender: sender,
      offer: offer,
      isFailed: isFailed ?? this.isFailed,
    );
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final senderJson = json['sender'];
    final offerJson = json['offer'];
    return ChatMessage(
      id: _str(json['id']) ?? '',
      conversationId: _str(json['conversationId']) ?? '',
      senderId: _str(json['senderId']) ?? '',
      receiverId: _str(json['receiverId']) ?? '',
      content: _str(json['content']) ?? '',
      mediaUrls: _stringList(json['mediaUrls']),
      messageKind: MessageKind.fromString(_str(json['messageType'])),
      isRead: _bool(json['isRead']),
      isDeleted: _bool(json['isDeleted']),
      deliveredAt: _date(json['deliveredAt']),
      readAt: _date(json['readAt']),
      createdAt: _date(json['createdAt']) ?? DateTime.now(),
      sender: senderJson is Map<String, dynamic>
          ? MessageSender.fromJson(senderJson)
          : null,
      offer: offerJson is Map<String, dynamic>
          ? OfferSnapshot.fromJson(offerJson)
          : null,
    );
  }

  /// Creates an optimistic (pending) message shown immediately before server confirms.
  factory ChatMessage.optimistic({
    required String conversationId,
    required String senderId,
    required String receiverId,
    required String content,
    MessageSender? sender,
  }) {
    return ChatMessage(
      id: 'opt_${DateTime.now().millisecondsSinceEpoch}',
      conversationId: conversationId,
      senderId: senderId,
      receiverId: receiverId,
      content: content,
      mediaUrls: const [],
      messageKind: MessageKind.text,
      isRead: false,
      isDeleted: false,
      createdAt: DateTime.now(),
      sender: sender,
    );
  }
}

// ── Paginated message result ──────────────────────────────────────────────────

class MessagePage {
  const MessagePage({required this.messages, this.nextCursor});

  final List<ChatMessage> messages;

  /// ID of the oldest message in this page — use as `cursor` for the next page.
  final String? nextCursor;

  bool get hasMore => nextCursor != null;
}

// ── Full conversation record ──────────────────────────────────────────────────

class Conversation {
  const Conversation({
    required this.id,
    required this.participants,
    required this.unreadCount,
    required this.isArchived,
    required this.isMuted,
    required this.createdAt,
    this.lastMessage,
    this.lastMessageAt,
    this.lastReadAt,
  });

  final String id;
  final List<ConversationParticipant> participants;
  final ChatMessage? lastMessage;
  final int unreadCount;
  final bool isArchived;
  final bool isMuted;
  final DateTime? lastReadAt;
  final DateTime? lastMessageAt;
  final DateTime createdAt;

  bool get hasUnread => unreadCount > 0;

  DateTime get lastActivityAt => lastMessageAt ?? createdAt;

  /// Returns the participant that is NOT the current user.
  ConversationParticipant? otherParticipant(String currentUserId) {
    for (final p in participants) {
      if (p.userId != currentUserId) return p;
    }
    return participants.isNotEmpty ? participants.first : null;
  }

  Conversation copyWith({int? unreadCount, ChatMessage? lastMessage}) {
    return Conversation(
      id: id,
      participants: participants,
      lastMessage: lastMessage ?? this.lastMessage,
      unreadCount: unreadCount ?? this.unreadCount,
      isArchived: isArchived,
      isMuted: isMuted,
      lastReadAt: lastReadAt,
      lastMessageAt: lastMessageAt,
      createdAt: createdAt,
    );
  }

  factory Conversation.fromJson(Map<String, dynamic> json) {
    final participantsJson = json['participants'];
    final messagesJson = json['messages'];

    ChatMessage? lastMessage;
    if (messagesJson is List && messagesJson.isNotEmpty) {
      final first = messagesJson.first;
      if (first is Map<String, dynamic>) {
        lastMessage = ChatMessage.fromJson(first);
      }
    }

    return Conversation(
      id: _required(json, 'id'),
      participants: participantsJson is List
          ? participantsJson
                .whereType<Map<String, dynamic>>()
                .map(ConversationParticipant.fromJson)
                .toList(growable: false)
          : const [],
      lastMessage: lastMessage,
      unreadCount: _int(json['unreadCount']),
      isArchived: _bool(json['isArchived']),
      isMuted: _bool(json['isMuted']),
      lastReadAt: _date(json['lastReadAt']),
      lastMessageAt: _date(json['lastMessageAt']),
      createdAt: _date(json['createdAt']) ?? DateTime.now(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Private helpers
// ─────────────────────────────────────────────────────────────────────────────

String _required(Map<String, dynamic> json, String key) {
  final v = json[key];
  if (v is String && v.isNotEmpty) return v;
  if (v is num) return v.toString();
  return '';
}

String? _str(Object? value) {
  if (value is String && value.trim().isNotEmpty) return value.trim();
  if (value is num && value.isFinite) return value.toString();
  return null;
}

bool _bool(Object? value) {
  if (value is bool) return value;
  if (value is String) return value.toLowerCase() == 'true';
  return false;
}

int _int(Object? value) {
  if (value is int) return value;
  if (value is num && value.isFinite) return value.truncate();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

double _double(Object? value) {
  if (value is double) return value;
  if (value is num && value.isFinite) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}

DateTime? _date(Object? value) {
  if (value is DateTime) return value;
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value)?.toLocal();
  }
  return null;
}

List<String> _stringList(Object? value) {
  if (value is List) {
    return value.whereType<String>().toList(growable: false);
  }
  return const [];
}

String _currencySymbol(String currency) {
  switch (currency.toUpperCase()) {
    case 'INR':
      return '₹';
    case 'EUR':
      return '€';
    case 'GBP':
      return '£';
    default:
      return '\$';
  }
}
