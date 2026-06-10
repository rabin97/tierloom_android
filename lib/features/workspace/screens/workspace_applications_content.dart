import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../../campaigns/data/campaign_models.dart';
import '../data/workspace_api_service.dart';
import '../data/workspace_models.dart';
import '../utils/workspace_helpers.dart';
import 'workspace_campaign_details_screen.dart';

class WorkspaceApplicationsContent extends StatefulWidget {
  const WorkspaceApplicationsContent({
    super.key,
    required this.workspaceId,
    required this.repository,
  });

  final String workspaceId;
  final WorkspaceRepository repository;

  @override
  State<WorkspaceApplicationsContent> createState() =>
      _WorkspaceApplicationsContentState();
}

class _WorkspaceApplicationsContentState
    extends State<WorkspaceApplicationsContent> {
  final TextEditingController _searchController = TextEditingController();

  List<CampaignRecord> _campaigns = const [];
  List<_CampaignApplicationItem> _applications = const [];
  bool _isLoading = true;
  String? _error;
  String _statusFilter = 'ALL';
  String _campaignFilter = 'ALL';
  String _sort = 'recent';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadApplications();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadApplications() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final campaigns = await widget.repository.fetchWorkspaceCampaigns(
        widget.workspaceId,
      );
      final reviewableCampaigns = campaigns
          .where(_canReviewCampaignApplications)
          .toList();
      final campaignPool = reviewableCampaigns.isEmpty
          ? campaigns
          : reviewableCampaigns;

      final applicationGroups = await Future.wait(
        campaignPool.map((campaign) async {
          final applications = await widget.repository
              .fetchCampaignApplications(campaign.id)
              .catchError((_) => <WorkspaceCampaignApplication>[]);
          return applications
              .map(
                (application) => _CampaignApplicationItem(
                  application: application,
                  campaign: campaign,
                ),
              )
              .toList();
        }),
      );

      if (!mounted) return;
      setState(() {
        _campaigns = campaignPool;
        _applications = applicationGroups.expand((items) => items).toList();
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = workspaceErrorMessage(error);
        _isLoading = false;
      });
    }
  }

  List<_CampaignApplicationItem> get _filteredApplications {
    final filtered = _applications.where((item) {
      final application = item.application;
      final matchesStatus =
          _statusFilter == 'ALL' ||
          application.status.toUpperCase() == _statusFilter;
      final matchesCampaign =
          _campaignFilter == 'ALL' || item.campaign.id == _campaignFilter;
      final matchesSearch = _matchesSearch(item, _searchQuery);
      return matchesStatus && matchesCampaign && matchesSearch;
    }).toList();

    filtered.sort((left, right) {
      switch (_sort) {
        case 'reach':
          return _metricValue(
            right.application.reachCount,
            right.application.followersCount,
          ).compareTo(
            _metricValue(
              left.application.reachCount,
              left.application.followersCount,
            ),
          );
        case 'engagement':
          return _metricValue(
            right.application.engagementRate,
          ).compareTo(_metricValue(left.application.engagementRate));
        case 'rating':
          return _metricValue(
            right.application.avgRating,
          ).compareTo(_metricValue(left.application.avgRating));
        default:
          final leftDate = left.application.createdAt;
          final rightDate = right.application.createdAt;
          if (leftDate == null && rightDate == null) return 0;
          if (leftDate == null) return 1;
          if (rightDate == null) return -1;
          return rightDate.compareTo(leftDate);
      }
    });

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final palette = _ApplicationsPalette.of(context);
    final filteredApplications = _filteredApplications;
    final pendingCount = _countStatus('PENDING');
    final acceptedCount = _countStatus('ACCEPTED');
    final rejectedCount = _countStatus('REJECTED');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 560) {
              return _MobileApplicationStatsPanel(
                palette: palette,
                total: _applications.length,
                pending: pendingCount,
                accepted: acceptedCount,
                rejected: rejectedCount,
              );
            }

            return GridView.count(
              crossAxisCount: constraints.maxWidth >= 680 ? 4 : 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: constraints.maxWidth >= 680 ? 1.45 : 1.75,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _ApplicationMetricCard(
                  palette: palette,
                  label: 'Total applications',
                  value: '${_applications.length}',
                  icon: Icons.groups_outlined,
                ),
                _ApplicationMetricCard(
                  palette: palette,
                  label: 'Pending review',
                  value: '$pendingCount',
                  icon: Icons.schedule_rounded,
                ),
                _ApplicationMetricCard(
                  palette: palette,
                  label: 'Approved',
                  value: '$acceptedCount',
                  icon: Icons.check_circle_outline_rounded,
                ),
                _ApplicationMetricCard(
                  palette: palette,
                  label: 'Declined',
                  value: '$rejectedCount',
                  icon: Icons.cancel_outlined,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        _ApplicationQueuePanel(
          palette: palette,
          isLoading: _isLoading,
          error: _error,
          applications: filteredApplications,
          totalApplications: _applications.length,
          searchController: _searchController,
          searchQuery: _searchQuery,
          campaigns: _campaigns,
          campaignFilter: _campaignFilter,
          sort: _sort,
          statusFilter: _statusFilter,
          pendingCount: pendingCount,
          acceptedCount: acceptedCount,
          rejectedCount: rejectedCount,
          onSearchChanged: (value) => setState(() => _searchQuery = value),
          onCampaignChanged: (value) {
            if (value == null) return;
            setState(() => _campaignFilter = value);
          },
          onSortChanged: (value) {
            if (value == null) return;
            setState(() => _sort = value);
          },
          onStatusChanged: (value) => setState(() => _statusFilter = value),
          onRetry: _loadApplications,
          onOpenCampaign: _openCampaign,
        ),
      ],
    );
  }

  int _countStatus(String status) => _applications
      .where((item) => item.application.status.toUpperCase() == status)
      .length;

  void _openCampaign(CampaignRecord campaign) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WorkspaceCampaignDetailsScreen(
          campaignId: campaign.id,
          initialCampaign: campaign,
          repository: widget.repository,
        ),
      ),
    );
  }
}

class _ApplicationMetricCard extends StatelessWidget {
  const _ApplicationMetricCard({
    required this.palette,
    required this.label,
    required this.value,
    required this.icon,
  });

  final _ApplicationsPalette palette;
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: palette.textMuted,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              Icon(icon, size: 18, color: palette.textMuted),
            ],
          ),
          const Spacer(),
          Text(
            value,
            style: AppTextStyles.headlineSmall.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w900,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileApplicationStatsPanel extends StatelessWidget {
  const _MobileApplicationStatsPanel({
    required this.palette,
    required this.total,
    required this.pending,
    required this.accepted,
    required this.rejected,
  });

  final _ApplicationsPalette palette;
  final int total;
  final int pending;
  final int accepted;
  final int rejected;

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 560;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isCompact ? 14 : 16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.assignment_ind_outlined,
                  color: palette.accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Application review',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$total total creator application${total == 1 ? '' : 's'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: palette.textMuted,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$total',
                style: AppTextStyles.headlineSmall.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: palette.border, height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              _MobileApplicationStat(
                palette: palette,
                label: 'Pending',
                value: pending,
                color: palette.warning,
                icon: Icons.schedule_rounded,
              ),
              const SizedBox(width: 8),
              _MobileApplicationStat(
                palette: palette,
                label: 'Approved',
                value: accepted,
                color: palette.success,
                icon: Icons.check_circle_outline_rounded,
              ),
              const SizedBox(width: 8),
              _MobileApplicationStat(
                palette: palette,
                label: 'Declined',
                value: rejected,
                color: palette.error,
                icon: Icons.cancel_outlined,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MobileApplicationStat extends StatelessWidget {
  const _MobileApplicationStat({
    required this.palette,
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final _ApplicationsPalette palette;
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
                      color: palette.textMuted,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              '$value',
              style: AppTextStyles.titleLarge.copyWith(
                color: palette.textPrimary,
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

class _ApplicationQueuePanel extends StatelessWidget {
  const _ApplicationQueuePanel({
    required this.palette,
    required this.isLoading,
    required this.error,
    required this.applications,
    required this.totalApplications,
    required this.searchController,
    required this.searchQuery,
    required this.campaigns,
    required this.campaignFilter,
    required this.sort,
    required this.statusFilter,
    required this.pendingCount,
    required this.acceptedCount,
    required this.rejectedCount,
    required this.onSearchChanged,
    required this.onCampaignChanged,
    required this.onSortChanged,
    required this.onStatusChanged,
    required this.onRetry,
    required this.onOpenCampaign,
  });

  final _ApplicationsPalette palette;
  final bool isLoading;
  final String? error;
  final List<_CampaignApplicationItem> applications;
  final int totalApplications;
  final TextEditingController searchController;
  final String searchQuery;
  final List<CampaignRecord> campaigns;
  final String campaignFilter;
  final String sort;
  final String statusFilter;
  final int pendingCount;
  final int acceptedCount;
  final int rejectedCount;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String?> onCampaignChanged;
  final ValueChanged<String?> onSortChanged;
  final ValueChanged<String> onStatusChanged;
  final VoidCallback onRetry;
  final ValueChanged<CampaignRecord> onOpenCampaign;

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 560;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isCompact ? 14 : 16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Application queue',
            style: AppTextStyles.titleMedium.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w800,
              letterSpacing: 0,
            ),
          ),
          if (!isCompact) ...[
            const SizedBox(height: 8),
            Text(
              'A unified listing of active creator applications. Tap a campaign name to open campaign-specific details.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: palette.textMuted,
                letterSpacing: 0,
                height: 1.45,
              ),
            ),
          ],
          SizedBox(height: isCompact ? 12 : 16),
          _SearchField(
            palette: palette,
            controller: searchController,
            onChanged: onSearchChanged,
            compact: isCompact,
          ),
          SizedBox(height: isCompact ? 8 : 10),
          if (isCompact)
            Row(
              children: [
                Expanded(
                  child: _ControlSelect<String>(
                    palette: palette,
                    value: campaignFilter,
                    compact: true,
                    icon: Icons.campaign_outlined,
                    items: [
                      const DropdownMenuItem(
                        value: 'ALL',
                        child: Text('All campaigns'),
                      ),
                      for (final campaign in campaigns)
                        DropdownMenuItem(
                          value: campaign.id,
                          child: Text(
                            campaign.title,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: onCampaignChanged,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ControlSelect<String>(
                    palette: palette,
                    value: sort,
                    compact: true,
                    icon: Icons.swap_vert_rounded,
                    items: const [
                      DropdownMenuItem(value: 'recent', child: Text('Recent')),
                      DropdownMenuItem(value: 'reach', child: Text('Reach')),
                      DropdownMenuItem(
                        value: 'engagement',
                        child: Text('Engage'),
                      ),
                      DropdownMenuItem(value: 'rating', child: Text('Rating')),
                    ],
                    onChanged: onSortChanged,
                  ),
                ),
              ],
            )
          else ...[
            _ControlSelect<String>(
              palette: palette,
              value: campaignFilter,
              items: [
                const DropdownMenuItem(
                  value: 'ALL',
                  child: Text('All campaigns'),
                ),
                for (final campaign in campaigns)
                  DropdownMenuItem(
                    value: campaign.id,
                    child: Text(
                      campaign.title,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: onCampaignChanged,
            ),
            const SizedBox(height: 10),
            _ControlSelect<String>(
              palette: palette,
              value: sort,
              items: const [
                DropdownMenuItem(value: 'recent', child: Text('Recent first')),
                DropdownMenuItem(value: 'reach', child: Text('Highest reach')),
                DropdownMenuItem(
                  value: 'engagement',
                  child: Text('Highest engagement'),
                ),
                DropdownMenuItem(
                  value: 'rating',
                  child: Text('Highest rating'),
                ),
              ],
              onChanged: onSortChanged,
            ),
          ],
          SizedBox(height: isCompact ? 10 : 12),
          _StatusFilterBar(
            palette: palette,
            selected: statusFilter,
            total: totalApplications,
            pending: pendingCount,
            accepted: acceptedCount,
            rejected: rejectedCount,
            compact: isCompact,
            onChanged: onStatusChanged,
          ),
          SizedBox(height: isCompact ? 14 : 18),
          if (isLoading)
            _ApplicationInlineState(
              palette: palette,
              icon: Icons.hourglass_top_rounded,
              text: 'Loading campaign applications...',
            )
          else if (error != null)
            _ApplicationErrorState(
              palette: palette,
              message: error!,
              onRetry: onRetry,
            )
          else if (applications.isEmpty)
            _ApplicationInlineState(
              palette: palette,
              icon: Icons.assignment_ind_outlined,
              text: totalApplications == 0
                  ? 'No creators have applied to active campaigns yet.'
                  : 'No applications match the current filters.',
            )
          else ...[
            for (final item in applications)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ApplicationCard(
                  palette: palette,
                  item: item,
                  onOpenCampaign: () => onOpenCampaign(item.campaign),
                ),
              ),
            Divider(color: palette.border, height: 1),
            const SizedBox(height: 12),
            Text(
              'Showing ${applications.length} of $totalApplications',
              style: AppTextStyles.bodySmall.copyWith(
                color: palette.textMuted,
                fontWeight: FontWeight.w600,
                letterSpacing: 0,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.palette,
    required this.controller,
    required this.onChanged,
    this.compact = false,
  });

  final _ApplicationsPalette palette;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: AppTextStyles.bodyMedium.copyWith(
        color: palette.textPrimary,
        fontSize: compact ? 14 : null,
      ),
      cursorColor: palette.accent,
      decoration: InputDecoration(
        hintText: compact ? 'Search creators' : 'Search creators & campaigns',
        hintStyle: AppTextStyles.bodyMedium.copyWith(
          color: palette.textMuted,
          letterSpacing: 0,
          fontSize: compact ? 14 : null,
        ),
        prefixIcon: Icon(
          Icons.search,
          color: palette.textMuted,
          size: compact ? 19 : 20,
        ),
        prefixIconConstraints: BoxConstraints(
          minWidth: compact ? 38 : 46,
          minHeight: compact ? 42 : 48,
        ),
        isDense: compact,
        filled: true,
        fillColor: palette.control,
        contentPadding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 14,
          vertical: compact ? 10 : 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: palette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: palette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: palette.accent),
        ),
      ),
    );
  }
}

class _ControlSelect<T> extends StatelessWidget {
  const _ControlSelect({
    required this.palette,
    required this.value,
    required this.items,
    required this.onChanged,
    this.compact = false,
    this.icon,
  });

  final _ApplicationsPalette palette;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  final bool compact;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      items: items,
      onChanged: onChanged,
      isExpanded: true,
      dropdownColor: palette.card,
      iconEnabledColor: palette.textSecondary,
      style: AppTextStyles.bodyMedium.copyWith(
        color: palette.textPrimary,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
        fontSize: compact ? 13 : null,
      ),
      decoration: InputDecoration(
        prefixIcon: icon == null
            ? null
            : Icon(icon, size: 17, color: palette.textMuted),
        prefixIconConstraints: icon == null
            ? null
            : const BoxConstraints(minWidth: 34, minHeight: 40),
        isDense: compact,
        filled: true,
        fillColor: palette.control,
        contentPadding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 14,
          vertical: compact ? 9 : 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: palette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: palette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: palette.accent),
        ),
      ),
    );
  }
}

class _StatusFilterBar extends StatelessWidget {
  const _StatusFilterBar({
    required this.palette,
    required this.selected,
    required this.total,
    required this.pending,
    required this.accepted,
    required this.rejected,
    required this.onChanged,
    this.compact = false,
  });

  final _ApplicationsPalette palette;
  final String selected;
  final int total;
  final int pending;
  final int accepted;
  final int rejected;
  final ValueChanged<String> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final options = [
      ('ALL', 'All', total),
      ('PENDING', 'Pending', pending),
      ('ACCEPTED', 'Approved', accepted),
      ('REJECTED', 'Declined', rejected),
    ];

    if (compact) {
      return SizedBox(
        height: 36,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.zero,
          itemCount: options.length,
          separatorBuilder: (context, index) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final option = options[index];
            return _StatusFilterButton(
              palette: palette,
              label: '${option.$2} ${option.$3}',
              isSelected: selected == option.$1,
              compact: true,
              onPressed: () => onChanged(option.$1),
            );
          },
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.control,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.border),
      ),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        childAspectRatio: 3.2,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (final option in options)
            _StatusFilterButton(
              palette: palette,
              label: '${option.$2} ${option.$3}',
              isSelected: selected == option.$1,
              onPressed: () => onChanged(option.$1),
            ),
        ],
      ),
    );
  }
}

class _StatusFilterButton extends StatelessWidget {
  const _StatusFilterButton({
    required this.palette,
    required this.label,
    required this.isSelected,
    required this.onPressed,
    this.compact = false,
  });

  final _ApplicationsPalette palette;
  final String label;
  final bool isSelected;
  final VoidCallback onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: isSelected ? palette.textPrimary : Colors.transparent,
        foregroundColor: isSelected ? palette.selectedText : palette.textMuted,
        minimumSize: compact ? const Size(0, 36) : null,
        tapTargetSize: compact
            ? MaterialTapTargetSize.shrinkWrap
            : MaterialTapTargetSize.padded,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: compact && !isSelected
              ? BorderSide(color: palette.border)
              : BorderSide.none,
        ),
        padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 8),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.bodySmall.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: 0,
          fontSize: compact ? 12 : null,
        ),
      ),
    );
  }
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({
    required this.palette,
    required this.item,
    required this.onOpenCampaign,
  });

  final _ApplicationsPalette palette;
  final _CampaignApplicationItem item;
  final VoidCallback onOpenCampaign;

  @override
  Widget build(BuildContext context) {
    final application = item.application;
    final location = [
      application.city,
      application.country,
    ].whereType<String>().join(', ');
    final reach = _formatCompactNumber(
      application.reachCount ?? application.followersCount,
    );
    final engagement = _formatPercent(application.engagementRate);
    final rating = _formatRating(application.avgRating);
    final platform = _titleCase(application.primaryPlatform ?? 'Platform');
    final tier = _titleCase(application.careerTier ?? 'Newcomer');
    final canShowPitch = application.pitchMessage?.isNotEmpty == true;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.panel,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ApplicationAvatar(application: application, palette: palette),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      application.creatorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0,
                      ),
                    ),
                    if (application.creatorHandle.isNotEmpty)
                      Text(
                        application.creatorHandle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: palette.textMuted,
                          letterSpacing: 0,
                        ),
                      ),
                    if (location.isNotEmpty)
                      Text(
                        location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: palette.textMuted.withValues(alpha: 0.7),
                          letterSpacing: 0,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _StatusPill(status: application.status, palette: palette),
            ],
          ),
          const SizedBox(height: 12),
          Material(
            color: palette.control,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: onOpenCampaign,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: palette.border),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Text(
                      'CAMPAIGN',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: palette.textMuted,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.campaign.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: palette.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _ApplicationMiniMetric(
                palette: palette,
                label: 'Reach',
                value: reach,
              ),
              const SizedBox(width: 8),
              _ApplicationMiniMetric(
                palette: palette,
                label: 'Engage',
                value: engagement,
                isHighlighted:
                    application.engagementRate != null &&
                    application.engagementRate! >= 25,
              ),
              const SizedBox(width: 8),
              _ApplicationMiniMetric(
                palette: palette,
                label: 'Rating',
                value: rating == 'New' ? rating : '* $rating',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _TagPill(label: platform, palette: palette, tone: _TagTone.blue),
              _TagPill(label: '$tier tier', palette: palette),
              for (final niche in application.niches.take(2))
                _TagPill(label: _titleCase(niche), palette: palette),
            ],
          ),
          if (canShowPitch) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: palette.control,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: palette.border),
              ),
              child: Text(
                application.pitchMessage!,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                  color: palette.textSecondary,
                  height: 1.4,
                  letterSpacing: 0,
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 10),
            Text(
              'No pitch provided',
              style: AppTextStyles.bodySmall.copyWith(
                color: palette.textMuted,
                fontStyle: FontStyle.italic,
                letterSpacing: 0,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Divider(color: palette.border, height: 1),
          const SizedBox(height: 10),
          Text(
            'Applied ${_formatApplicationDate(application.createdAt)}',
            style: AppTextStyles.bodySmall.copyWith(
              color: palette.textMuted,
              fontWeight: FontWeight.w600,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _ApplicationAvatar extends StatelessWidget {
  const _ApplicationAvatar({required this.application, required this.palette});

  final WorkspaceCampaignApplication application;
  final _ApplicationsPalette palette;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 24,
      backgroundColor: palette.control,
      backgroundImage: application.avatarUrl == null
          ? null
          : NetworkImage(application.avatarUrl!),
      child: application.avatarUrl == null
          ? Text(
              _initials(application.creatorName),
              style: AppTextStyles.bodySmall.copyWith(
                color: palette.textPrimary,
                fontWeight: FontWeight.w900,
                letterSpacing: 0,
              ),
            )
          : null,
    );
  }
}

class _ApplicationMiniMetric extends StatelessWidget {
  const _ApplicationMiniMetric({
    required this.palette,
    required this.label,
    required this.value,
    this.isHighlighted = false,
  });

  final _ApplicationsPalette palette;
  final String label;
  final String value;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        decoration: BoxDecoration(
          color: palette.control,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: palette.border),
        ),
        child: Column(
          children: [
            Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelSmall.copyWith(
                color: palette.textMuted,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: AppTextStyles.bodySmall.copyWith(
                  color: isHighlighted ? palette.warning : palette.textPrimary,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status, required this.palette});

  final String status;
  final _ApplicationsPalette palette;

  @override
  Widget build(BuildContext context) {
    final normalized = status.toUpperCase();
    final color = switch (normalized) {
      'ACCEPTED' => palette.success,
      'REJECTED' => palette.error,
      _ => palette.warning,
    };
    final label = switch (normalized) {
      'ACCEPTED' => 'APPROVED',
      'REJECTED' => 'DECLINED',
      _ => 'PENDING',
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: color,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

enum _TagTone { green, blue }

class _TagPill extends StatelessWidget {
  const _TagPill({
    required this.label,
    required this.palette,
    this.tone = _TagTone.green,
  });

  final String label;
  final _ApplicationsPalette palette;
  final _TagTone tone;

  @override
  Widget build(BuildContext context) {
    final color = tone == _TagTone.blue ? palette.accent : palette.success;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: color,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _ApplicationInlineState extends StatelessWidget {
  const _ApplicationInlineState({
    required this.palette,
    required this.icon,
    required this.text,
  });

  final _ApplicationsPalette palette;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.panel,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: palette.textMuted),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.bodyMedium.copyWith(
                color: palette.textSecondary,
                letterSpacing: 0,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ApplicationErrorState extends StatelessWidget {
  const _ApplicationErrorState({
    required this.palette,
    required this.message,
    required this.onRetry,
  });

  final _ApplicationsPalette palette;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.error.withValues(alpha: 0.24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: AppTextStyles.bodyMedium.copyWith(
              color: palette.error,
              letterSpacing: 0,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

@immutable
class _ApplicationsPalette {
  const _ApplicationsPalette({
    required this.background,
    required this.card,
    required this.panel,
    required this.control,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.selectedText,
    required this.accent,
    required this.success,
    required this.warning,
    required this.error,
  });

  final Color background;
  final Color card;
  final Color panel;
  final Color control;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color selectedText;
  final Color accent;
  final Color success;
  final Color warning;
  final Color error;

  static _ApplicationsPalette of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return const _ApplicationsPalette(
        background: Color(0xFF09121A),
        card: Color(0xFF0D1A26),
        panel: Color(0xFF111827),
        control: Color(0xFF0B1220),
        border: Color(0x1FFFFFFF),
        textPrimary: Colors.white,
        textSecondary: Color(0xFFCBD5E1),
        textMuted: Color(0xFF94A3B8),
        selectedText: Color(0xFF09121A),
        accent: Color(0xFF22D3EE),
        success: Color(0xFF34D399),
        warning: Color(0xFFFBBF24),
        error: Color(0xFFFB7185),
      );
    }
    return const _ApplicationsPalette(
      background: Color(0xFFF8FAFC),
      card: Colors.white,
      panel: Color(0xFFF8FAFC),
      control: Colors.white,
      border: Color(0xFFE2E8F0),
      textPrimary: Color(0xFF0F172A),
      textSecondary: Color(0xFF475569),
      textMuted: Color(0xFF64748B),
      selectedText: Colors.white,
      accent: Color(0xFF0891B2),
      success: Color(0xFF047857),
      warning: Color(0xFFC2410C),
      error: Color(0xFFBE123C),
    );
  }
}

class _CampaignApplicationItem {
  const _CampaignApplicationItem({
    required this.application,
    required this.campaign,
  });

  final WorkspaceCampaignApplication application;
  final CampaignRecord campaign;
}

bool _canReviewCampaignApplications(CampaignRecord campaign) {
  final status = campaign.status.toUpperCase();
  return !{
    'DRAFT',
    'ARCHIVED',
    'CLOSED',
    'COMPLETED',
    'CANCELLED',
  }.contains(status);
}

bool _matchesSearch(_CampaignApplicationItem item, String query) {
  final normalized = query.trim().toLowerCase();
  if (normalized.isEmpty) return true;
  final application = item.application;
  final haystack = [
    application.creatorName,
    application.creatorHandle,
    item.campaign.title,
    item.campaign.brand,
    application.headline,
    application.city,
    application.country,
    application.careerTier,
    application.primaryPlatform,
    application.pitchMessage,
    ...application.niches,
  ].whereType<String>().join(' ').toLowerCase();
  return haystack.contains(normalized);
}

num _metricValue(Object? first, [Object? second]) {
  for (final value in [first, second]) {
    if (value is num && value > 0) return value;
  }
  return -1;
}

String _formatCompactNumber(int? value) {
  if (value == null || value <= 0) return 'Not synced';
  if (value >= 1000000) {
    final millions = value / 1000000;
    return '${millions.toStringAsFixed(millions >= 10 ? 0 : 1).replaceAll('.0', '')}M';
  }
  if (value >= 1000) return '${(value / 1000).round()}k';
  return '$value';
}

String _formatPercent(num? value) {
  if (value == null || value <= 0) return 'Not synced';
  return '${value.toStringAsFixed(value >= 10 ? 0 : 1).replaceAll('.0', '')}%';
}

String _formatRating(num? value) {
  if (value == null || value <= 0) return 'New';
  return value.toStringAsFixed(1).replaceAll('.0', '');
}

String _formatApplicationDate(DateTime? value) {
  if (value == null) return 'Unknown';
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
  return '${months[value.month - 1]} ${value.day}';
}

String _titleCase(String value) {
  return value
      .split(RegExp(r'[\s_-]+'))
      .where((part) => part.isNotEmpty)
      .map(
        (part) => '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}',
      )
      .join(' ');
}

String _initials(String value) {
  final parts = value
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .take(2)
      .map((part) => part[0].toUpperCase());
  final initials = parts.join();
  return initials.isEmpty ? 'CR' : initials;
}
