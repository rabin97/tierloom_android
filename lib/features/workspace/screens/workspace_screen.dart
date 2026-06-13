import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import '../data/workspace_api_service.dart';
import '../data/workspace_models.dart';
import '../utils/workspace_helpers.dart';
import 'campaign_board_content.dart';
import 'workspace_applications_content.dart';
import 'workspace_settings_content.dart';
import 'workspace_wallet_payouts_content.dart';
import '../../shortlist/screens/creator_shortlist_content.dart';

class WorkspaceScreen extends StatefulWidget {
  const WorkspaceScreen({super.key, WorkspaceRepository? repository})
    : _repository = repository;

  final WorkspaceRepository? _repository;

  @override
  State<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends State<WorkspaceScreen> {
  late final WorkspaceRepository _repository =
      widget._repository ?? WorkspaceApiService();

  WorkspaceSnapshot? _snapshot;
  bool _isLoading = true;
  String? _error;
  String _activeSection = 'Overview';

  @override
  void initState() {
    super.initState();
    _loadWorkspace();
  }

  @override
  void dispose() {
    if (widget._repository == null) _repository.close();
    super.dispose();
  }

  Future<void> _loadWorkspace() async {
    final workspaceId = workspaceIdFor(authSessionStore.user);
    if (workspaceId.isEmpty) {
      setState(() {
        _isLoading = false;
        _error = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final overview = await _repository.fetchOverview(workspaceId);
      final results = await Future.wait<Object>([
        _repository
            .fetchActivity(workspaceId)
            .catchError((_) => WorkspaceActivity.empty()),
        _repository
            .fetchCampaignPerformance(workspaceId)
            .catchError((_) => CampaignPerformance.empty()),
      ]);
      if (!mounted) return;
      setState(() {
        _snapshot = WorkspaceSnapshot(
          overview: overview,
          activity: results[0] as WorkspaceActivity,
          performance: results[1] as CampaignPerformance,
        );
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = workspaceErrorMessage(error));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = authSessionStore.user;
    final colors = WorkspaceColors.of(context);
    final snapshot = _snapshot;

    return Material(
      color: colors.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _WorkspaceMobileHeader(
              user: user,
              colors: colors,
              activeSection: _activeSection,
              onOpenMenu: _openWorkspaceMenu,
            ),
            Expanded(
              child: RefreshIndicator(
                color: colors.accent,
                onRefresh: _loadWorkspace,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          if (!isWorkspaceRole(user?.systemRole))
                            _WorkspaceAccessState(colors: colors)
                          else if (workspaceIdFor(user).isEmpty)
                            _WorkspaceSetupState(user: user, colors: colors)
                          else if (_isLoading && snapshot == null)
                            _WorkspaceSkeleton(colors: colors)
                          else if (_error != null && snapshot == null)
                            _WorkspaceErrorState(
                              colors: colors,
                              message: _error!,
                              onRetry: _loadWorkspace,
                            )
                          else
                            _buildActiveSectionContent(snapshot, user, colors),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openWorkspaceMenu() {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _WorkspaceMenuSheet(
        user: authSessionStore.user,
        colors: WorkspaceColors.of(context),
        activeSection: _activeSection,
        onSectionSelected: _onSectionSelected,
      ),
    );
  }

  void _onSectionSelected(String section) {
    Navigator.of(context).maybePop();
    setState(() {
      _activeSection = section;
    });
  }

  Widget _buildActiveSectionContent(
    WorkspaceSnapshot? snapshot,
    AuthUser? user,
    WorkspaceColors colors,
  ) {
    final safeSnapshot =
        snapshot ??
        WorkspaceSnapshot(
          overview: WorkspaceOverview.empty(),
          activity: WorkspaceActivity.empty(),
          performance: CampaignPerformance.empty(),
        );

    switch (_activeSection) {
      case 'Overview':
        return _WorkspaceOverviewContent(
          snapshot: safeSnapshot,
          user: user,
          colors: colors,
          isRefreshing: _isLoading,
          error: _error,
          onOpenSection: _onSectionSelected,
          onRetry: _loadWorkspace,
        );
      case 'Campaign board':
        return CampaignBoardContent(
          workspaceId: workspaceIdFor(user),
          repository: _repository,
        );
      case 'Applications':
        return WorkspaceApplicationsContent(
          workspaceId: workspaceIdFor(user),
          repository: _repository,
        );
      case 'Creator shortlist':
        return const CreatorShortlistContent();
      case 'Brand records':
        return _PlaceholderContent(title: 'Brand records', colors: colors);
      case 'Contracts':
        return _PlaceholderContent(title: 'Contracts', colors: colors);
      case 'Wallet & payouts':
        return WorkspaceWalletPayoutsContent(repository: _repository);
      case 'Settings':
        return WorkspaceSettingsContent(
          workspaceId: workspaceIdFor(user),
          repository: _repository,
          user: user,
        );
      default:
        return _PlaceholderContent(title: 'Coming soon', colors: colors);
    }
  }
}

class _PlaceholderContent extends StatelessWidget {
  const _PlaceholderContent({required this.title, required this.colors});

  final String title;
  final WorkspaceColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(48),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.build_circle_outlined, size: 64, color: colors.textMuted),
          const SizedBox(height: 16),
          Text(
            title,
            style: AppTextStyles.titleLarge.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 8),
          Text(
            'This section is being built.',
            style: AppTextStyles.bodyMedium.copyWith(color: colors.textMuted),
          ),
        ],
      ),
    );
  }
}

@immutable
class WorkspaceColors {
  const WorkspaceColors({
    required this.background,
    required this.card,
    required this.panel,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentSoft,
    required this.successSoft,
    required this.success,
    required this.warningSoft,
    required this.warning,
    required this.errorSoft,
    required this.error,
  });

  final Color background;
  final Color card;
  final Color panel;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color accentSoft;
  final Color successSoft;
  final Color success;
  final Color warningSoft;
  final Color warning;
  final Color errorSoft;
  final Color error;

  static WorkspaceColors of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return const WorkspaceColors(
        background: Color(0xFF09121A),
        card: Color(0xFF0D1A26),
        panel: Color(0xFF111827),
        border: Color(0x1FFFFFFF),
        textPrimary: Colors.white,
        textSecondary: Color(0xFFCBD5E1),
        textMuted: Color(0xFF94A3B8),
        accent: Color(0xFF22D3EE),
        accentSoft: Color(0x2622D3EE),
        successSoft: Color(0x2210B981),
        success: Color(0xFF34D399),
        warningSoft: Color(0x26F97316),
        warning: Color(0xFFF97316),
        errorSoft: Color(0x22E11D48),
        error: Color(0xFFFB7185),
      );
    }
    return const WorkspaceColors(
      background: Color(0xFFF8FAFC),
      card: Colors.white,
      panel: Color(0xFFF1F5F9),
      border: Color(0xFFE2E8F0),
      textPrimary: Color(0xFF0F172A),
      textSecondary: Color(0xFF475569),
      textMuted: Color(0xFF64748B),
      accent: Color(0xFF0891B2),
      accentSoft: Color(0xFFE0F7FB),
      successSoft: Color(0xFFDCFCE7),
      success: Color(0xFF047857),
      warningSoft: Color(0xFFFFEDD5),
      warning: Color(0xFFC2410C),
      errorSoft: Color(0xFFFEE2E2),
      error: Color(0xFFBE123C),
    );
  }
}

class _WorkspaceMobileHeader extends StatelessWidget {
  const _WorkspaceMobileHeader({
    required this.user,
    required this.colors,
    required this.activeSection,
    required this.onOpenMenu,
  });

  final AuthUser? user;
  final WorkspaceColors colors;
  final String activeSection;
  final VoidCallback onOpenMenu;

  @override
  Widget build(BuildContext context) {
    final isCampaignBoard = activeSection == 'Campaign board';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isCampaignBoard
            ? colors.background
            : colors.card.withValues(alpha: 0.94),
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(
          children: [
            IconButton.filledTonal(
              onPressed: onOpenMenu,
              icon: const Icon(Icons.menu_rounded, size: 20),
              tooltip: 'Open workspace menu',
              style: IconButton.styleFrom(
                backgroundColor: colors.panel,
                foregroundColor: colors.textPrimary,
                fixedSize: const Size.square(40),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: colors.border),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isCampaignBoard ? 'Campaign operations' : 'Workspace',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: colors.textMuted,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    activeSection,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.titleLarge.copyWith(
                      color: colors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ),
            ),
            if (!isCampaignBoard)
              _WorkspaceAvatar(name: workspaceNameFor(user), colors: colors),
          ],
        ),
      ),
    );
  }
}

class _WorkspaceOverviewContent extends StatelessWidget {
  const _WorkspaceOverviewContent({
    required this.snapshot,
    required this.user,
    required this.colors,
    required this.isRefreshing,
    required this.error,
    required this.onOpenSection,
    required this.onRetry,
  });

  final WorkspaceSnapshot snapshot;
  final AuthUser? user;
  final WorkspaceColors colors;
  final bool isRefreshing;
  final String? error;
  final ValueChanged<String> onOpenSection;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final overview = snapshot.overview;
    final campaigns = overview.campaigns;
    final applications = overview.applications;
    final performance = snapshot.performance;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _WorkspaceHero(user: user, colors: colors),
        if (error != null) ...[
          const SizedBox(height: 12),
          _InlineError(colors: colors, message: error!, onRetry: onRetry),
        ] else if (isRefreshing) ...[
          const SizedBox(height: 12),
          _RefreshingPill(colors: colors),
        ],
        const SizedBox(height: 16),
        _MobileWorkspaceStatsPanel(
          colors: colors,
          liveCampaigns: campaigns.live,
          draftCampaigns: campaigns.draft,
          pendingApplications: applications.pending,
          creatorSlots: campaigns.totalCreatorSlots,
        ),
        const SizedBox(height: 16),
        _PerformancePanel(
          colors: colors,
          performance: performance,
          applicationTotal: applications.total,
        ),
        const SizedBox(height: 16),
        _HealthPanel(colors: colors, health: overview.health),
        const SizedBox(height: 16),
        _ActivityPanel(colors: colors, activity: snapshot.activity),
        const SizedBox(height: 16),
        _FocusPanel(
          colors: colors,
          pendingApplications: applications.pending,
          isAgency: user?.systemRole == SystemRole.agency,
          topCampaigns: performance.perCampaign,
          onOpenSection: onOpenSection,
        ),
      ],
    );
  }
}

class _WorkspaceHero extends StatelessWidget {
  const _WorkspaceHero({required this.user, required this.colors});

  final AuthUser? user;
  final WorkspaceColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _WorkspaceAvatar(name: workspaceNameFor(user), colors: colors),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  workspaceNameFor(user),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleLarge.copyWith(
                    color: colors.textPrimary,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  workspaceRoleLabelFor(user?.systemRole),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: colors.accent,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  user?.systemRole == SystemRole.agency
                      ? 'Manage brand contexts, campaign boards, application review, contracts, and payouts from one operating layer.'
                      : 'Create, publish, and review creator campaign operations from your brand workspace.',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: colors.textSecondary,
                    letterSpacing: 0,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileWorkspaceStatsPanel extends StatelessWidget {
  const _MobileWorkspaceStatsPanel({
    required this.colors,
    required this.liveCampaigns,
    required this.draftCampaigns,
    required this.pendingApplications,
    required this.creatorSlots,
  });

  final WorkspaceColors colors;
  final int liveCampaigns;
  final int draftCampaigns;
  final int pendingApplications;
  final int creatorSlots;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.dashboard_customize_outlined,
                  color: colors.accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Campaign operations',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$draftCampaigns draft${draftCampaigns == 1 ? '' : 's'} ready to refine',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: colors.textMuted,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$liveCampaigns',
                style: AppTextStyles.headlineSmall.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: colors.border, height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              _MobileWorkspaceStat(
                colors: colors,
                label: 'Live',
                value: liveCampaigns,
                color: colors.accent,
                icon: Icons.campaign_outlined,
              ),
              const SizedBox(width: 8),
              _MobileWorkspaceStat(
                colors: colors,
                label: 'Pending',
                value: pendingApplications,
                color: pendingApplications > 5 ? colors.error : colors.success,
                icon: Icons.assignment_ind_outlined,
              ),
              const SizedBox(width: 8),
              _MobileWorkspaceStat(
                colors: colors,
                label: 'Slots',
                value: creatorSlots,
                color: const Color(0xFF8B5CF6),
                icon: Icons.groups_outlined,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MobileWorkspaceStat extends StatelessWidget {
  const _MobileWorkspaceStat({
    required this.colors,
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final WorkspaceColors colors;
  final String label;
  final int value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        constraints: const BoxConstraints(minHeight: 70),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: colors.textMuted,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              '$value',
              style: AppTextStyles.headlineSmall.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w900,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PerformancePanel extends StatelessWidget {
  const _PerformancePanel({
    required this.colors,
    required this.performance,
    required this.applicationTotal,
  });

  final WorkspaceColors colors;
  final CampaignPerformance performance;
  final int applicationTotal;

  @override
  Widget build(BuildContext context) {
    final maxCount = performance.dailyApplications.fold<int>(
      0,
      (max, item) => item.count > max ? item.count : max,
    );
    final visibleBars = performance.dailyApplications.length > 14
        ? performance.dailyApplications.sublist(
            performance.dailyApplications.length - 14,
          )
        : performance.dailyApplications;

    return _Panel(
      colors: colors,
      title: 'Campaign performance',
      trailing: '${performance.summary.totalApplications} total',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Daily application volume over the last ${performance.days} days.',
            style: AppTextStyles.bodyMedium.copyWith(
              color: colors.textMuted,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _MiniStat(
                colors: colors,
                icon: Icons.groups_outlined,
                label: 'Total',
                value: '$applicationTotal',
              ),
              const SizedBox(width: 10),
              _MiniStat(
                colors: colors,
                icon: Icons.trending_up_rounded,
                label: 'Avg/day',
                value: '${performance.summary.avgPerDay}',
              ),
              const SizedBox(width: 10),
              _MiniStat(
                colors: colors,
                icon: Icons.bolt_outlined,
                label: 'Peak',
                value: '${performance.summary.peakCount}',
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (visibleBars.isEmpty || maxCount == 0)
            _EmptyInline(colors: colors, text: 'No applications in this period')
          else
            SizedBox(
              height: 96,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final point in visibleBars) ...[
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: point.count / maxCount,
                          child: Container(
                            decoration: BoxDecoration(
                              color: colors.accent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                  ],
                ],
              ),
            ),
          if (performance.perCampaign.isNotEmpty) ...[
            const SizedBox(height: 16),
            Divider(color: colors.border, height: 1),
            const SizedBox(height: 14),
            Text(
              'Top campaigns',
              style: AppTextStyles.labelSmall.copyWith(
                color: colors.textMuted,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 10),
            for (final campaign in performance.perCampaign.take(3))
              _TopCampaignRow(colors: colors, campaign: campaign),
          ],
        ],
      ),
    );
  }
}

class _HealthPanel extends StatelessWidget {
  const _HealthPanel({required this.colors, required this.health});

  final WorkspaceColors colors;
  final WorkspaceHealthScore health;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Workspace health',
            style: AppTextStyles.titleMedium.copyWith(
              color: Colors.white,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${health.overallScore}',
                style: AppTextStyles.displayMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0,
                  height: 1,
                ),
              ),
              const SizedBox(width: 10),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      healthScoreLabel(health.overallScore),
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: const Color(0xFF67E8F9),
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
                    ),
                    Text(
                      'readiness score',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: const Color(0xFF94A3B8),
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _HealthBar(
            label: 'Brief quality',
            value: health.briefQuality,
            reason: health.briefQualityReason,
          ),
          _HealthBar(
            label: 'Budget clarity',
            value: health.budgetClarity,
            reason: health.budgetClarityReason,
          ),
          _HealthBar(
            label: 'Approval speed',
            value: health.approvalSpeed,
            reason: health.approvalSpeedReason,
          ),
        ],
      ),
    );
  }
}

class _HealthBar extends StatelessWidget {
  const _HealthBar({
    required this.label,
    required this.value,
    required this.reason,
  });

  final String label;
  final int value;
  final String reason;

  @override
  Widget build(BuildContext context) {
    final color = value >= 80
        ? const Color(0xFF67E8F9)
        : value >= 55
        ? const Color(0xFFFCD34D)
        : const Color(0xFFFB7185);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: const Color(0xFFCBD5E1),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                  ),
                ),
              ),
              Text(
                '$value%',
                style: AppTextStyles.bodySmall.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: value.clamp(0, 100) / 100,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            reason,
            style: AppTextStyles.bodySmall.copyWith(
              color: const Color(0xFF94A3B8),
              letterSpacing: 0,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityPanel extends StatelessWidget {
  const _ActivityPanel({required this.colors, required this.activity});

  final WorkspaceColors colors;
  final WorkspaceActivity activity;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      colors: colors,
      title: 'Recent activity',
      trailing: '',
      child: activity.items.isEmpty
          ? _EmptyInline(
              colors: colors,
              text:
                  'No activity yet. Publish a campaign or review applications to see live events here.',
            )
          : Column(
              children: [
                for (final item in activity.items.take(5))
                  _ActivityRow(colors: colors, item: item),
              ],
            ),
    );
  }
}

class _FocusPanel extends StatelessWidget {
  const _FocusPanel({
    required this.colors,
    required this.pendingApplications,
    required this.isAgency,
    required this.topCampaigns,
    required this.onOpenSection,
  });

  final WorkspaceColors colors;
  final int pendingApplications;
  final bool isAgency;
  final List<CampaignPerformanceSummary> topCampaigns;
  final ValueChanged<String> onOpenSection;

  @override
  Widget build(BuildContext context) {
    final items = [
      _FocusItem(
        title: pendingApplications > 0
            ? 'Review $pendingApplications pending application${pendingApplications == 1 ? '' : 's'}'
            : 'Review creator applications',
        label: 'Applications',
        section: 'Applications',
        urgent: pendingApplications > 0,
        color: colors.accent,
      ),
      if (isAgency)
        _FocusItem(
          title: 'Confirm payment consent for live briefs',
          label: 'Contracts',
          section: 'Contracts',
          urgent: false,
          color: colors.warning,
        ),
      _FocusItem(
        title: 'Check wallet & upcoming payouts',
        label: 'Wallet',
        section: 'Wallet & payouts',
        urgent: false,
        color: colors.success,
      ),
      _FocusItem(
        title: 'Manage team access and permissions',
        label: 'Team',
        section: 'Team members',
        urgent: false,
        color: const Color(0xFF8B5CF6),
      ),
    ];

    return _Panel(
      colors: colors,
      title: 'Today\'s focus',
      trailing: '',
      child: Column(
        children: [
          for (final item in items)
            _FocusRow(colors: colors, item: item, onOpen: onOpenSection),
          if (topCampaigns.isNotEmpty) ...[
            const SizedBox(height: 8),
            Divider(color: colors.border, height: 1),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Top campaign: ${topCampaigns.first.title}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.colors,
    required this.title,
    required this.trailing,
    required this.child,
  });

  final WorkspaceColors colors;
  final String title;
  final String trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: colors.textPrimary,
                    letterSpacing: 0,
                  ),
                ),
              ),
              if (trailing.isNotEmpty)
                _SoftPill(
                  label: trailing,
                  colors: colors,
                  foreground: colors.textSecondary,
                ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.colors,
    required this.icon,
    required this.label,
    required this.value,
  });

  final WorkspaceColors colors;
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: colors.panel,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 16, color: colors.textMuted),
            const SizedBox(height: 8),
            Text(
              value,
              style: AppTextStyles.titleMedium.copyWith(
                color: colors.textPrimary,
                letterSpacing: 0,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                color: colors.textMuted,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopCampaignRow extends StatelessWidget {
  const _TopCampaignRow({required this.colors, required this.campaign});

  final WorkspaceColors colors;
  final CampaignPerformanceSummary campaign;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          _SoftPill(
            label: campaign.status == 'OPEN' ? 'Live' : campaign.status,
            colors: colors,
            foreground: campaign.status == 'OPEN'
                ? colors.success
                : colors.textMuted,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              campaign.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodyMedium.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
                letterSpacing: 0,
              ),
            ),
          ),
          Text(
            '${campaign.applicationsInPeriod} apps',
            style: AppTextStyles.bodySmall.copyWith(
              color: colors.textMuted,
              fontWeight: FontWeight.w700,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.colors, required this.item});

  final WorkspaceColors colors;
  final WorkspaceActivityEntry item;

  @override
  Widget build(BuildContext context) {
    final color = activityColorFor(item.event);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.panel,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: Icon(
                activityIconFor(item.event),
                color: Colors.white,
                size: 16,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.label,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    formatRelativeWorkspaceTime(item.createdAt),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: colors.textMuted,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FocusItem {
  const _FocusItem({
    required this.title,
    required this.label,
    required this.section,
    required this.urgent,
    required this.color,
  });

  final String title;
  final String label;
  final String section;
  final bool urgent;
  final Color color;
}

class _FocusRow extends StatelessWidget {
  const _FocusRow({
    required this.colors,
    required this.item,
    required this.onOpen,
  });

  final WorkspaceColors colors;
  final _FocusItem item;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: colors.panel,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: () => onOpen(item.section),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: item.urgent
                    ? colors.accent.withValues(alpha: 0.45)
                    : colors.border,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: item.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.title,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _SoftPill(
                  label: item.label,
                  colors: colors,
                  foreground: item.color,
                ),
                const Icon(Icons.chevron_right_rounded, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WorkspaceMenuSheet extends StatelessWidget {
  const _WorkspaceMenuSheet({
    required this.user,
    required this.colors,
    required this.activeSection,
    required this.onSectionSelected,
  });

  final AuthUser? user;
  final WorkspaceColors colors;
  final String activeSection;
  final ValueChanged<String> onSectionSelected;

  @override
  Widget build(BuildContext context) {
    final sections = [
      ('Overview', Icons.dashboard_outlined, false),
      ('Campaign board', Icons.campaign_outlined, false),
      ('Applications', Icons.assignment_ind_outlined, false),
      ('Creator shortlist', Icons.groups_outlined, false),
      if (user?.systemRole == SystemRole.agency)
        ('Brand records', Icons.business_outlined, false),
      if (user?.systemRole == SystemRole.agency)
        ('Contracts', Icons.description_outlined, false),
      ('Wallet & payouts', Icons.account_balance_wallet_outlined, false),
      ('Analytics', Icons.bar_chart_rounded, true),
      ('Templates', Icons.article_outlined, true),
      ('Team members', Icons.people_outline_rounded, true),
      ('Settings', Icons.settings_outlined, false),
    ];

    return Material(
      color: colors.card,
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
        children: [
          Row(
            children: [
              _WorkspaceAvatar(name: workspaceNameFor(user), colors: colors),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      workspaceNameFor(user),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleMedium.copyWith(
                        color: colors.textPrimary,
                        letterSpacing: 0,
                      ),
                    ),
                    Text(
                      workspaceRoleLabelFor(user?.systemRole),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: colors.textMuted,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Workspace sections',
            style: AppTextStyles.labelSmall.copyWith(
              color: colors.textMuted,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 10),
          for (final section in sections)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(section.$2, color: colors.textSecondary),
              title: Text(
                section.$1,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: section.$3
                      ? colors.textMuted
                      : (section.$1 == activeSection
                            ? colors.accent
                            : colors.textPrimary),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
              ),
              trailing: section.$3
                  ? _SoftPill(
                      label: 'Soon',
                      colors: colors,
                      foreground: colors.textMuted,
                    )
                  : const Icon(Icons.chevron_right_rounded),
              enabled: !section.$3,
              onTap: () => onSectionSelected(section.$1),
            ),
        ],
      ),
    );
  }
}

class _WorkspaceAvatar extends StatelessWidget {
  const _WorkspaceAvatar({required this.name, required this.colors});

  final String name;
  final WorkspaceColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      alignment: Alignment.center,
      child: Text(
        workspaceInitials(name),
        style: AppTextStyles.titleSmall.copyWith(
          color: colors.accent,
          fontWeight: FontWeight.w800,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

class _SoftPill extends StatelessWidget {
  const _SoftPill({
    required this.label,
    required this.colors,
    required this.foreground,
  });

  final String label;
  final WorkspaceColors colors;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: foreground.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.bodySmall.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
          height: 1,
        ),
      ),
    );
  }
}

class _EmptyInline extends StatelessWidget {
  const _EmptyInline({required this.colors, required this.text});

  final WorkspaceColors colors;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.panel,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.border),
      ),
      child: Text(
        text,
        style: AppTextStyles.bodyMedium.copyWith(
          color: colors.textMuted,
          letterSpacing: 0,
          height: 1.45,
        ),
      ),
    );
  }
}

class _RefreshingPill extends StatelessWidget {
  const _RefreshingPill({required this.colors});

  final WorkspaceColors colors;

  @override
  Widget build(BuildContext context) {
    return _SoftPill(
      label: 'Refreshing workspace',
      colors: colors,
      foreground: colors.accent,
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({
    required this.colors,
    required this.message,
    required this.onRetry,
  });

  final WorkspaceColors colors;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.errorSoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.error.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: colors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.bodySmall.copyWith(
                color: colors.error,
                letterSpacing: 0,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

class _WorkspaceSkeleton extends StatelessWidget {
  const _WorkspaceSkeleton({required this.colors});

  final WorkspaceColors colors;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var index = 0; index < 5; index++) ...[
          Container(
            height: index == 0 ? 128 : 104,
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: colors.border),
            ),
            child: Center(
              child: SizedBox(
                width: 110,
                child: LinearProgressIndicator(
                  minHeight: 3,
                  backgroundColor: colors.panel,
                  valueColor: AlwaysStoppedAnimation<Color>(colors.accent),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _WorkspaceErrorState extends StatelessWidget {
  const _WorkspaceErrorState({
    required this.colors,
    required this.message,
    required this.onRetry,
  });

  final WorkspaceColors colors;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _CenteredState(
      colors: colors,
      icon: Icons.cloud_off_outlined,
      title: 'We could not load your workspace',
      body: message,
      actionLabel: 'Try again',
      onAction: onRetry,
    );
  }
}

class _WorkspaceSetupState extends StatelessWidget {
  const _WorkspaceSetupState({required this.user, required this.colors});

  final AuthUser? user;
  final WorkspaceColors colors;

  @override
  Widget build(BuildContext context) {
    return _CenteredState(
      colors: colors,
      icon: Icons.business_center_outlined,
      title: '${workspaceNameFor(user)} is missing a workspace',
      body:
          'This account is a ${user?.systemRole == SystemRole.agency ? 'agency' : 'brand'}, but the session does not include a workspace id yet.',
      actionLabel: null,
      onAction: null,
    );
  }
}

class _WorkspaceAccessState extends StatelessWidget {
  const _WorkspaceAccessState({required this.colors});

  final WorkspaceColors colors;

  @override
  Widget build(BuildContext context) {
    return _CenteredState(
      colors: colors,
      icon: Icons.explore_outlined,
      title: 'Workspace is for brand operators',
      body:
          'Creators browse campaigns and send pitches from the Campaigns tab. Brand and agency accounts use Workspace for campaign operations.',
      actionLabel: null,
      onAction: null,
    );
  }
}

class _CenteredState extends StatelessWidget {
  const _CenteredState({
    required this.colors,
    required this.icon,
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.onAction,
  });

  final WorkspaceColors colors;
  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 42, color: colors.accent),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.titleLarge.copyWith(
              color: colors.textPrimary,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: colors.textSecondary,
              letterSpacing: 0,
              height: 1.45,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 18),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}
