import 'dart:convert';

class WorkspaceSnapshot {
  const WorkspaceSnapshot({
    required this.overview,
    required this.activity,
    required this.performance,
  });

  final WorkspaceOverview overview;
  final WorkspaceActivity activity;
  final CampaignPerformance performance;
}

class WorkspaceOverview {
  const WorkspaceOverview({
    required this.campaigns,
    required this.applications,
    required this.health,
  });

  final WorkspaceCampaignStats campaigns;
  final WorkspaceApplicationStats applications;
  final WorkspaceHealthScore health;

  factory WorkspaceOverview.empty() => const WorkspaceOverview(
    campaigns: WorkspaceCampaignStats.empty(),
    applications: WorkspaceApplicationStats.empty(),
    health: WorkspaceHealthScore.empty(),
  );

  factory WorkspaceOverview.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    return WorkspaceOverview(
      campaigns: WorkspaceCampaignStats.fromJson(
        _record(payload['campaigns']) ?? const {},
      ),
      applications: WorkspaceApplicationStats.fromJson(
        _record(payload['applications']) ?? const {},
      ),
      health: WorkspaceHealthScore.fromJson(
        _record(payload['health']) ?? const {},
      ),
    );
  }
}

class WorkspaceCampaignStats {
  const WorkspaceCampaignStats({
    required this.live,
    required this.draft,
    required this.paused,
    required this.closed,
    required this.totalCreatorSlots,
    required this.reservedBudgetMin,
    required this.reservedBudgetMax,
    required this.currency,
  });

  const WorkspaceCampaignStats.empty()
    : live = 0,
      draft = 0,
      paused = 0,
      closed = 0,
      totalCreatorSlots = 0,
      reservedBudgetMin = 0,
      reservedBudgetMax = 0,
      currency = 'INR';

  final int live;
  final int draft;
  final int paused;
  final int closed;
  final int totalCreatorSlots;
  final num reservedBudgetMin;
  final num reservedBudgetMax;
  final String currency;

  factory WorkspaceCampaignStats.fromJson(Map<String, Object?> json) =>
      WorkspaceCampaignStats(
        live: _count(json['live']),
        draft: _count(json['draft']),
        paused: _count(json['paused']),
        closed: _count(json['closed']),
        totalCreatorSlots: _count(json['totalCreatorSlots']),
        reservedBudgetMin: _number(json['reservedBudgetMin']),
        reservedBudgetMax: _number(json['reservedBudgetMax']),
        currency: _string(json['currency']) ?? 'INR',
      );
}

class WorkspaceApplicationStats {
  const WorkspaceApplicationStats({
    required this.pending,
    required this.accepted,
    required this.rejected,
    required this.total,
  });

  const WorkspaceApplicationStats.empty()
    : pending = 0,
      accepted = 0,
      rejected = 0,
      total = 0;

  final int pending;
  final int accepted;
  final int rejected;
  final int total;

  factory WorkspaceApplicationStats.fromJson(Map<String, Object?> json) {
    final pending = _count(json['pending']);
    final accepted = _count(json['accepted']);
    final rejected = _count(json['rejected']);
    return WorkspaceApplicationStats(
      pending: pending,
      accepted: accepted,
      rejected: rejected,
      total: _count(json['total'], pending + accepted + rejected),
    );
  }
}

class WorkspaceHealthScore {
  const WorkspaceHealthScore({
    required this.overallScore,
    required this.briefQuality,
    required this.budgetClarity,
    required this.approvalSpeed,
    required this.briefQualityReason,
    required this.budgetClarityReason,
    required this.approvalSpeedReason,
  });

  const WorkspaceHealthScore.empty()
    : overallScore = 0,
      briefQuality = 0,
      budgetClarity = 0,
      approvalSpeed = 0,
      briefQualityReason = 'No campaign data yet.',
      budgetClarityReason = 'No campaign budgets yet.',
      approvalSpeedReason = 'No applications reviewed yet.';

  final int overallScore;
  final int briefQuality;
  final int budgetClarity;
  final int approvalSpeed;
  final String briefQualityReason;
  final String budgetClarityReason;
  final String approvalSpeedReason;

  factory WorkspaceHealthScore.fromJson(Map<String, Object?> json) =>
      WorkspaceHealthScore(
        overallScore: _count(json['overallScore']),
        briefQuality: _count(json['briefQuality']),
        budgetClarity: _count(json['budgetClarity']),
        approvalSpeed: _count(json['approvalSpeed']),
        briefQualityReason:
            _string(json['briefQualityReason']) ?? 'No campaign data yet.',
        budgetClarityReason:
            _string(json['budgetClarityReason']) ?? 'No campaign budgets yet.',
        approvalSpeedReason:
            _string(json['approvalSpeedReason']) ??
            'No applications reviewed yet.',
      );
}

class WorkspaceActivity {
  const WorkspaceActivity({required this.items});

  final List<WorkspaceActivityEntry> items;

  factory WorkspaceActivity.empty() => const WorkspaceActivity(items: []);

  factory WorkspaceActivity.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    final rawItems = _list(payload['activities']) ?? const [];
    return WorkspaceActivity(
      items: rawItems
          .map(WorkspaceActivityEntry.fromJson)
          .whereType<WorkspaceActivityEntry>()
          .toList(),
    );
  }
}

class WorkspaceActivityEntry {
  const WorkspaceActivityEntry({
    required this.id,
    required this.event,
    required this.label,
    required this.createdAt,
  });

  final String id;
  final String event;
  final String label;
  final DateTime? createdAt;

  static WorkspaceActivityEntry? fromJson(Object? input) {
    final json = _record(input);
    if (json == null) return null;
    return WorkspaceActivityEntry(
      id: _string(json['id']) ?? 'activity-${json.hashCode}',
      event: _string(json['event']) ?? 'CAMPAIGN_CREATED',
      label: _string(json['label']) ?? 'Workspace activity recorded',
      createdAt: DateTime.tryParse(_string(json['createdAt']) ?? ''),
    );
  }
}

class CampaignPerformance {
  const CampaignPerformance({
    required this.days,
    required this.dailyApplications,
    required this.perCampaign,
    required this.summary,
  });

  final int days;
  final List<DailyApplicationPoint> dailyApplications;
  final List<CampaignPerformanceSummary> perCampaign;
  final CampaignPerformanceTotals summary;

  factory CampaignPerformance.empty() => const CampaignPerformance(
    days: 30,
    dailyApplications: [],
    perCampaign: [],
    summary: CampaignPerformanceTotals.empty(),
  );

  factory CampaignPerformance.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    final rawDaily = _list(payload['dailyApplications']) ?? const [];
    final rawCampaigns = _list(payload['perCampaign']) ?? const [];
    return CampaignPerformance(
      days: _count(payload['days'], 30),
      dailyApplications: rawDaily
          .map(DailyApplicationPoint.fromJson)
          .whereType<DailyApplicationPoint>()
          .toList(),
      perCampaign: rawCampaigns
          .map(CampaignPerformanceSummary.fromJson)
          .whereType<CampaignPerformanceSummary>()
          .toList(),
      summary: CampaignPerformanceTotals.fromJson(
        _record(payload['summary']) ?? const {},
      ),
    );
  }
}

class DailyApplicationPoint {
  const DailyApplicationPoint({required this.date, required this.count});

  final DateTime? date;
  final int count;

  static DailyApplicationPoint? fromJson(Object? input) {
    final json = _record(input);
    if (json == null) return null;
    return DailyApplicationPoint(
      date: DateTime.tryParse(_string(json['date']) ?? ''),
      count: _count(json['count']),
    );
  }
}

class CampaignPerformanceSummary {
  const CampaignPerformanceSummary({
    required this.campaignId,
    required this.title,
    required this.status,
    required this.applicationsInPeriod,
    required this.totalApplications,
    required this.pendingApplications,
    required this.acceptedApplications,
  });

  final String campaignId;
  final String title;
  final String status;
  final int applicationsInPeriod;
  final int totalApplications;
  final int pendingApplications;
  final int acceptedApplications;

  static CampaignPerformanceSummary? fromJson(Object? input) {
    final json = _record(input);
    if (json == null) return null;
    return CampaignPerformanceSummary(
      campaignId: _string(json['campaignId']) ?? 'campaign-${json.hashCode}',
      title: _string(json['title']) ?? 'Untitled campaign',
      status: _string(json['status']) ?? 'DRAFT',
      applicationsInPeriod: _count(json['applicationsInPeriod']),
      totalApplications: _count(json['totalApplications']),
      pendingApplications: _count(json['pendingApplications']),
      acceptedApplications: _count(json['acceptedApplications']),
    );
  }
}

class CampaignPerformanceTotals {
  const CampaignPerformanceTotals({
    required this.totalApplications,
    required this.avgPerDay,
    required this.peakDay,
    required this.peakCount,
  });

  const CampaignPerformanceTotals.empty()
    : totalApplications = 0,
      avgPerDay = 0,
      peakDay = null,
      peakCount = 0;

  final int totalApplications;
  final num avgPerDay;
  final DateTime? peakDay;
  final int peakCount;

  factory CampaignPerformanceTotals.fromJson(Map<String, Object?> json) =>
      CampaignPerformanceTotals(
        totalApplications: _count(json['totalApplications']),
        avgPerDay: _number(json['avgPerDay']),
        peakDay: DateTime.tryParse(_string(json['peakDay']) ?? ''),
        peakCount: _count(json['peakCount']),
      );
}

class WorkspaceCampaignDraft {
  const WorkspaceCampaignDraft({
    required this.title,
    required this.type,
    required this.description,
    required this.numberOfReels,
    required this.numberOfStories,
    required this.numberOfPosts,
    required this.numberOfVideos,
    required this.maxCreators,
    required this.applicationWindowDays,
    required this.isPublic,
    required this.deliverableDos,
    required this.deliverableDonts,
    this.contentType = 'Creation + posting',
    this.budgetMax,
    this.minFollowers,
    this.tierRequirement,
    this.requiredNiches = const [],
    this.targetPlatforms = const [],
    this.requiredContentTypes = const [],
    this.requiredLanguages = const [],
    this.targetCountries = const [],
    this.targetGenders = const [],
    this.targetAgeGroups = const [],
    this.exclusivityRequired = false,
    this.exclusivityDurationDays,
    this.campaignEndDate,
    this.contentDeadline,
    this.productName,
    this.productDescription,
    this.productImageUrl,
    this.campaignImageUrl,
    this.matchScore = 80,
  });

  final String title;
  final String type;
  final String description;
  final int numberOfReels;
  final int numberOfStories;
  final int numberOfPosts;
  final int numberOfVideos;
  final int maxCreators;
  final int applicationWindowDays;
  final bool isPublic;
  final List<String> deliverableDos;
  final List<String> deliverableDonts;
  final String contentType;
  final num? budgetMax;
  final int? minFollowers;
  final String? tierRequirement;
  final List<String> requiredNiches;
  final List<String> targetPlatforms;
  final List<String> requiredContentTypes;
  final List<String> requiredLanguages;
  final List<String> targetCountries;
  final List<String> targetGenders;
  final List<String> targetAgeGroups;
  final bool exclusivityRequired;
  final int? exclusivityDurationDays;
  final DateTime? campaignEndDate;
  final DateTime? contentDeadline;
  final String? productName;
  final String? productDescription;
  final String? productImageUrl;
  final String? campaignImageUrl;
  final int matchScore;

  bool get hasProduct =>
      _hasText(productName) ||
      _hasText(productDescription) ||
      _hasText(productImageUrl);

  Map<String, dynamic> toJson() {
    final productImage = _cleanOrNull(productImageUrl);
    return _dropNulls({
      'title': title.trim(),
      'type': type,
      'description': description.trim(),
      'numberOfReels': numberOfReels,
      'numberOfStories': numberOfStories,
      'numberOfPosts': numberOfPosts,
      'numberOfVideos': numberOfVideos > 0 ? 1 : null,
      'maxCreators': maxCreators,
      'minFollowers': minFollowers,
      'budgetMax': budgetMax,
      'currency': 'INR',
      'isPublic': isPublic,
      'targetGenders': targetGenders,
      'targetAgeGroups': targetAgeGroups,
      'requiredNiches': requiredNiches,
      'targetCountries': targetCountries,
      'applicationDeadline': DateTime.now()
          .add(Duration(days: applicationWindowDays))
          .toUtc()
          .toIso8601String(),
      'tierRequirement': _cleanOrNull(tierRequirement),
      'targetPlatforms': targetPlatforms.isEmpty ? null : targetPlatforms,
      'requiredContentTypes': requiredContentTypes.isEmpty
          ? null
          : requiredContentTypes,
      'requiredLanguages': requiredLanguages.isEmpty ? null : requiredLanguages,
      'exclusivityRequired': exclusivityRequired,
      'exclusivityDurationDays': exclusivityRequired
          ? exclusivityDurationDays
          : null,
      'campaignEndDate': campaignEndDate?.toUtc().toIso8601String(),
      'contentDeadline': contentDeadline?.toUtc().toIso8601String(),
      'hasProduct': hasProduct,
      'productName': _cleanOrNull(productName),
      'productDescription': _cleanOrNull(productDescription),
      'productImageUrl': productImage,
      'campaignImageUrl': _cleanOrNull(campaignImageUrl),
      'deliverablesDescription': _deliverablesDescription(productImage),
      'matchScore': matchScore,
    });
  }

  String _deliverablesDescription(String? productImage) {
    final payload = <String, dynamic>{
      'dos': deliverableDos,
      'donts': deliverableDonts,
      'contentType': contentType,
      if (hasProduct) 'productName': _cleanOrNull(productName),
      if (hasProduct) 'productDescription': _cleanOrNull(productDescription),
      if (hasProduct) 'productImageUrl': productImage,
    };
    return _jsonEncode(payload);
  }
}

class WorkspaceCampaignApplication {
  const WorkspaceCampaignApplication({
    required this.id,
    required this.status,
    required this.creatorName,
    required this.creatorHandle,
    required this.createdAt,
    this.avatarUrl,
    this.headline,
    this.primaryPlatform,
    this.pitchMessage,
    this.proposedRate,
    this.currency,
    this.followersCount,
    this.reachCount,
    this.engagementRate,
    this.avgRating,
    this.city,
    this.country,
    this.careerTier,
    this.niches = const [],
  });

  final String id;
  final String status;
  final String creatorName;
  final String creatorHandle;
  final DateTime? createdAt;
  final String? avatarUrl;
  final String? headline;
  final String? primaryPlatform;
  final String? pitchMessage;
  final num? proposedRate;
  final String? currency;
  final int? followersCount;
  final int? reachCount;
  final num? engagementRate;
  final num? avgRating;
  final String? city;
  final String? country;
  final String? careerTier;
  final List<String> niches;

  static WorkspaceCampaignApplication? fromJson(Object? input) {
    final json = _record(input);
    if (json == null) return null;

    final creator = _record(json['creatorProfile']);
    final user = _record(creator?['user']);
    final socialProfiles = _list(creator?['socialProfiles']) ?? const [];
    Map<String, Object?>? primarySocial;
    for (final socialProfile in socialProfiles) {
      primarySocial = _record(socialProfile);
      if (primarySocial != null) break;
    }

    final firstName = _string(user?['firstName']);
    final lastName = _string(user?['lastName']);
    final username = _string(user?['username']);
    final displayName = [
      firstName,
      lastName,
    ].whereType<String>().where((part) => part.isNotEmpty).join(' ');

    return WorkspaceCampaignApplication(
      id: _string(json['id']) ?? 'application-${json.hashCode}',
      status: _string(json['status']) ?? 'PENDING',
      creatorName: displayName.isNotEmpty
          ? displayName
          : username == null
          ? 'Creator'
          : '@$username',
      creatorHandle: username == null ? '' : '@$username',
      avatarUrl: _string(creator?['avatarUrl']) ?? _string(user?['avatarUrl']),
      headline:
          _string(creator?['headline']) ??
          _string(creator?['tagline']) ??
          _string(creator?['bio']),
      primaryPlatform:
          _string(creator?['primaryPlatform']) ??
          _string(primarySocial?['platform']),
      pitchMessage: _string(json['pitchMessage']),
      proposedRate: _numberOrNull(json['proposedRate']),
      currency: _string(json['currency']),
      followersCount:
          _countOrNull(creator?['totalFollowers']) ??
          _countOrNull(primarySocial?['followersCount']),
      reachCount:
          _countOrNull(creator?['totalReach']) ??
          _countOrNull(primarySocial?['reachEstimate']),
      engagementRate:
          _numberOrNull(creator?['avgEngagementRate']) ??
          _numberOrNull(primarySocial?['engagementRate']),
      avgRating: _numberOrNull(creator?['avgRating']),
      city: _string(creator?['city']),
      country: _string(creator?['country']) ?? _string(user?['country']),
      careerTier: _string(creator?['careerTier']),
      niches: _stringList(creator?['niches']),
      createdAt: DateTime.tryParse(_string(json['createdAt']) ?? ''),
    );
  }
}

class WorkspacePayouts {
  const WorkspacePayouts({
    required this.summary,
    required this.payouts,
    required this.nextCursor,
    required this.hasMore,
  });

  final WorkspacePayoutsSummary summary;
  final List<WorkspacePayoutRecord> payouts;
  final String? nextCursor;
  final bool hasMore;

  factory WorkspacePayouts.empty() => const WorkspacePayouts(
    summary: WorkspacePayoutsSummary.empty(),
    payouts: [],
    nextCursor: null,
    hasMore: false,
  );

  factory WorkspacePayouts.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    final rawPayouts = _list(payload['payouts']) ?? const [];
    return WorkspacePayouts(
      summary: WorkspacePayoutsSummary.fromJson(
        _record(payload['summary']) ?? const {},
      ),
      payouts: rawPayouts
          .map(WorkspacePayoutRecord.fromJson)
          .whereType<WorkspacePayoutRecord>()
          .toList(growable: false),
      nextCursor: _string(payload['nextCursor']),
      hasMore: _bool(payload['hasMore']),
    );
  }
}

class WorkspacePayoutsSummary {
  const WorkspacePayoutsSummary({
    required this.totalEscrowAmount,
    required this.scheduledCount,
    required this.heldCount,
    required this.reviewCount,
    required this.paidCount,
  });

  const WorkspacePayoutsSummary.empty()
    : totalEscrowAmount = 0,
      scheduledCount = 0,
      heldCount = 0,
      reviewCount = 0,
      paidCount = 0;

  final num totalEscrowAmount;
  final int scheduledCount;
  final int heldCount;
  final int reviewCount;
  final int paidCount;

  factory WorkspacePayoutsSummary.fromJson(Map<String, Object?> json) =>
      WorkspacePayoutsSummary(
        totalEscrowAmount: _number(json['totalEscrowAmount']),
        scheduledCount: _count(json['scheduledCount']),
        heldCount: _count(json['heldCount']),
        reviewCount: _count(json['reviewCount']),
        paidCount: _count(json['paidCount']),
      );
}

class WorkspacePayoutRecord {
  const WorkspacePayoutRecord({
    required this.id,
    required this.offerId,
    required this.title,
    required this.creatorName,
    required this.status,
    required this.direction,
    required this.dealValue,
    required this.brandTotalCost,
    required this.netPayout,
    required this.currency,
    required this.lastUpdatedAt,
    required this.nextAction,
    required this.isDisputed,
    required this.offerUrl,
    this.creatorHandle,
    this.creatorAvatarUrl,
    this.dueDate,
  });

  final String id;
  final String offerId;
  final String title;
  final String creatorName;
  final String? creatorHandle;
  final String? creatorAvatarUrl;
  final String status;
  final String direction;
  final num dealValue;
  final num brandTotalCost;
  final num netPayout;
  final String currency;
  final DateTime? dueDate;
  final DateTime? lastUpdatedAt;
  final String nextAction;
  final bool isDisputed;
  final String offerUrl;

  static WorkspacePayoutRecord? fromJson(Object? input) {
    final json = _record(input);
    if (json == null) return null;
    return WorkspacePayoutRecord(
      id: _string(json['id']) ?? 'payout-${json.hashCode}',
      offerId: _string(json['offerId']) ?? '',
      title: _string(json['title']) ?? 'Untitled offer',
      creatorName: _string(json['creatorName']) ?? 'Creator',
      creatorHandle: _string(json['creatorHandle']),
      creatorAvatarUrl: _string(json['creatorAvatarUrl']),
      status: _string(json['status']) ?? 'SCHEDULED',
      direction: _string(json['direction']) ?? 'HOLD',
      dealValue: _number(json['dealValue']),
      brandTotalCost: _number(json['brandTotalCost']),
      netPayout: _number(json['netPayout']),
      currency: _string(json['currency']) ?? 'INR',
      dueDate: _date(json['dueDate']),
      lastUpdatedAt: _date(json['lastUpdatedAt']),
      nextAction: _string(json['nextAction']) ?? 'Open this offer for details.',
      isDisputed: _bool(json['isDisputed']),
      offerUrl: _string(json['offerUrl']) ?? '',
    );
  }
}

class WorkspaceSettings {
  const WorkspaceSettings({
    required this.workspaceId,
    required this.notificationPreferences,
    this.updatedAt,
  });

  final String workspaceId;
  final WorkspaceNotificationPreferences notificationPreferences;
  final DateTime? updatedAt;

  factory WorkspaceSettings.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    return WorkspaceSettings(
      workspaceId: _string(payload['workspaceId']) ?? '',
      notificationPreferences: WorkspaceNotificationPreferences.fromJson(
        _record(payload['notificationPreferences']) ?? const {},
      ),
      updatedAt: _date(payload['updatedAt']),
    );
  }
}

class WorkspaceNotificationPreferences {
  const WorkspaceNotificationPreferences({
    required this.creatorApprovalAlerts,
    required this.messageMentions,
    required this.offerContractUpdates,
    required this.deliverableReview,
    required this.paymentRiskAlerts,
    required this.premiumIntentTeasers,
    required this.weeklyBrandDigest,
  });

  const WorkspaceNotificationPreferences.defaults()
    : creatorApprovalAlerts = true,
      messageMentions = true,
      offerContractUpdates = true,
      deliverableReview = true,
      paymentRiskAlerts = true,
      premiumIntentTeasers = true,
      weeklyBrandDigest = false;

  final bool creatorApprovalAlerts;
  final bool messageMentions;
  final bool offerContractUpdates;
  final bool deliverableReview;
  final bool paymentRiskAlerts;
  final bool premiumIntentTeasers;
  final bool weeklyBrandDigest;

  int get enabledCount => [
    creatorApprovalAlerts,
    messageMentions,
    offerContractUpdates,
    deliverableReview,
    paymentRiskAlerts,
    premiumIntentTeasers,
    weeklyBrandDigest,
  ].where((enabled) => enabled).length;

  factory WorkspaceNotificationPreferences.fromJson(Map<String, Object?> json) {
    const defaults = WorkspaceNotificationPreferences.defaults();
    return WorkspaceNotificationPreferences(
      creatorApprovalAlerts: _boolOrDefault(
        json['creatorApprovalAlerts'],
        defaults.creatorApprovalAlerts,
      ),
      messageMentions: _boolOrDefault(
        json['messageMentions'],
        defaults.messageMentions,
      ),
      offerContractUpdates: _boolOrDefault(
        json['offerContractUpdates'],
        defaults.offerContractUpdates,
      ),
      deliverableReview: _boolOrDefault(
        json['deliverableReview'],
        defaults.deliverableReview,
      ),
      paymentRiskAlerts: _boolOrDefault(
        json['paymentRiskAlerts'],
        defaults.paymentRiskAlerts,
      ),
      premiumIntentTeasers: _boolOrDefault(
        json['premiumIntentTeasers'],
        defaults.premiumIntentTeasers,
      ),
      weeklyBrandDigest: _boolOrDefault(
        json['weeklyBrandDigest'],
        defaults.weeklyBrandDigest,
      ),
    );
  }

  WorkspaceNotificationPreferences copyWith({
    bool? creatorApprovalAlerts,
    bool? messageMentions,
    bool? offerContractUpdates,
    bool? deliverableReview,
    bool? paymentRiskAlerts,
    bool? premiumIntentTeasers,
    bool? weeklyBrandDigest,
  }) => WorkspaceNotificationPreferences(
    creatorApprovalAlerts: creatorApprovalAlerts ?? this.creatorApprovalAlerts,
    messageMentions: messageMentions ?? this.messageMentions,
    offerContractUpdates: offerContractUpdates ?? this.offerContractUpdates,
    deliverableReview: deliverableReview ?? this.deliverableReview,
    paymentRiskAlerts: paymentRiskAlerts ?? this.paymentRiskAlerts,
    premiumIntentTeasers: premiumIntentTeasers ?? this.premiumIntentTeasers,
    weeklyBrandDigest: weeklyBrandDigest ?? this.weeklyBrandDigest,
  );

  Map<String, dynamic> toJson() => {
    'creatorApprovalAlerts': creatorApprovalAlerts,
    'messageMentions': messageMentions,
    'offerContractUpdates': offerContractUpdates,
    'deliverableReview': deliverableReview,
    'paymentRiskAlerts': paymentRiskAlerts,
    'premiumIntentTeasers': premiumIntentTeasers,
    'weeklyBrandDigest': weeklyBrandDigest,
  };
}

Map<String, Object?>? _record(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) {
    return value.map((key, value) => MapEntry('$key', value));
  }
  return null;
}

List<Object?>? _list(Object? value) => value is List ? value : null;

List<String> _stringList(Object? value) {
  final list = _list(value);
  if (list == null) return const [];
  return list.map(_string).whereType<String>().toList();
}

String? _string(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

int _count(Object? first, [Object? second]) {
  for (final value in [first, second]) {
    if (value is int) return value < 0 ? 0 : value;
    if (value is num) return value < 0 ? 0 : value.truncate();
    if (value is String) {
      final parsed = num.tryParse(value);
      if (parsed != null) return parsed < 0 ? 0 : parsed.truncate();
    }
  }
  return 0;
}

int? _countOrNull(Object? value) {
  if (value is int) return value < 0 ? 0 : value;
  if (value is num) return value < 0 ? 0 : value.truncate();
  if (value is String) {
    final parsed = num.tryParse(value);
    if (parsed != null) return parsed < 0 ? 0 : parsed.truncate();
  }
  return null;
}

num _number(Object? value) {
  if (value is num) return value < 0 ? 0 : value;
  if (value is String) {
    final parsed = num.tryParse(value);
    if (parsed != null) return parsed < 0 ? 0 : parsed;
  }
  return 0;
}

num? _numberOrNull(Object? value) {
  if (value is num) return value < 0 ? 0 : value;
  if (value is String) {
    final parsed = num.tryParse(value);
    if (parsed != null) return parsed < 0 ? 0 : parsed;
  }
  return null;
}

bool _bool(Object? value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) return value.toLowerCase() == 'true';
  return false;
}

bool _boolOrDefault(Object? value, bool fallback) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final normalized = value.toLowerCase();
    if (normalized == 'true') return true;
    if (normalized == 'false') return false;
  }
  return fallback;
}

DateTime? _date(Object? value) {
  final raw = _string(value);
  if (raw == null) return null;
  return DateTime.tryParse(raw)?.toLocal();
}

String _jsonEncode(Object? value) => jsonEncode(value);

String? _cleanOrNull(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

bool _hasText(String? value) => _cleanOrNull(value) != null;

Map<String, dynamic> _dropNulls(Map<String, dynamic> value) => {
  for (final entry in value.entries)
    if (entry.value != null) entry.key: entry.value,
};
