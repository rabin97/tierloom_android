import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../../campaigns/data/campaign_models.dart';
import '../data/workspace_api_service.dart';
import '../data/workspace_models.dart';
import '../utils/workspace_helpers.dart';

class WorkspaceCampaignDetailsScreen extends StatefulWidget {
  const WorkspaceCampaignDetailsScreen({
    super.key,
    required this.campaignId,
    required this.repository,
    this.initialCampaign,
  });

  final String campaignId;
  final WorkspaceRepository repository;
  final CampaignRecord? initialCampaign;

  @override
  State<WorkspaceCampaignDetailsScreen> createState() =>
      _WorkspaceCampaignDetailsScreenState();
}

class _WorkspaceCampaignDetailsScreenState
    extends State<WorkspaceCampaignDetailsScreen> {
  CampaignRecord? _campaign;
  List<WorkspaceCampaignApplication> _applications = const [];
  bool _isLoading = true;
  bool _applicationsLoading = true;
  String? _error;
  String? _applicationsError;

  @override
  void initState() {
    super.initState();
    _campaign = widget.initialCampaign;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = _campaign == null;
      _applicationsLoading = true;
      _error = null;
      _applicationsError = null;
    });

    try {
      final campaign = await widget.repository.fetchWorkspaceCampaign(
        widget.campaignId,
      );
      if (!mounted) return;
      setState(() => _campaign = campaign);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = workspaceErrorMessage(error));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }

    try {
      final applications = await widget.repository.fetchCampaignApplications(
        widget.campaignId,
      );
      if (!mounted) return;
      setState(() => _applications = applications);
    } catch (error) {
      if (!mounted) return;
      setState(() => _applicationsError = workspaceErrorMessage(error));
    } finally {
      if (mounted) setState(() => _applicationsLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = _PreviewPalette.of(context);
    final campaign = _campaign;

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        toolbarHeight: 60,
        backgroundColor: palette.background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        leadingWidth: 56,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Close preview',
        ),
        title: Text(
          'Campaign preview',
          style: AppTextStyles.titleMedium.copyWith(
            color: palette.textSecondary,
            fontSize: 18,
            letterSpacing: 0,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: PopupMenuButton<String>(
              position: PopupMenuPosition.under,
              onSelected: (value) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(value)),
                );
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'Manage applications from the web dashboard.',
                  child: Row(
                    children: [
                      Icon(Icons.people_alt_outlined, color: palette.textPrimary, size: 20),
                      const SizedBox(width: 12),
                      const Text('View applications'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'Archive campaign from the web dashboard.',
                  child: Row(
                    children: [
                      Icon(Icons.archive_outlined, color: palette.error, size: 20),
                      const SizedBox(width: 12),
                      Text('Archive campaign', style: TextStyle(color: palette.error)),
                    ],
                  ),
                ),
              ],
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  border: Border.all(color: palette.border),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Actions',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.keyboard_arrow_down,
                      size: 18,
                      color: palette.textPrimary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(color: palette.border, height: 1),
        ),
      ),
      body: _isLoading && campaign == null
          ? Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: palette.accent,
              ),
            )
          : campaign == null
          ? _PreviewError(
              palette: palette,
              message: _error ?? 'The campaign could not be loaded.',
              onRetry: _load,
            )
          : RefreshIndicator(
              color: palette.accent,
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
                children: [
                  if (_error != null) ...[
                    _InlineNotice(
                      palette: palette,
                      message: _error!,
                      onRetry: _load,
                    ),
                    const SizedBox(height: 24),
                  ],
                  _HeroBrief(campaign: campaign, palette: palette),
                  const SizedBox(height: 24),
                  _StatsCapsule(campaign: campaign, palette: palette),
                  const SizedBox(height: 24),
                  _SpecGrid(campaign: campaign, palette: palette),
                  const SizedBox(height: 24),
                  if (campaign.dos.isNotEmpty || campaign.donts.isNotEmpty) ...[
                    const SizedBox(height: 36),
                    Divider(color: palette.border, height: 1),
                    const SizedBox(height: 30),
                    _GuidanceSection(campaign: campaign, palette: palette),
                  ],
                  if (campaign.product != null) ...[
                    const SizedBox(height: 36),
                    Divider(color: palette.border, height: 1),
                    const SizedBox(height: 30),
                    _ProductSection(campaign: campaign, palette: palette),
                  ],
                ],
              ),
            ),
    );
  }
}

class _HeroBrief extends StatelessWidget {
  const _HeroBrief({required this.campaign, required this.palette});

  final CampaignRecord campaign;
  final _PreviewPalette palette;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _OutlinePill(label: campaign.status, palette: palette),
            _OutlinePill(label: _campaignModeLabel(campaign), palette: palette),
          ],
        ),
        const SizedBox(height: 22),
        Text(
          campaign.title,
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: 24,
            height: 1.15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 24),
        _BriefText(text: _briefText(campaign), palette: palette),
      ],
    );
  }
}

class _BriefText extends StatelessWidget {
  const _BriefText({required this.text, required this.palette});

  final String text;
  final _PreviewPalette palette;

  @override
  Widget build(BuildContext context) {
    final lines = text.split('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: lines.map((line) {
        final trimmed = line.trim();
        if (trimmed.isEmpty) return const SizedBox(height: 4);
        final isBullet = trimmed.startsWith('• ') || trimmed.startsWith('- ');
        final content = isBullet ? trimmed.substring(2).trim() : trimmed;
        final isHeading =
            !isBullet &&
            content.length <= 34 &&
            !RegExp(r'[.!?,:]$').hasMatch(content);

        if (isBullet) {
          return Padding(
            padding: const EdgeInsets.only(left: 10, bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '•',
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 16,
                    height: 1.35,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    content,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 15,
                      height: 1.45,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Padding(
          padding: EdgeInsets.only(bottom: isHeading ? 6 : 8, top: 0),
          child: Text(
            content,
            style: TextStyle(
              color: isHeading ? palette.textSecondary : palette.textSecondary,
              fontSize: isHeading ? 18 : 15,
              height: isHeading ? 1.3 : 1.5,
              fontWeight: isHeading ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _StatsCapsule extends StatelessWidget {
  const _StatsCapsule({required this.campaign, required this.palette});

  final CampaignRecord campaign;
  final _PreviewPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        color: palette.capsule,
        borderRadius: BorderRadius.circular(8),
      ),
      child: _CapsuleMetric(
        label: 'Deliverables',
        value: _deliverablesSummary(campaign),
        palette: palette,
      ),
    );
  }
}

class _SpecGrid extends StatelessWidget {
  const _SpecGrid({required this.campaign, required this.palette});

  final CampaignRecord campaign;
  final _PreviewPalette palette;

  @override
  Widget build(BuildContext context) {
    final specs = <_SpecItem>[
      _SpecItem(
        Icons.location_on_outlined,
        'Location',
        _locationText(campaign),
      ),
      _SpecItem(Icons.adjust_rounded, 'Age group', _ageText(campaign)),
      _SpecItem(Icons.paid_outlined, 'Budget', campaign.budgetLabel),
      _SpecItem(
        Icons.groups_outlined,
        'Creators',
        '${campaign.maxCreators} needed',
      ),
      _SpecItem(Icons.badge_outlined, 'Collaboration', campaign.typeLabel),
      _SpecItem(
        Icons.auto_awesome_outlined,
        'Tier requirement',
        campaign.tierRequirement == 'ANY'
            ? 'Open to all tiers'
            : _titleCaseValue(campaign.tierRequirement),
      ),
      _SpecItem(Icons.people_outline, 'Gender', _genderText(campaign)),
      _SpecItem(Icons.bar_chart_outlined, 'Niches', _nicheText(campaign)),
    ];

    return GridView.builder(
      itemCount: specs.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 18,
        crossAxisSpacing: 14,
        childAspectRatio: 2.8,
      ),
      itemBuilder: (context, index) {
        final spec = specs[index];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(spec.icon, color: palette.textMuted, size: 17),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    spec.label.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.textMuted,
                      fontSize: 14,
                      letterSpacing: 2.8,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              spec.value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 16,
                height: 1.25,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ApplicationsSection extends StatelessWidget {
  const _ApplicationsSection({
    required this.campaign,
    required this.applications,
    required this.isLoading,
    required this.error,
    required this.palette,
    required this.onRetry,
  });

  final CampaignRecord campaign;
  final List<WorkspaceCampaignApplication> applications;
  final bool isLoading;
  final String? error;
  final _PreviewPalette palette;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final displayCount = applications.isNotEmpty
        ? applications.length
        : campaign.applicationCount;

    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Applications',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Review creator applications on a dedicated page scoped to this campaign.',
                      style: TextStyle(
                        color: palette.textMuted,
                        fontSize: 15,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              _LightPill(
                label:
                    '$displayCount application${displayCount == 1 ? '' : 's'}',
              ),
            ],
          ),
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.all(26),
            decoration: BoxDecoration(
              color: const Color(0xFF171C2A),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: palette.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isLoading)
                  Row(
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: palette.accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Loading applications...',
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  )
                else if (error != null)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          error!,
                          style: TextStyle(
                            color: palette.error,
                            fontSize: 17,
                            height: 1.4,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: onRetry,
                        child: const Text('Retry'),
                      ),
                    ],
                  )
                else if (applications.isEmpty)
                  Text(
                    'No creator applications have been submitted for this campaign yet.',
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 16,
                      height: 1.45,
                    ),
                  )
                else
                  ...applications
                      .take(4)
                      .map(
                        (application) => Padding(
                          padding: const EdgeInsets.only(bottom: 18),
                          child: _ApplicationRow(
                            application: application,
                            palette: palette,
                          ),
                        ),
                      ),
                if (!isLoading && error == null && applications.length > 4) ...[
                  const SizedBox(height: 2),
                  Text(
                    '+${applications.length - 4} more application${applications.length - 4 == 1 ? '' : 's'}',
                    style: TextStyle(
                      color: palette.textMuted,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ApplicationRow extends StatelessWidget {
  const _ApplicationRow({required this.application, required this.palette});

  final WorkspaceCampaignApplication application;
  final _PreviewPalette palette;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: palette.capsule,
          backgroundImage: application.avatarUrl == null
              ? null
              : NetworkImage(application.avatarUrl!),
          child: application.avatarUrl == null
              ? Text(
                  _initials(application.creatorName),
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                )
              : null,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      application.creatorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _ApplicationStatusPill(
                    status: application.status,
                    palette: palette,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                [
                  if (application.creatorHandle.isNotEmpty)
                    application.creatorHandle,
                  if (application.primaryPlatform != null)
                    _titleCaseValue(application.primaryPlatform!),
                  if (application.followersCount != null)
                    '${_compactNumber(application.followersCount!)} followers',
                ].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: palette.textMuted, fontSize: 14),
              ),
              if (application.pitchMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  application.pitchMessage!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 14,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ApplicationStatusPill extends StatelessWidget {
  const _ApplicationStatusPill({required this.status, required this.palette});

  final String status;
  final _PreviewPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: palette.capsule,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.border),
      ),
      child: Text(
        _titleCaseValue(status),
        style: TextStyle(
          color: palette.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _GuidanceSection extends StatelessWidget {
  const _GuidanceSection({required this.campaign, required this.palette});

  final CampaignRecord campaign;
  final _PreviewPalette palette;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Do\'s and don\'ts',
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 22),
        if (campaign.dos.isNotEmpty) ...[
          _GuidancePanel(
            title: 'Do\'s',
            items: campaign.dos,
            accent: const Color(0xFF20D6A3),
            background: const Color(0xFF0D2630),
            border: const Color(0xFF164A4F),
            palette: palette,
          ),
        ],
        if (campaign.dos.isNotEmpty && campaign.donts.isNotEmpty)
          const SizedBox(height: 22),
        if (campaign.donts.isNotEmpty)
          _GuidancePanel(
            title: 'Don\'ts',
            items: campaign.donts,
            accent: const Color(0xFFFF4778),
            background: const Color(0xFF211827),
            border: const Color(0xFF533044),
            palette: palette,
          ),
      ],
    );
  }
}

class _ProductSection extends StatelessWidget {
  const _ProductSection({required this.campaign, required this.palette});

  final CampaignRecord campaign;
  final _PreviewPalette palette;

  @override
  Widget build(BuildContext context) {
    final product = campaign.product!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Free product',
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF343947),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 96,
                height: 96,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: product.imageUrl == null
                    ? Icon(
                        Icons.inventory_2_outlined,
                        color: palette.textMuted,
                        size: 34,
                      )
                    : Image.network(product.imageUrl!, fit: BoxFit.cover),
              ),
              const SizedBox(width: 22),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      product.description,
                      style: TextStyle(
                        color: palette.textMuted,
                        fontSize: 15,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CapsuleMetric extends StatelessWidget {
  const _CapsuleMetric({
    required this.label,
    required this.value,
    required this.palette,
    this.valueColor,
    this.large = false,
  });

  final String label;
  final String value;
  final _PreviewPalette palette;
  final Color? valueColor;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: palette.textMuted,
            fontSize: 14,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.8,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: valueColor ?? palette.textPrimary,
            fontSize: large ? 20 : 16,
            fontWeight: FontWeight.w800,
            height: 1.15,
          ),
        ),
      ],
    );
  }
}

class _OutlinePill extends StatelessWidget {
  const _OutlinePill({required this.label, required this.palette});

  final String label;
  final _PreviewPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF062B30),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFF1B7A75)),
      ),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          color: Color(0xFFD9FFF3),
          fontSize: 14,
          fontWeight: FontWeight.w800,
          letterSpacing: 2.4,
        ),
      ),
    );
  }
}

class _LightPill extends StatelessWidget {
  const _LightPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF070D16),
          fontWeight: FontWeight.w800,
          fontSize: 16,
        ),
      ),
    );
  }
}

class _GuidancePanel extends StatelessWidget {
  const _GuidancePanel({
    required this.title,
    required this.items,
    required this.accent,
    required this.background,
    required this.border,
    required this.palette,
  });

  final String title;
  final List<String> items;
  final Color accent;
  final Color background;
  final Color border;
  final _PreviewPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: accent,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '•',
                    style: TextStyle(
                      color: accent,
                      fontSize: 18,
                      height: 1.15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 15,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineNotice extends StatelessWidget {
  const _InlineNotice({
    required this.palette,
    required this.message,
    required this.onRetry,
  });

  final _PreviewPalette palette;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(message, style: TextStyle(color: palette.error)),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

class _PreviewError extends StatelessWidget {
  const _PreviewError({
    required this.palette,
    required this.message,
    required this.onRetry,
  });

  final _PreviewPalette palette;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, color: palette.error, size: 44),
            const SizedBox(height: 14),
            Text(
              'Campaign not found',
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: palette.textSecondary, fontSize: 16),
            ),
            const SizedBox(height: 18),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _SpecItem {
  const _SpecItem(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;
}

class _PreviewPalette {
  const _PreviewPalette({
    required this.background,
    required this.card,
    required this.capsule,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.error,
  });

  final Color background;
  final Color card;
  final Color capsule;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color error;

  static _PreviewPalette of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return const _PreviewPalette(
        background: Color(0xFF050918),
        card: Color(0xFF101422),
        capsule: Color(0xFF061D25),
        border: Color(0xFF252C3D),
        textPrimary: Color(0xFFF9FAFF),
        textSecondary: Color(0xFFCAD2DF),
        textMuted: Color(0xFF8290AB),
        accent: Color(0xFF20D6A3),
        error: Color(0xFFFF4778),
      );
    }
    return const _PreviewPalette(
      background: Color(0xFFF8FAFC),
      card: Colors.white,
      capsule: Color(0xFFEAF8F5),
      border: Color(0xFFE2E8F0),
      textPrimary: Color(0xFF0F172A),
      textSecondary: Color(0xFF475569),
      textMuted: Color(0xFF64748B),
      accent: Color(0xFF0891B2),
      error: Color(0xFFBE123C),
    );
  }
}

String _briefText(CampaignRecord campaign) {
  final converted = campaign.description
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n\n')
      .replaceAll(RegExp(r'<li>', caseSensitive: false), '\n• ')
      .replaceAll(RegExp(r'</li>', caseSensitive: false), '')
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
  return converted;
}

String _campaignModeLabel(CampaignRecord campaign) {
  if (!campaign.isPublic) return 'Private';
  return 'Open call';
}

String _deliverablesSummary(CampaignRecord campaign) {
  final deliverables = campaign.deliverables;
  final parts = <String>[];
  if (deliverables.reels > 0) {
    parts.add(
      '${deliverables.reels} reel${deliverables.reels == 1 ? '' : 's'}',
    );
  }
  if (deliverables.stories > 0) {
    parts.add(
      '${deliverables.stories} stor${deliverables.stories == 1 ? 'y' : 'ies'}',
    );
  }
  if (deliverables.posts > 0) {
    parts.add(
      '${deliverables.posts} post${deliverables.posts == 1 ? '' : 's'}',
    );
  }
  if (deliverables.videos > 0) {
    parts.add(
      '${deliverables.videos} video${deliverables.videos == 1 ? '' : 's'}',
    );
  }
  return parts.isEmpty ? 'Custom deliverables' : parts.join(' • ');
}

String _matchScoreText(CampaignRecord campaign) {
  if (campaign.matchScore <= 0) return '-';
  return '${campaign.matchScore}/100 fit';
}

String _locationText(CampaignRecord campaign) {
  if (campaign.targetCountries.isEmpty) return 'Not specified';
  if (campaign.targetCountries.length == 1) {
    return campaign.targetCountries.first;
  }
  return campaign.targetCountries.join(', ');
}

String _ageText(CampaignRecord campaign) {
  if (campaign.targetAgeGroups.isEmpty) return 'Not specified';
  return campaign.targetAgeGroups
      .map((age) {
        return age
            .replaceAll('AGE_', '')
            .replaceAll('_PLUS', '+')
            .replaceAll('_', '-')
            .toLowerCase();
      })
      .join(', ');
}

String _genderText(CampaignRecord campaign) {
  if (campaign.targetGenders.isEmpty) return 'Not specified';
  return campaign.targetGenders.map(_titleCaseValue).join(', ');
}

String _nicheText(CampaignRecord campaign) {
  if (campaign.requiredNiches.isEmpty) return 'Not specified';
  return campaign.requiredNiches.map(_titleCaseValue).join(', ');
}

String _titleCaseValue(String value) => value
    .toLowerCase()
    .split(RegExp(r'[_\s-]+'))
    .where((part) => part.isNotEmpty)
    .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
    .join(' ');

String _initials(String value) {
  final parts = value
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'TL';
  if (parts.length == 1) {
    final word = parts.first;
    return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

String _compactNumber(int value) {
  if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
  if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}K';
  return '$value';
}
