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
    this.engagementRate,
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
  final num? engagementRate;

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
      engagementRate:
          _numberOrNull(creator?['avgEngagementRate']) ??
          _numberOrNull(primarySocial?['engagementRate']),
      createdAt: DateTime.tryParse(_string(json['createdAt']) ?? ''),
    );
  }
}

Map<String, Object?>? _record(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) {
    return value.map((key, value) => MapEntry('$key', value));
  }
  return null;
}

List<Object?>? _list(Object? value) => value is List ? value : null;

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
