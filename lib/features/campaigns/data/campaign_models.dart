import 'dart:convert';

enum CampaignMode {
  forYou('FOR_YOU', 'For you', 'Matched to your creator profile'),
  openCall('OPEN_CALL', 'Open calls', 'Public campaigns accepting pitches'),
  premiumTargeted(
    'PREMIUM_TARGETED',
    'Premium targeted',
    'Private briefs routed by brand filters',
  ),
  applied('APPLIED', 'Applied', 'Campaigns where you sent a pitch');

  const CampaignMode(this.apiValue, this.label, this.description);

  final String apiValue;
  final String label;
  final String description;
}

class CampaignPage {
  const CampaignPage({required this.campaigns, required this.meta});

  final List<CampaignRecord> campaigns;
  final CampaignPageMeta meta;

  factory CampaignPage.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) != null && _list(json['data']) == null
        ? _record(json['data'])!
        : json;
    final items = _list(payload['data']) ?? _list(payload['items']) ?? const [];

    return CampaignPage(
      campaigns: items
          .map(CampaignRecord.fromJson)
          .whereType<CampaignRecord>()
          .toList(),
      meta: CampaignPageMeta.fromJson(_record(payload['meta'])),
    );
  }
}

class CampaignPageMeta {
  const CampaignPageMeta({
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  final int total;
  final int page;
  final int limit;
  final int totalPages;

  bool get hasMore => page < totalPages;

  factory CampaignPageMeta.fromJson(Map<String, Object?>? json) =>
      CampaignPageMeta(
        total: _int(json?['total']),
        page: _int(json?['page'], fallback: 1),
        limit: _int(json?['limit'], fallback: 20),
        totalPages: _int(json?['totalPages'], fallback: 1),
      );
}

class CampaignRecord {
  const CampaignRecord({
    required this.id,
    required this.title,
    required this.slug,
    required this.description,
    required this.status,
    required this.type,
    required this.typeLabel,
    required this.brand,
    required this.brandUsername,
    required this.currency,
    required this.budgetLabel,
    required this.applicationWindow,
    required this.daysRemaining,
    required this.acceptedCount,
    required this.maxCreators,
    required this.applicationCount,
    required this.viewCount,
    required this.shareCount,
    required this.requiredNiches,
    required this.targetCountries,
    required this.targetAgeGroups,
    required this.targetGenders,
    required this.targetPlatforms,
    required this.requiredContentTypes,
    required this.requiredLanguages,
    required this.tierRequirement,
    required this.matchScore,
    required this.hasApplied,
    required this.isPublic,
    required this.isFeatured,
    required this.deliverables,
    required this.dos,
    required this.donts,
    required this.createdAt,
    required this.updatedAt,
    this.brandLogoUrl,
    this.brandCoverImageUrl,
    this.campaignImageUrl,
    this.applicationDeadline,
    this.campaignStartDate,
    this.campaignEndDate,
    this.contentDeadline,
    this.minFollowers,
    this.maxFollowers,
    this.minEngagementRate,
    this.usageRights,
    this.product,
  });

  final String id;
  final String title;
  final String slug;
  final String description;
  final String status;
  final String type;
  final String typeLabel;
  final String brand;
  final String brandUsername;
  final String? brandLogoUrl;
  final String? brandCoverImageUrl;
  final String? campaignImageUrl;
  final String currency;
  final String budgetLabel;
  final String applicationWindow;
  final int? daysRemaining;
  final int acceptedCount;
  final int maxCreators;
  final int applicationCount;
  final int viewCount;
  final int shareCount;
  final List<String> requiredNiches;
  final List<String> targetCountries;
  final List<String> targetAgeGroups;
  final List<String> targetGenders;
  final List<String> targetPlatforms;
  final List<String> requiredContentTypes;
  final List<String> requiredLanguages;
  final String tierRequirement;
  final int matchScore;
  final bool hasApplied;
  final bool isPublic;
  final bool isFeatured;
  final CampaignDeliverables deliverables;
  final List<String> dos;
  final List<String> donts;
  final DateTime? applicationDeadline;
  final DateTime? campaignStartDate;
  final DateTime? campaignEndDate;
  final DateTime? contentDeadline;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final int? minFollowers;
  final int? maxFollowers;
  final num? minEngagementRate;
  final String? usageRights;
  final CampaignProduct? product;

  int get spotsOpen => (maxCreators - applicationCount).clamp(0, maxCreators);

  double get applicantPercent {
    if (maxCreators <= 0) return 0;
    return (applicationCount / maxCreators).clamp(0, 1);
  }

  CampaignRecord copyWith({bool? hasApplied}) => CampaignRecord(
    id: id,
    title: title,
    slug: slug,
    description: description,
    status: status,
    type: type,
    typeLabel: typeLabel,
    brand: brand,
    brandUsername: brandUsername,
    brandLogoUrl: brandLogoUrl,
    brandCoverImageUrl: brandCoverImageUrl,
    campaignImageUrl: campaignImageUrl,
    currency: currency,
    budgetLabel: budgetLabel,
    applicationWindow: applicationWindow,
    daysRemaining: daysRemaining,
    acceptedCount: acceptedCount,
    maxCreators: maxCreators,
    applicationCount: applicationCount,
    viewCount: viewCount,
    shareCount: shareCount,
    requiredNiches: requiredNiches,
    targetCountries: targetCountries,
    targetAgeGroups: targetAgeGroups,
    targetGenders: targetGenders,
    targetPlatforms: targetPlatforms,
    requiredContentTypes: requiredContentTypes,
    requiredLanguages: requiredLanguages,
    tierRequirement: tierRequirement,
    matchScore: matchScore,
    hasApplied: hasApplied ?? this.hasApplied,
    isPublic: isPublic,
    isFeatured: isFeatured,
    deliverables: deliverables,
    dos: dos,
    donts: donts,
    applicationDeadline: applicationDeadline,
    campaignStartDate: campaignStartDate,
    campaignEndDate: campaignEndDate,
    contentDeadline: contentDeadline,
    createdAt: createdAt,
    updatedAt: updatedAt,
    minFollowers: minFollowers,
    maxFollowers: maxFollowers,
    minEngagementRate: minEngagementRate,
    usageRights: usageRights,
    product: product,
  );

  static CampaignRecord? fromJson(Object? input) {
    final json = _unwrapData(input);
    if (json == null) return null;

    final brandProfile = _record(json['brandProfile']);
    final deliverablePayload = _parseDeliverables(
      json['deliverablesDescription'],
    );
    final products = _list(json['products']);
    final productRecord = products?.isNotEmpty == true
        ? _record(products!.first)
        : null;
    final productName =
        _string(json['productName']) ??
        _string(deliverablePayload['productName']) ??
        _string(productRecord?['productName']);
    final productDescription =
        _string(json['productDescription']) ??
        _string(deliverablePayload['productDescription']) ??
        _string(productRecord?['productDescription']);
    final productImageUrl =
        _displayUrl(json['productImageUrl']) ??
        _displayUrl(deliverablePayload['productImageUrl']) ??
        _displayUrl(productRecord?['productImageUrl']);
    final hasProduct =
        _bool(json['hasProduct']) ||
        productName != null ||
        productDescription != null ||
        productImageUrl != null;
    final applicationDeadline = _date(json['applicationDeadline']);
    final maxCreators = _int(json['maxCreators'], fallback: 1);
    final applicationCount = _int(
      json['applicationCount'],
      fallback: _int(_record(json['_count'])?['applications']),
    );

    return CampaignRecord(
      id: _string(json['id']) ?? '',
      title: _string(json['title']) ?? 'Untitled campaign',
      slug: _string(json['slug']) ?? '',
      description: _string(json['description']) ?? '',
      status: _string(json['status']) ?? 'OPEN',
      type: _string(json['type']) ?? 'SPONSORED_POST',
      typeLabel: _campaignTypeLabel(_string(json['type'])),
      brand: _string(brandProfile?['companyName']) ?? 'Brand',
      brandUsername: _string(brandProfile?['username']) ?? 'brand',
      brandLogoUrl: _displayUrl(brandProfile?['logoUrl']),
      brandCoverImageUrl: _displayUrl(brandProfile?['coverImageUrl']),
      campaignImageUrl: _displayUrl(json['campaignImageUrl']),
      currency: _string(json['currency']) ?? 'INR',
      budgetLabel: _budgetLabel(
        _num(json['budgetMin']),
        _num(json['budgetMax']),
        _string(json['currency']) ?? 'INR',
      ),
      applicationWindow: _applicationWindow(applicationDeadline),
      daysRemaining: _daysRemaining(applicationDeadline),
      acceptedCount: _int(json['acceptedCount']),
      maxCreators: maxCreators,
      applicationCount: applicationCount,
      viewCount: _int(json['viewCount']),
      shareCount: _int(json['shareCount']),
      requiredNiches: _stringList(json['requiredNiches']),
      targetCountries: _stringList(json['targetCountries']),
      targetAgeGroups: _stringList(json['targetAgeGroups']),
      targetGenders: _stringList(json['targetGenders']),
      targetPlatforms: _stringList(json['targetPlatforms']),
      requiredContentTypes: _stringList(json['requiredContentTypes']),
      requiredLanguages: _stringList(json['requiredLanguages']),
      tierRequirement: _string(json['tierRequirement']) ?? 'ANY',
      matchScore: _int(json['matchScore']),
      hasApplied: _bool(json['hasApplied']),
      isPublic: _bool(json['isPublic'], fallback: true),
      isFeatured: _bool(json['isFeatured']),
      deliverables: CampaignDeliverables.fromJson(json),
      dos: _stringList(json['dos']).isNotEmpty
          ? _stringList(json['dos'])
          : _stringList(deliverablePayload['dos']),
      donts: _stringList(json['donts']).isNotEmpty
          ? _stringList(json['donts'])
          : _stringList(deliverablePayload['donts']),
      applicationDeadline: applicationDeadline,
      campaignStartDate: _date(json['campaignStartDate']),
      campaignEndDate: _date(json['campaignEndDate']),
      contentDeadline: _date(json['contentDeadline']),
      createdAt: _date(json['createdAt']),
      updatedAt: _date(json['updatedAt']),
      minFollowers: _intOrNull(json['minFollowers']),
      maxFollowers: _intOrNull(json['maxFollowers']),
      minEngagementRate: _num(json['minEngagementRate']),
      usageRights: _string(json['usageRights']),
      product: hasProduct
          ? CampaignProduct(
              name:
                  productName ??
                  '${_string(brandProfile?['companyName']) ?? 'Brand'} product kit',
              description:
                  productDescription ??
                  'Product details are attached to this campaign.',
              imageUrl: productImageUrl,
            )
          : null,
    );
  }
}

class CampaignDeliverables {
  const CampaignDeliverables({
    required this.reels,
    required this.posts,
    required this.stories,
    required this.videos,
  });

  final int reels;
  final int posts;
  final int stories;
  final int videos;

  int get total => reels + posts + stories + videos;

  factory CampaignDeliverables.fromJson(Map<String, Object?> json) =>
      CampaignDeliverables(
        reels: _int(json['numberOfReels']),
        posts: _int(json['numberOfPosts']),
        stories: _int(json['numberOfStories']),
        videos: _int(json['numberOfVideos']),
      );
}

class CampaignProduct {
  const CampaignProduct({
    required this.name,
    required this.description,
    this.imageUrl,
  });

  final String name;
  final String description;
  final String? imageUrl;
}

class CampaignPitch {
  const CampaignPitch({
    required this.pitchMessage,
    this.proposedRate,
    this.currency = 'INR',
    this.portfolioUrls = const [],
  });

  final String pitchMessage;
  final num? proposedRate;
  final String currency;
  final List<String> portfolioUrls;

  Map<String, dynamic> toJson() => {
    'pitchMessage': pitchMessage.trim(),
    if (proposedRate != null) 'proposedRate': proposedRate,
    'currency': currency,
    'portfolioUrls': portfolioUrls,
  };
}

class CampaignApplication {
  const CampaignApplication({required this.id, required this.status});

  final String id;
  final String status;

  factory CampaignApplication.fromJson(Map<String, dynamic> json) {
    final payload = _unwrapData(json) ?? json;
    return CampaignApplication(
      id: _string(payload['id']) ?? '',
      status: _string(payload['status']) ?? 'PENDING',
    );
  }
}

Map<String, Object?>? _unwrapData(Object? input) {
  final record = _record(input);
  if (record == null) return null;
  return _record(record['data']) ?? record;
}

Map<String, Object?>? _record(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) return value.map((key, value) => MapEntry('$key', value));
  return null;
}

List<Object?>? _list(Object? value) => value is List ? value : null;

String? _string(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

bool _bool(Object? value, {bool fallback = false}) {
  if (value is bool) return value;
  if (value is String) {
    final normalized = value.trim().toLowerCase();
    if (normalized == 'true') return true;
    if (normalized == 'false') return false;
  }
  return fallback;
}

num? _num(Object? value) {
  if (value is num) return value;
  if (value is String) return num.tryParse(value);
  return null;
}

int _int(Object? value, {int fallback = 0}) =>
    _num(value)?.truncate() ?? fallback;

int? _intOrNull(Object? value) => _num(value)?.truncate();

DateTime? _date(Object? value) {
  final text = _string(value);
  if (text == null) return null;
  return DateTime.tryParse(text)?.toLocal();
}

List<String> _stringList(Object? value) => (_list(value) ?? const [])
    .map(_string)
    .whereType<String>()
    .where((item) => item.isNotEmpty)
    .toList();

Map<String, Object?> _parseDeliverables(Object? value) {
  final direct = _record(value);
  if (direct != null) return direct;
  final text = _string(value);
  if (text == null) return const {};
  try {
    return _record(jsonDecode(text)) ?? const {};
  } on FormatException {
    return const {};
  }
}

String? _displayUrl(Object? value) {
  final text = _string(value);
  if (text == null) return null;
  return text.replaceFirst(RegExp(r'[?#].*$'), '');
}

String _campaignTypeLabel(String? type) {
  switch (type) {
    case 'SPONSORED_POST':
      return 'Paid';
    case 'PRODUCT_REVIEW':
      return 'Product review';
    case 'BRAND_AMBASSADOR':
      return 'Ambassador';
    case 'AFFILIATE':
      return 'Barter';
    case 'GIVEAWAY':
      return 'Giveaway';
    case 'EVENT_COVERAGE':
      return 'Event coverage';
    case 'LONG_TERM_PARTNERSHIP':
      return 'Long-term';
    case 'UGC':
      return 'UGC';
    case 'TAKEOVER':
      return 'Takeover';
    case 'CO_CREATION':
      return 'Co-creation';
    case 'SPEAKING_ENGAGEMENT':
      return 'Speaking';
  }
  return _titleCase(type ?? 'Campaign');
}

String _budgetLabel(num? min, num? max, String currency) {
  if (min == null && max == null) return 'On application';
  final formattedMin = min == null ? null : _compactCurrency(min);
  final formattedMax = max == null ? null : _compactCurrency(max);
  if (formattedMin != null && formattedMax != null) {
    return '$currency $formattedMin-$formattedMax';
  }
  return '$currency ${formattedMin ?? formattedMax}';
}

String _compactCurrency(num value) {
  final intValue = value.truncate();
  if (intValue >= 100000) return '${(intValue / 100000).toStringAsFixed(1)}L';
  if (intValue >= 1000) return '${(intValue / 1000).toStringAsFixed(1)}k';
  return '$intValue';
}

String _applicationWindow(DateTime? deadline) {
  final days = _daysRemaining(deadline);
  if (days == null) return 'No deadline set';
  if (days <= 0) return 'Application closed';
  return 'Closes in $days day${days == 1 ? '' : 's'}';
}

int? _daysRemaining(DateTime? deadline) {
  if (deadline == null) return null;
  final diff = deadline.difference(DateTime.now());
  return diff.inHours <= 0 ? 0 : (diff.inHours / 24).ceil();
}

String titleCaseValue(String value) => _titleCase(value);

String _titleCase(String value) => value
    .toLowerCase()
    .split(RegExp(r'[_\s-]+'))
    .where((part) => part.isNotEmpty)
    .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
    .join(' ');
