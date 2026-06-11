import '../../auth/data/auth_models.dart';

enum ProfileAvailability {
  open('Open for work'),
  selective('Selective availability'),
  unavailable('Unavailable');

  const ProfileAvailability(this.label);

  final String label;
}

enum ProfileCreatorTier {
  nano('NANO', 'Nano Creator'),
  micro('MICRO', 'Micro Creator'),
  mid('MID', 'Mid-Tier Creator'),
  macro('MACRO', 'Macro Creator'),
  mega('MEGA', 'Mega Creator');

  const ProfileCreatorTier(this.uiValue, this.label);

  final String uiValue;
  final String label;

  static ProfileCreatorTier fromCareerTier(String? value) {
    switch (value?.trim().toUpperCase()) {
      case 'NEWCOMER':
      case 'NANO':
        return ProfileCreatorTier.nano;
      case 'RISING':
      case 'MICRO':
        return ProfileCreatorTier.micro;
      case 'TRUSTED':
      case 'MID':
        return ProfileCreatorTier.mid;
      case 'PRO':
      case 'MACRO':
        return ProfileCreatorTier.macro;
      case 'ELITE':
      case 'MEGA':
        return ProfileCreatorTier.mega;
    }
    return ProfileCreatorTier.mid;
  }
}

class ProfileFallbacks {
  const ProfileFallbacks._();

  static const coverUrl = '';
  static const avatarUrl = '';
  static const displayName = 'Tierloom profile';
  static const headline = '';
  static const bio = '';
  static const location = '';
  static const languages = <String>[];
}

class CreatorProfileDetails {
  const CreatorProfileDetails({
    this.profileId,
    this.userId,
    this.username,
    this.isOwnProfile,
    this.displayName,
    this.avatarUrl,
    this.profileType,
    this.coverImageUrl,
    this.headline,
    this.tagline,
    this.bio,
    this.websiteUrl,
    this.employeeCountLabel,
    this.foundedYear,
    this.city,
    this.state,
    this.country,
    this.availabilityStatus,
    required this.isOpenToWork,
    this.careerTier,
    required this.languages,
    this.niches = const [],
    this.contentTypes = const [],
    this.skills = const [],
    this.workStyle,
    this.totalFollowers,
    this.totalFollowing,
    this.totalReach,
    this.avgEngagementRate,
    this.completedCampaigns,
    this.avgRating,
    this.reviewCount,
    this.servicePackages = const [],
    this.workHighlights = const [],
  });

  final String? profileId;
  final String? userId;
  final String? username;
  final bool? isOwnProfile;
  final String? displayName;
  final String? avatarUrl;
  final String? profileType;
  final String? coverImageUrl;
  final String? headline;
  final String? tagline;
  final String? bio;
  final String? websiteUrl;
  final String? employeeCountLabel;
  final String? foundedYear;
  final String? city;
  final String? state;
  final String? country;
  final String? availabilityStatus;
  final bool isOpenToWork;
  final String? careerTier;
  final List<String> languages;
  final List<String> niches;
  final List<String> contentTypes;
  final List<String> skills;
  final String? workStyle;
  final num? totalFollowers;
  final num? totalFollowing;
  final num? totalReach;
  final num? avgEngagementRate;
  final int? completedCampaigns;
  final num? avgRating;
  final int? reviewCount;
  final List<CreatorServicePackage> servicePackages;
  final List<CreatorWorkHighlight> workHighlights;

  factory CreatorProfileDetails.fromJson(Map<String, dynamic> json) {
    final root = _unwrapData(json) ?? json;
    final user = _record(root['user']);
    final payload =
        _record(root['profile']) ??
        _record(root['creatorProfile']) ??
        _record(root['brandProfile']) ??
        root;
    final profileType =
        _displayString(root['profileType']) ??
        _displayString(root['systemRole']) ??
        _displayString(user?['systemRole']) ??
        _displayString(payload['profileType']);
    final normalizedType = profileType?.toUpperCase();
    final isBrand = normalizedType == 'BRAND';
    final availabilityStatus =
        _displayString(payload['availabilityStatus']) ??
        (isBrand ? 'OPEN' : null);
    final viewerContext = _record(root['viewerContext']);

    return CreatorProfileDetails(
      profileId: _firstString([
        payload['id'],
        root['profileId'],
        root['creatorProfileId'],
        root['brandProfileId'],
        root['agencyProfileId'],
      ]),
      userId:
          _displayString(user?['id']) ??
          _displayString(root['userId']) ??
          _displayString(payload['userId']) ??
          _displayString(root['id']),
      username:
          _displayString(user?['username']) ??
          _displayString(root['username']) ??
          _displayString(payload['username']),
      isOwnProfile: _boolOrNull(viewerContext?['isOwnProfile']),
      displayName: _firstString([
        user?['displayName'],
        _joinName(user?['firstName'], user?['lastName']),
        payload['companyName'],
        payload['agencyName'],
        payload['displayName'],
        root['displayName'],
        _joinName(root['firstName'], root['lastName']),
      ]),
      avatarUrl: _firstString([
        user?['avatarUrl'],
        root['avatarUrl'],
        payload['avatarUrl'],
        payload['logoUrl'],
        payload['profileImageUrl'],
      ]),
      profileType: profileType,
      coverImageUrl: _firstString([
        payload['coverImageUrl'],
        user?['coverImageUrl'],
        root['coverImageUrl'],
      ]),
      headline: _firstString([
        payload['headline'],
        payload['tagline'],
        payload['industry'],
      ]),
      tagline: _displayString(payload['tagline']),
      bio: _firstString([
        payload['bio'],
        payload['description'],
        payload['about'],
      ]),
      websiteUrl: _firstString([
        payload['websiteUrl'],
        payload['website'],
        payload['url'],
        payload['domain'],
      ]),
      employeeCountLabel: _firstString([
        payload['employeeCountLabel'],
        payload['employeeRange'],
        payload['companySize'],
        payload['teamSize'],
        payload['employees'],
      ]),
      foundedYear: _firstString([
        payload['foundedYear'],
        payload['foundedIn'],
        payload['yearFounded'],
      ]),
      city:
          _displayString(payload['city']) ??
          _displayString(payload['headquarters']),
      state: _displayString(payload['state']),
      country: _displayString(payload['country']),
      availabilityStatus: availabilityStatus,
      isOpenToWork:
          _bool(payload['isOpenToWork']) ||
          (isBrand && availabilityStatus != 'UNAVAILABLE'),
      careerTier:
          _displayString(payload['careerTier']) ?? (isBrand ? 'MID' : null),
      languages: _stringList(payload['languages']),
      niches: _mergedStringLists([
        payload['niches'],
        payload['targetNiches'],
        payload['targetCreatorCategories'],
      ]),
      contentTypes: _mergedStringLists([
        payload['contentTypes'],
        payload['preferredPlatforms'],
        payload['collaborationTypes'],
      ]),
      skills: _mergedStringLists([
        payload['skills'],
        payload['targetCreatorCategories'],
        payload['preferredCreatorSkills'],
      ]),
      workStyle:
          _displayString(payload['workStyle']) ??
          _displayString(payload['workingStyle']),
      totalFollowers:
          _num(payload['totalFollowers']) ??
          _num(payload['followerCount']) ??
          _sumSocialMetric(payload['socialProfiles'], 'followersCount'),
      totalFollowing:
          _num(payload['totalFollowing']) ??
          _num(payload['followingCount']) ??
          _sumSocialMetric(payload['socialProfiles'], 'followingCount'),
      totalReach:
          _num(payload['totalReach']) ??
          _num(payload['monthlyReach']) ??
          _sumSocialMetric(payload['socialProfiles'], 'reachEstimate'),
      avgEngagementRate:
          _num(payload['avgEngagementRate']) ?? _num(payload['engagementRate']),
      completedCampaigns:
          _intOrNull(payload['completedCampaigns']) ??
          _intOrNull(payload['totalCampaigns']),
      avgRating: _num(payload['avgRating']),
      reviewCount: _intOrNull(payload['reviewCount']),
      servicePackages: _modelList(
        payload['servicePackages'] ??
            payload['services'] ??
            root['servicePackages'],
        CreatorServicePackage.fromJson,
      ),
      workHighlights: _modelList(
        payload['workHighlights'] ??
            payload['portfolioItems'] ??
            payload['achievements'] ??
            root['workHighlights'],
        CreatorWorkHighlight.fromJson,
      ),
    );
  }
}

class ProfileViewState {
  const ProfileViewState({
    required this.totalViews,
    required this.uniqueViewers,
    required this.repeatViewers,
    required this.uniqueViewersToday,
    required this.uniqueViewersLast7Days,
    required this.uniqueViewersLast30Days,
  });

  final int totalViews;
  final int uniqueViewers;
  final int repeatViewers;
  final int uniqueViewersToday;
  final int uniqueViewersLast7Days;
  final int uniqueViewersLast30Days;

  factory ProfileViewState.fromJson(Map<String, dynamic> json) {
    final root = _unwrapData(json) ?? json;
    final payload = _record(root['profileViewState']) ?? root;
    return ProfileViewState(
      totalViews:
          _intOrNull(payload['totalViews']) ??
          _intOrNull(root['profileViews']) ??
          _intOrNull(root['profileViewCount']) ??
          _intOrNull(root['totalProfileViews']) ??
          0,
      uniqueViewers: _intOrNull(payload['uniqueViewers']) ?? 0,
      repeatViewers: _intOrNull(payload['repeatViewers']) ?? 0,
      uniqueViewersToday: _intOrNull(payload['uniqueViewersToday']) ?? 0,
      uniqueViewersLast7Days:
          _intOrNull(payload['uniqueViewersLast7Days']) ?? 0,
      uniqueViewersLast30Days:
          _intOrNull(payload['uniqueViewersLast30Days']) ?? 0,
    );
  }
}

class ProfileAccountMetrics {
  const ProfileAccountMetrics({
    required this.profileViews,
    required this.reach,
  });

  final int profileViews;
  final num reach;

  factory ProfileAccountMetrics.from({
    CreatorProfileDetails? profile,
    ProfileViewState? viewState,
  }) {
    return ProfileAccountMetrics(
      profileViews: viewState?.totalViews ?? 0,
      reach: profile?.totalReach ?? 0,
    );
  }
}

class ProfileHeroData {
  const ProfileHeroData({
    required this.coverUrl,
    required this.avatarUrl,
    required this.fullName,
    required this.headline,
    required this.bio,
    required this.location,
    required this.languages,
    required this.availability,
    required this.tier,
    required this.metrics,
  });

  final String coverUrl;
  final String avatarUrl;
  final String fullName;
  final String headline;
  final String bio;
  final String location;
  final List<String> languages;
  final ProfileAvailability availability;
  final ProfileCreatorTier tier;
  final List<ProfileMetricData> metrics;

  factory ProfileHeroData.fromProfile({
    required CreatorProfileDetails profile,
    AuthUser? user,
  }) {
    final fullName = _firstString([
      profile.displayName,
      user?.brandProfile?.companyName,
      user?.agencyProfile?.agencyName,
      user?.displayName,
      user?.username,
      profile.username,
      ProfileFallbacks.displayName,
    ]);
    final location = _joinLocation(
      profile.city,
      profile.state,
      profile.country,
    );
    final availability = _availabilityFromProfile(profile);

    return ProfileHeroData(
      coverUrl: _firstString([
        profile.coverImageUrl,
        user?.coverImageUrl,
        user?.creatorProfile?.coverImageUrl,
        user?.brandProfile?.coverImageUrl,
      ]),
      avatarUrl: _firstString([profile.avatarUrl, user?.avatarUrl]),
      fullName: fullName,
      headline: _firstString([profile.headline, profile.tagline]),
      bio: _firstString([profile.bio]),
      location: location,
      languages: profile.languages,
      availability: availability,
      tier: ProfileCreatorTier.fromCareerTier(profile.careerTier),
      metrics: ProfileMetricData.fromProfile(profile),
    );
  }

  factory ProfileHeroData.fallback({
    AuthUser? user,
    bool includeImages = true,
  }) {
    final profile = CreatorProfileDetails(
      headline: ProfileFallbacks.headline,
      bio: ProfileFallbacks.bio,
      availabilityStatus: 'UNAVAILABLE',
      isOpenToWork: false,
      careerTier: null,
      languages: ProfileFallbacks.languages,
      totalReach: 0,
      avgEngagementRate: 0,
      completedCampaigns: 0,
      avgRating: 0,
      reviewCount: 0,
    );
    return ProfileHeroData(
      coverUrl: includeImages ? ProfileFallbacks.coverUrl : '',
      avatarUrl: includeImages
          ? _firstString([user?.avatarUrl, ProfileFallbacks.avatarUrl])
          : _firstString([user?.avatarUrl]),
      fullName: _firstString([
        user?.brandProfile?.companyName,
        user?.agencyProfile?.agencyName,
        user?.displayName,
        user?.username,
        ProfileFallbacks.displayName,
      ]),
      headline: ProfileFallbacks.headline,
      bio: ProfileFallbacks.bio,
      location: ProfileFallbacks.location,
      languages: ProfileFallbacks.languages,
      availability: ProfileAvailability.open,
      tier: ProfileCreatorTier.nano,
      metrics: ProfileMetricData.fromProfile(profile),
    );
  }
}

class ProfileQuickFitData {
  const ProfileQuickFitData({
    required this.niches,
    required this.formats,
    required this.workStyle,
  });

  final List<String> niches;
  final List<String> formats;
  final String workStyle;

  bool get isEmpty =>
      niches.isEmpty && formats.isEmpty && workStyle.trim().isEmpty;

  factory ProfileQuickFitData.fromProfile(CreatorProfileDetails profile) {
    return ProfileQuickFitData(
      niches: profile.niches
          .map(_formatProfileEnumLabel)
          .where((item) => item.isNotEmpty)
          .toList(),
      formats: profile.contentTypes
          .map(_formatProfileEnumLabel)
          .where((item) => item.isNotEmpty)
          .toList(),
      workStyle: profile.workStyle ?? '',
    );
  }
}

class ProfileMetricData {
  const ProfileMetricData({
    required this.id,
    required this.label,
    required this.value,
    required this.sub,
  });

  final String id;
  final String label;
  final String value;
  final String sub;

  static List<ProfileMetricData> fromProfile(CreatorProfileDetails profile) {
    final totalReach = _metricNumber(profile.totalReach);
    final totalFollowers = _metricNumber(profile.totalFollowers);
    final engagementRate = _metricNumber(profile.avgEngagementRate);
    final reviewCount = _metricNumber(profile.reviewCount).truncate();
    final completedCampaigns = _metricNumber(profile.completedCampaigns);
    final reachValue = totalReach > 0 ? totalReach : totalFollowers;
    final avgRating = reviewCount > 0 ? _metricNumber(profile.avgRating) : 0;

    return [
      ProfileMetricData(
        id: 'reach',
        label: 'REACH',
        value: _formatCompactNumber(reachValue),
        sub: totalReach > 0 ? 'Verified reach' : 'Verified followers',
      ),
      ProfileMetricData(
        id: 'engagement',
        label: 'ENGAGEMENT',
        value: _formatPercent(engagementRate),
        sub: 'Average cross-platform',
      ),
      ProfileMetricData(
        id: 'rating',
        label: 'RATING',
        value: '${_formatRating(avgRating)}/5',
        sub:
            '${_formatCompactNumber(reviewCount)} ${reviewCount == 1 ? 'review' : 'reviews'}',
      ),
      ProfileMetricData(
        id: 'completed',
        label: 'COMPLETED',
        value: _formatCompactNumber(completedCampaigns),
        sub: 'Campaigns on Tierloom',
      ),
    ];
  }
}

class CreatorServicePackage {
  const CreatorServicePackage({
    required this.id,
    required this.name,
    required this.duration,
    required this.price,
    required this.features,
    required this.iconKey,
    required this.sortOrder,
  });

  final String id;
  final String name;
  final String duration;
  final String price;
  final List<String> features;
  final String iconKey;
  final int sortOrder;

  bool get isLocal => id.startsWith('local-');

  CreatorServicePackage copyWith({
    String? id,
    String? name,
    String? duration,
    String? price,
    List<String>? features,
    String? iconKey,
    int? sortOrder,
  }) {
    return CreatorServicePackage(
      id: id ?? this.id,
      name: name ?? this.name,
      duration: duration ?? this.duration,
      price: price ?? this.price,
      features: features ?? this.features,
      iconKey: iconKey ?? this.iconKey,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toPayload({required int sortOrder}) => {
    'name': name.trim(),
    'duration': duration.trim(),
    'price': price.trim(),
    'features': features
        .map((feature) => feature.trim())
        .where((feature) => feature.isNotEmpty)
        .toSet()
        .toList(),
    'iconKey': iconKey.trim().isEmpty ? 'briefcase' : iconKey.trim(),
    'sortOrder': sortOrder,
  };

  factory CreatorServicePackage.blank() {
    return CreatorServicePackage(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}',
      name: '',
      duration: '',
      price: '',
      features: const [],
      iconKey: 'briefcase',
      sortOrder: 0,
    );
  }

  factory CreatorServicePackage.fromJson(Map<String, dynamic> json) {
    return CreatorServicePackage(
      id: _firstString([
        json['id'],
        'local-${DateTime.now().microsecondsSinceEpoch}',
      ]),
      name: _displayString(json['name']) ?? '',
      duration: _displayString(json['duration']) ?? '',
      price: _displayString(json['price']) ?? '',
      features: _stringList(json['features']),
      iconKey: _displayString(json['iconKey']) ?? 'briefcase',
      sortOrder: _intOrNull(json['sortOrder']) ?? 0,
    );
  }
}

class CreatorWorkHighlight {
  const CreatorWorkHighlight({
    required this.id,
    required this.title,
    required this.client,
    required this.platform,
    required this.summary,
    required this.result,
    required this.tags,
    required this.coverUrl,
    required this.sortOrder,
  });

  final String id;
  final String title;
  final String client;
  final String platform;
  final String summary;
  final String result;
  final List<String> tags;
  final String coverUrl;
  final int sortOrder;

  bool get isLocal => id.startsWith('local-');

  CreatorWorkHighlight copyWith({
    String? id,
    String? title,
    String? client,
    String? platform,
    String? summary,
    String? result,
    List<String>? tags,
    String? coverUrl,
    int? sortOrder,
  }) {
    return CreatorWorkHighlight(
      id: id ?? this.id,
      title: title ?? this.title,
      client: client ?? this.client,
      platform: platform ?? this.platform,
      summary: summary ?? this.summary,
      result: result ?? this.result,
      tags: tags ?? this.tags,
      coverUrl: coverUrl ?? this.coverUrl,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toPayload({required int sortOrder}) => {
    'title': title.trim(),
    'client': client.trim(),
    'platform': platform.trim(),
    'summary': summary.trim(),
    'result': result.trim(),
    'coverUrl': coverUrl.trim().isEmpty ? null : coverUrl.trim(),
    'tags': tags
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty)
        .toSet()
        .take(12)
        .toList(),
    'sortOrder': sortOrder,
  };

  factory CreatorWorkHighlight.blank() {
    return CreatorWorkHighlight(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}',
      title: '',
      client: '',
      platform: '',
      summary: '',
      result: '',
      tags: const [],
      coverUrl: '',
      sortOrder: 0,
    );
  }

  factory CreatorWorkHighlight.fromJson(Map<String, dynamic> json) {
    return CreatorWorkHighlight(
      id: _firstString([
        json['id'],
        'local-${DateTime.now().microsecondsSinceEpoch}',
      ]),
      title: _displayString(json['title']) ?? '',
      client:
          _displayString(json['client']) ??
          _displayString(json['clientName']) ??
          _displayString(json['brandName']) ??
          '',
      platform:
          _displayString(json['platform']) ??
          _displayString(json['channel']) ??
          '',
      summary:
          _displayString(json['summary']) ??
          _displayString(json['description']) ??
          '',
      result:
          _displayString(json['result']) ??
          _displayString(json['outcome']) ??
          _displayString(json['metric']) ??
          '',
      tags: _stringList(json['tags']),
      coverUrl:
          _displayString(json['coverUrl']) ??
          _displayString(json['imageUrl']) ??
          _displayString(json['mediaUrl']) ??
          '',
      sortOrder: _intOrNull(json['sortOrder']) ?? 0,
    );
  }
}

Map<String, dynamic>? _unwrapData(Map<String, dynamic> json) {
  final data = json['data'];
  return data is Map<String, dynamic> ? data : null;
}

Map<String, dynamic>? _record(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : null;

String? _displayString(Object? value) {
  if (value is String && value.trim().isNotEmpty) return value.trim();
  if (value is num && value.isFinite) return value.toString();
  return null;
}

String _firstString(List<Object?> values) {
  for (final value in values) {
    final resolved = _displayString(value);
    if (resolved != null) return resolved;
  }
  return '';
}

String _joinLocation(String? city, String? state, String? country) =>
    [city, state, country]
        .map((value) => value?.trim())
        .whereType<String>()
        .where((value) => value.isNotEmpty)
        .join(', ');

String _joinName(Object? firstName, Object? lastName) => [
  _displayString(firstName),
  _displayString(lastName),
].whereType<String>().where((value) => value.isNotEmpty).join(' ');

bool _bool(Object? value) {
  if (value is bool) return value;
  if (value is String) return value.toLowerCase() == 'true';
  return false;
}

bool? _boolOrNull(Object? value) {
  if (value is bool) return value;
  if (value is String) {
    final normalized = value.trim().toLowerCase();
    if (normalized == 'true') return true;
    if (normalized == 'false') return false;
  }
  return null;
}

num? _num(Object? value) {
  if (value is num && value.isFinite) return value;
  if (value is String) return num.tryParse(value);
  return null;
}

int? _intOrNull(Object? value) => _num(value)?.truncate();

num? _sumSocialMetric(Object? value, String key) {
  if (value is! List) return null;
  num total = 0;
  var found = false;
  for (final item in value) {
    final record = _record(item);
    final metric = _num(record?[key]);
    if (metric == null) continue;
    total += metric;
    found = true;
  }
  return found ? total : null;
}

List<String> _stringList(Object? value) {
  if (value is! List) return const [];
  return value
      .map(_displayString)
      .whereType<String>()
      .where((item) => item.isNotEmpty)
      .toList(growable: false);
}

List<String> _mergedStringLists(List<Object?> values) {
  final seen = <String>{};
  final items = <String>[];
  for (final value in values) {
    for (final item in _stringList(value)) {
      final key = item.toLowerCase();
      if (seen.add(key)) items.add(item);
    }
  }
  return items;
}

List<T> _modelList<T>(
  Object? value,
  T Function(Map<String, dynamic> json) parse,
) {
  if (value is! List) return <T>[];
  return value
      .map(_record)
      .whereType<Map<String, dynamic>>()
      .map(parse)
      .toList(growable: false);
}

ProfileAvailability _availabilityFromProfile(CreatorProfileDetails profile) {
  switch (profile.availabilityStatus?.trim().toUpperCase()) {
    case 'OPEN':
      return ProfileAvailability.open;
    case 'SELECTIVE':
      return ProfileAvailability.selective;
    case 'UNAVAILABLE':
      return ProfileAvailability.unavailable;
  }
  return profile.isOpenToWork
      ? ProfileAvailability.open
      : ProfileAvailability.unavailable;
}

num _metricNumber(Object? value) {
  final number = _num(value) ?? 0;
  return number > 0 ? number : 0;
}

String _formatCompactNumber(num value) {
  if (value.abs() >= 1000000000) return _compact(value / 1000000000, 'B');
  if (value.abs() >= 1000000) return _compact(value / 1000000, 'M');
  if (value.abs() >= 1000) return _compact(value / 1000, 'K');
  return value.truncate().toString();
}

String _compact(num value, String suffix) {
  final fixed = value.toStringAsFixed(1);
  return '${fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed}$suffix';
}

String _formatPercent(num value) {
  final fixed = value >= 10
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);
  return '${fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed}%';
}

String _formatRating(num value) {
  final fixed = value.toStringAsFixed(
    value.truncateToDouble() == value ? 0 : 1,
  );
  return fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed;
}

String _formatProfileEnumLabel(String value) {
  final normalized = value.trim();
  if (normalized.isEmpty) return '';
  return normalized
      .split(RegExp(r'[_\s-]+'))
      .where((part) => part.isNotEmpty)
      .map((part) {
        final lower = part.toLowerCase();
        if (lower == 'ugc') return 'UGC';
        if (lower == 'saas') return 'SaaS';
        return '${lower[0].toUpperCase()}${lower.substring(1)}';
      })
      .join(' ');
}
