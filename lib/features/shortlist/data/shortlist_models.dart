import 'package:intl/intl.dart';

enum CreatorShortlistStatus {
  priority('PRIORITY'),
  negotiating('NEGOTIATING'),
  awaitingBrief('AWAITING_BRIEF'),
  backup('BACKUP');

  const CreatorShortlistStatus(this.value);

  final String value;

  static CreatorShortlistStatus fromJson(String? value) =>
      CreatorShortlistStatus.values.firstWhere(
        (status) => status.value == value,
        orElse: () => CreatorShortlistStatus.backup,
      );

  String get label {
    switch (this) {
      case CreatorShortlistStatus.priority:
        return 'Priority';
      case CreatorShortlistStatus.negotiating:
        return 'Negotiating';
      case CreatorShortlistStatus.awaitingBrief:
        return 'Awaiting brief';
      case CreatorShortlistStatus.backup:
        return 'Backup';
    }
  }
}

enum ShortlistFitLevel {
  high('HIGH'),
  strong('STRONG'),
  watch('WATCH');

  const ShortlistFitLevel(this.value);
  final String value;

  static ShortlistFitLevel fromJson(String? value) =>
      ShortlistFitLevel.values.firstWhere(
        (fit) => fit.value == value,
        orElse: () => ShortlistFitLevel.watch,
      );
      
  String get uiLabel {
    switch (this) {
      case ShortlistFitLevel.high:
        return 'High';
      case ShortlistFitLevel.strong:
        return 'Strong';
      case ShortlistFitLevel.watch:
        return 'Watch';
    }
  }
}

class CreatorShortlistItem {
  CreatorShortlistItem({
    required this.id,
    required this.name,
    required this.username,
    this.avatarUrl,
    this.coverImageUrl,
    required this.location,
    required this.headline,
    required this.status,
    required this.fit,
    required this.matchScore,
    required this.audienceMatch,
    required this.rateRange,
    required this.responseTime,
    required this.followers,
    required this.engagementRate,
    required this.primaryPlatform,
    required this.niche,
    this.formats = const [],
    required this.campaignId,
    required this.notes,
    required this.lastContact,
    this.entryId,
  });

  final String id;
  final String name;
  final String username;
  final String? avatarUrl;
  final String? coverImageUrl;
  final String location;
  final String headline;
  final CreatorShortlistStatus status;
  final ShortlistFitLevel fit;
  final int matchScore;
  final int audienceMatch;
  final String rateRange;
  final String responseTime;
  final int followers;
  final String engagementRate;
  final String primaryPlatform;
  final String niche;
  final List<String> formats;
  final String campaignId;
  final String notes;
  final String lastContact;
  final String? entryId;

  String get formattedFollowers {
    if (followers >= 1000000) {
      return '${(followers / 1000000).toStringAsFixed(1).replaceAll('.0', '')}M';
    }
    if (followers >= 1000) {
      return '${(followers / 1000).round()}k';
    }
    return followers.toString();
  }

  factory CreatorShortlistItem.fromApiEntry(Map<String, dynamic> json) {
    final creatorProfile = json['creatorProfile'] as Map<String, dynamic>? ?? {};
    final user = creatorProfile['user'] as Map<String, dynamic>? ?? {};
    
    final firstName = user['firstName'] as String? ?? '';
    final lastName = user['lastName'] as String? ?? '';
    final name = '$firstName $lastName'.trim();
    final username = user['username'] as String? ?? '';

    final minRate = (creatorProfile['minRate'] as num?)?.toInt() ?? 0;
    final maxRate = (creatorProfile['maxRate'] as num?)?.toInt() ?? 0;
    
    String formatCompact(int n) {
      if (n >= 1000) return '${(n / 1000).toStringAsFixed(0)}k';
      return n.toString();
    }
    
    String rateRangeText;
    if (minRate > 0 && maxRate > 0) {
      rateRangeText = '\$${formatCompact(minRate)} - \$${formatCompact(maxRate)}';
    } else if (minRate > 0) {
      rateRangeText = 'From \$${formatCompact(minRate)}';
    } else {
      rateRangeText = 'Rate on request';
    }

    final responseRate = (creatorProfile['responseRate'] as num?)?.toInt() ?? 0;
    String responseTimeText = responseRate >= 90 ? '< 1h avg' : responseRate >= 70 ? '~2h avg' : '~4h avg';

    final followersNum = (creatorProfile['totalFollowers'] as num?)?.toInt() ?? 0;
    final engagement = (creatorProfile['avgEngagementRate'] as num?)?.toDouble();
    final engagementRateText = engagement != null ? '${engagement.toStringAsFixed(1)}%' : '–';

    final socialProfiles = creatorProfile['socialProfiles'] as List? ?? [];
    String primPlatform = creatorProfile['primaryPlatform'] as String? ?? 
        (socialProfiles.isNotEmpty ? (socialProfiles.first['platform'] as String? ?? '–') : '–');
    
    final nichesList = creatorProfile['niches'] as List? ?? [];
    String nicheText = nichesList.isNotEmpty 
        ? (nichesList.first as String).substring(0, 1).toUpperCase() + (nichesList.first as String).substring(1).toLowerCase()
        : '–';

    final matchReason = json['matchReason'] as String?;
    
    String lastContactText = '–';
    if (json['lastContactAt'] != null) {
      try {
        final date = DateTime.parse(json['lastContactAt'] as String);
        lastContactText = DateFormat('MMM d').format(date);
      } catch (_) {}
    }

    return CreatorShortlistItem(
      id: creatorProfile['id'] as String? ?? '',
      entryId: json['id'] as String?,
      name: name,
      username: username,
      avatarUrl: creatorProfile['avatarUrl'] as String? ?? user['avatarUrl'] as String?,
      coverImageUrl: creatorProfile['coverImageUrl'] as String? ?? user['coverImageUrl'] as String?,
      location: creatorProfile['country'] as String? ?? '–',
      headline: matchReason ?? '$nicheText creator',
      status: CreatorShortlistStatus.fromJson(json['shortlistStatus'] as String?),
      fit: ShortlistFitLevel.fromJson(json['fitLevel'] as String?),
      matchScore: (json['matchScore'] as num?)?.toInt() ?? 0,
      audienceMatch: (json['audienceMatch'] as num?)?.toInt() ?? 0,
      rateRange: rateRangeText,
      responseTime: responseTimeText,
      followers: followersNum,
      engagementRate: engagementRateText,
      primaryPlatform: primPlatform,
      niche: nicheText,
      formats: const [],
      campaignId: json['shortlistId'] as String? ?? '',
      notes: json['notes'] as String? ?? '',
      lastContact: lastContactText,
    );
  }
}

class CreatorShortlist {
  CreatorShortlist({
    required this.id,
    required this.workspaceId,
    required this.campaignId,
    required this.status,
    this.shareToken,
    required this.entries,
  });

  final String id;
  final String workspaceId;
  final String campaignId;
  final String status;
  final String? shareToken;
  final List<CreatorShortlistItem> entries;

  factory CreatorShortlist.fromJson(Map<String, dynamic> json) {
    final entriesList = json['entries'] as List? ?? [];
    return CreatorShortlist(
      id: json['id'] as String? ?? '',
      workspaceId: json['workspaceId'] as String? ?? '',
      campaignId: json['campaignId'] as String? ?? '',
      status: json['status'] as String? ?? '',
      shareToken: json['shareToken'] as String?,
      entries: entriesList.map((e) => CreatorShortlistItem.fromApiEntry(e as Map<String, dynamic>)).toList(),
    );
  }
}

// Dummy data for non-premium locked view
final List<CreatorShortlistItem> dummyCreatorShortlist = [
  CreatorShortlistItem(
    id: "creator-anya-rao",
    name: "Anya Rao",
    username: "anyarao",
    location: "Mumbai, IN",
    headline: "Beauty and skincare creator with routine-led product storytelling.",
    status: CreatorShortlistStatus.priority,
    fit: ShortlistFitLevel.high,
    matchScore: 94,
    audienceMatch: 91,
    rateRange: "\$1.8k - \$2.4k",
    responseTime: "2h avg",
    followers: 184000,
    engagementRate: "5.8%",
    primaryPlatform: "Instagram",
    niche: "Beauty",
    formats: ["Reels", "UGC", "Stories"],
    campaignId: "dummy-campaign",
    notes: "Best for the serum reveal angle. Audience comments skew heavily toward purchase intent.",
    lastContact: "Today",
  ),
  CreatorShortlistItem(
    id: "creator-maya-stone",
    name: "Maya Stone",
    username: "mayastone",
    location: "Austin, US",
    headline: "Outdoor lifestyle storyteller focused on family travel and practical gear.",
    status: CreatorShortlistStatus.negotiating,
    fit: ShortlistFitLevel.high,
    matchScore: 90,
    audienceMatch: 88,
    rateRange: "\$2.5k - \$3.1k",
    responseTime: "4h avg",
    followers: 221000,
    engagementRate: "4.9%",
    primaryPlatform: "TikTok",
    niche: "Lifestyle",
    formats: ["Short video", "Voiceover", "Product demo"],
    campaignId: "dummy-campaign",
    notes: "Negotiating two concept options. Strong fit for utility-first creative.",
    lastContact: "Yesterday",
  ),
  CreatorShortlistItem(
    id: "creator-leo-kim",
    name: "Leo Kim",
    username: "leokim",
    location: "Seoul, KR",
    headline: "Minimal tech creator turning specs into clean everyday workflows.",
    status: CreatorShortlistStatus.awaitingBrief,
    fit: ShortlistFitLevel.strong,
    matchScore: 86,
    audienceMatch: 84,
    rateRange: "\$3.2k - \$4k",
    responseTime: "6h avg",
    followers: 309000,
    engagementRate: "3.7%",
    primaryPlatform: "YouTube",
    niche: "Tech",
    formats: ["Shorts", "Review", "Desk setup"],
    campaignId: "dummy-campaign",
    notes: "Needs final feature list before quoting. Strong English/Korean audience split.",
    lastContact: "May 5",
  ),
];
