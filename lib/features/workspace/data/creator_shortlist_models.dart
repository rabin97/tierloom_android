class CreatorShortlistSummary {
  const CreatorShortlistSummary({
    required this.id,
    required this.workspaceId,
    required this.campaignId,
    required this.campaignTitle,
    required this.campaignSlug,
    required this.status,
    required this.generatedAt,
    required this.entryCount,
  });

  final String id;
  final String workspaceId;
  final String campaignId;
  final String campaignTitle;
  final String campaignSlug;
  final String status;
  final DateTime? generatedAt;
  final int entryCount;

  static CreatorShortlistSummary? fromJson(Object? input) {
    final json = _record(input);
    if (json == null) return null;
    final campaign = _record(json['campaign']);
    final count = _record(json['_count']);
    return CreatorShortlistSummary(
      id: _string(json['id']) ?? '',
      workspaceId: _string(json['workspaceId']) ?? '',
      campaignId: _string(json['campaignId']) ?? _string(campaign?['id']) ?? '',
      campaignTitle: _string(campaign?['title']) ?? 'Untitled campaign',
      campaignSlug: _string(campaign?['slug']) ?? '',
      status: _string(json['status']) ?? 'ACTIVE',
      generatedAt: _date(json['generatedAt']),
      entryCount: _int(count?['entries']),
    );
  }
}

class CreatorShortlist {
  const CreatorShortlist({
    required this.id,
    required this.workspaceId,
    required this.campaignId,
    required this.campaign,
    required this.status,
    required this.generatedAt,
    required this.entries,
    this.shareToken,
    this.shareTokenExpiresAt,
  });

  final String id;
  final String workspaceId;
  final String campaignId;
  final ShortlistCampaign campaign;
  final String status;
  final DateTime? generatedAt;
  final List<ShortlistEntry> entries;
  final String? shareToken;
  final DateTime? shareTokenExpiresAt;

  static CreatorShortlist? fromJson(Object? input) {
    final json = _record(_unwrapData(input));
    if (json == null) return null;
    final rawEntries = _list(json['entries']) ?? const [];
    return CreatorShortlist(
      id: _string(json['id']) ?? '',
      workspaceId: _string(json['workspaceId']) ?? '',
      campaignId: _string(json['campaignId']) ?? '',
      campaign: ShortlistCampaign.fromJson(json['campaign']),
      status: _string(json['status']) ?? 'ACTIVE',
      generatedAt: _date(json['generatedAt']),
      shareToken: _string(json['shareToken']),
      shareTokenExpiresAt: _date(json['shareTokenExpiresAt']),
      entries: rawEntries
          .map(ShortlistEntry.fromJson)
          .whereType<ShortlistEntry>()
          .toList(growable: false),
    );
  }
}

class ShortlistCampaign {
  const ShortlistCampaign({
    required this.id,
    required this.title,
    required this.slug,
    required this.categories,
  });

  final String id;
  final String title;
  final String slug;
  final List<String> categories;

  factory ShortlistCampaign.fromJson(Object? input) {
    final json = _record(input);
    return ShortlistCampaign(
      id: _string(json?['id']) ?? '',
      title: _string(json?['title']) ?? 'Untitled campaign',
      slug: _string(json?['slug']) ?? '',
      categories: _stringList(json?['categories']),
    );
  }
}

class ShortlistEntry {
  const ShortlistEntry({
    required this.id,
    required this.shortlistId,
    required this.influencerId,
    required this.matchScore,
    required this.audienceMatch,
    required this.fitLevel,
    required this.shortlistStatus,
    required this.creatorProfile,
    required this.createdAt,
    required this.updatedAt,
    this.matchReason,
    this.notes,
    this.lastContactAt,
    this.signalBreakdown,
  });

  final String id;
  final String shortlistId;
  final String influencerId;
  final int matchScore;
  final int audienceMatch;
  final String fitLevel;
  final String shortlistStatus;
  final String? matchReason;
  final String? notes;
  final DateTime? lastContactAt;
  final Map<String, Object?>? signalBreakdown;
  final ShortlistCreatorProfile creatorProfile;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  static ShortlistEntry? fromJson(Object? input) {
    final json = _record(_unwrapData(input));
    if (json == null) return null;
    return ShortlistEntry(
      id: _string(json['id']) ?? '',
      shortlistId: _string(json['shortlistId']) ?? '',
      influencerId: _string(json['influencerId']) ?? '',
      matchScore: _int(json['matchScore']),
      audienceMatch: _int(json['audienceMatch']),
      fitLevel: _string(json['fitLevel']) ?? 'WATCH',
      shortlistStatus: _string(json['shortlistStatus']) ?? 'BACKUP',
      matchReason: _string(json['matchReason']),
      notes: _string(json['notes']),
      lastContactAt: _date(json['lastContactAt']),
      signalBreakdown: _record(json['signalBreakdown']),
      creatorProfile: ShortlistCreatorProfile.fromJson(
        json['creatorProfile'],
      ),
      createdAt: _date(json['createdAt']),
      updatedAt: _date(json['updatedAt']),
    );
  }

  CreatorShortlistItem toUiItem() {
    final cp = creatorProfile;
    final name = [cp.user.firstName, cp.user.lastName]
        .where((part) => part.trim().isNotEmpty)
        .join(' ')
        .trim();
    final niche = cp.niches.isEmpty ? '-' : _titleCase(cp.niches.first);
    final minRate = cp.minRate ?? 0;
    final maxRate = cp.maxRate ?? 0;
    final responseRate = cp.responseRate ?? 0;
    return CreatorShortlistItem(
      id: id,
      name: name.isEmpty ? cp.user.username : name,
      username: cp.user.username,
      avatarUrl: cp.avatarUrl ?? cp.user.avatarUrl,
      coverImageUrl: cp.coverImageUrl ?? cp.user.coverImageUrl,
      location: cp.country ?? '-',
      headline: matchReason ?? '$niche creator',
      status: shortlistStatus,
      fit: _fitLevelToLabel(fitLevel),
      matchScore: matchScore,
      audienceMatch: audienceMatch,
      rateRange: _rateRange(minRate, maxRate),
      responseTime: responseRate >= 90
          ? '< 1h avg'
          : responseRate >= 70
          ? '~2h avg'
          : '~4h avg',
      followers: cp.totalFollowers ?? 0,
      engagementRate: cp.avgEngagementRate == null
          ? '-'
          : '${cp.avgEngagementRate!.toStringAsFixed(1)}%',
      primaryPlatform:
          cp.primaryPlatform ??
          (cp.socialProfiles.isEmpty ? null : cp.socialProfiles.first.platform) ??
          '-',
      niche: niche,
      formats: const [],
      notes: notes ?? '',
      lastContact: lastContactAt == null
          ? '-'
          : '${_month(lastContactAt!)} ${lastContactAt!.day}',
    );
  }
}

class ShortlistCreatorProfile {
  const ShortlistCreatorProfile({
    required this.id,
    required this.niches,
    required this.user,
    required this.socialProfiles,
    this.avatarUrl,
    this.coverImageUrl,
    this.country,
    this.avgEngagementRate,
    this.totalFollowers,
    this.minRate,
    this.maxRate,
    this.responseRate,
    this.primaryPlatform,
  });

  final String id;
  final String? avatarUrl;
  final String? coverImageUrl;
  final String? country;
  final List<String> niches;
  final num? avgEngagementRate;
  final int? totalFollowers;
  final num? minRate;
  final num? maxRate;
  final num? responseRate;
  final String? primaryPlatform;
  final ShortlistCreatorUser user;
  final List<ShortlistSocialProfile> socialProfiles;

  factory ShortlistCreatorProfile.fromJson(Object? input) {
    final json = _record(input);
    final rawSocialProfiles = _list(json?['socialProfiles']) ?? const [];
    return ShortlistCreatorProfile(
      id: _string(json?['id']) ?? '',
      avatarUrl: _string(json?['avatarUrl']),
      coverImageUrl: _string(json?['coverImageUrl']),
      country: _string(json?['country']),
      niches: _stringList(json?['niches']),
      avgEngagementRate: _num(json?['avgEngagementRate']),
      totalFollowers: _intOrNull(json?['totalFollowers']),
      minRate: _num(json?['minRate']),
      maxRate: _num(json?['maxRate']),
      responseRate: _num(json?['responseRate']),
      primaryPlatform: _string(json?['primaryPlatform']),
      user: ShortlistCreatorUser.fromJson(json?['user']),
      socialProfiles: rawSocialProfiles
          .map(ShortlistSocialProfile.fromJson)
          .whereType<ShortlistSocialProfile>()
          .toList(growable: false),
    );
  }
}

class ShortlistCreatorUser {
  const ShortlistCreatorUser({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.username,
    this.avatarUrl,
    this.coverImageUrl,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String username;
  final String? avatarUrl;
  final String? coverImageUrl;

  factory ShortlistCreatorUser.fromJson(Object? input) {
    final json = _record(input);
    return ShortlistCreatorUser(
      id: _string(json?['id']) ?? '',
      firstName: _string(json?['firstName']) ?? '',
      lastName: _string(json?['lastName']) ?? '',
      username: _string(json?['username']) ?? 'creator',
      avatarUrl: _string(json?['avatarUrl']),
      coverImageUrl: _string(json?['coverImageUrl']),
    );
  }
}

class ShortlistSocialProfile {
  const ShortlistSocialProfile({
    required this.platform,
    required this.handle,
    this.followersCount,
  });

  final String platform;
  final String handle;
  final int? followersCount;

  static ShortlistSocialProfile? fromJson(Object? input) {
    final json = _record(input);
    if (json == null) return null;
    return ShortlistSocialProfile(
      platform: _string(json['platform']) ?? '-',
      handle: _string(json['handle']) ?? '',
      followersCount: _intOrNull(json['followersCount']),
    );
  }
}

class CreatorShortlistItem {
  const CreatorShortlistItem({
    required this.id,
    required this.name,
    required this.username,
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
    required this.formats,
    required this.notes,
    required this.lastContact,
    this.avatarUrl,
    this.coverImageUrl,
  });

  final String id;
  final String name;
  final String username;
  final String? avatarUrl;
  final String? coverImageUrl;
  final String location;
  final String headline;
  final String status;
  final String fit;
  final int matchScore;
  final int audienceMatch;
  final String rateRange;
  final String responseTime;
  final int followers;
  final String engagementRate;
  final String primaryPlatform;
  final String niche;
  final List<String> formats;
  final String notes;
  final String lastContact;
}

class ShortlistShare {
  const ShortlistShare({required this.shareToken, required this.expiresAt});

  final String shareToken;
  final DateTime? expiresAt;

  factory ShortlistShare.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    return ShortlistShare(
      shareToken: _string(payload['shareToken']) ?? '',
      expiresAt: _date(payload['expiresAt']),
    );
  }
}

const dummyCreatorShortlist = [
  CreatorShortlistItem(
    id: 'creator-anya-rao',
    name: 'Anya Rao',
    username: 'anyarao',
    location: 'Mumbai, IN',
    headline: 'Beauty and skincare creator with routine-led storytelling.',
    status: 'PRIORITY',
    fit: 'High',
    matchScore: 94,
    audienceMatch: 91,
    rateRange: '\$1.8k - \$2.4k',
    responseTime: '2h avg',
    followers: 184000,
    engagementRate: '5.8%',
    primaryPlatform: 'Instagram',
    niche: 'Beauty',
    formats: ['Reels', 'UGC', 'Stories'],
    notes: '',
    lastContact: 'Today',
  ),
  CreatorShortlistItem(
    id: 'creator-maya-stone',
    name: 'Maya Stone',
    username: 'mayastone',
    location: 'Austin, US',
    headline: 'Outdoor lifestyle storyteller focused on family travel.',
    status: 'NEGOTIATING',
    fit: 'High',
    matchScore: 90,
    audienceMatch: 88,
    rateRange: '\$2.5k - \$3.1k',
    responseTime: '4h avg',
    followers: 221000,
    engagementRate: '4.9%',
    primaryPlatform: 'TikTok',
    niche: 'Lifestyle',
    formats: ['Short video', 'Voiceover', 'Product demo'],
    notes: '',
    lastContact: 'Yesterday',
  ),
  CreatorShortlistItem(
    id: 'creator-leo-kim',
    name: 'Leo Kim',
    username: 'leokim',
    location: 'Seoul, KR',
    headline: 'Minimal tech creator turning specs into daily workflows.',
    status: 'AWAITING_BRIEF',
    fit: 'Strong',
    matchScore: 86,
    audienceMatch: 84,
    rateRange: '\$3.2k - \$4k',
    responseTime: '6h avg',
    followers: 309000,
    engagementRate: '3.7%',
    primaryPlatform: 'YouTube',
    niche: 'Tech',
    formats: ['Shorts', 'Review', 'Desk setup'],
    notes: '',
    lastContact: 'May 5',
  ),
];

String _fitLevelToLabel(String value) {
  switch (value.toUpperCase()) {
    case 'HIGH':
      return 'High';
    case 'STRONG':
      return 'Strong';
    default:
      return 'Watch';
  }
}

String _rateRange(num minRate, num maxRate) {
  if (minRate > 0 && maxRate > 0) {
    return '\$${_formatCompact(minRate)} - \$${_formatCompact(maxRate)}';
  }
  if (minRate > 0) return 'From \$${_formatCompact(minRate)}';
  return 'Rate on request';
}

String _formatCompact(num value) {
  if (value >= 1000) return '${(value / 1000).toStringAsFixed(0)}k';
  return value.toStringAsFixed(0);
}

String _titleCase(String value) {
  final clean = value.trim();
  if (clean.isEmpty) return '-';
  final lower = clean.toLowerCase();
  return '${lower[0].toUpperCase()}${lower.substring(1)}';
}

String _month(DateTime date) {
  const months = [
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
  return months[date.month - 1];
}

Object? _unwrapData(Object? input) {
  final json = _record(input);
  if (json == null) return input;
  return json['data'] ?? input;
}

Map<String, Object?>? _record(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) return value.map((key, value) => MapEntry('$key', value));
  return null;
}

List<Object?>? _list(Object? value) => value is List ? value : null;

String? _string(Object? value) {
  if (value is String && value.trim().isNotEmpty) return value.trim();
  return null;
}

int _int(Object? value, {int fallback = 0}) => _intOrNull(value) ?? fallback;

int? _intOrNull(Object? value) {
  if (value is int) return value;
  if (value is num && value.isFinite) return value.round();
  if (value is String) return int.tryParse(value);
  return null;
}

num? _num(Object? value) {
  if (value is num && value.isFinite) return value;
  if (value is String) return num.tryParse(value);
  return null;
}

DateTime? _date(Object? value) {
  final raw = _string(value);
  return raw == null ? null : DateTime.tryParse(raw);
}

List<String> _stringList(Object? value) {
  final list = _list(value);
  if (list == null) return const [];
  return list
      .map(_string)
      .whereType<String>()
      .toList(growable: false);
}
