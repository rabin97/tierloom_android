import 'package:flutter/material.dart';
import '../data/workspace_api_service.dart';
import '../../campaigns/data/campaign_models.dart';
import '../widgets/workspace_campaign_card.dart';
import 'workspace_create_campaign_screen.dart';
import 'workspace_campaign_details_screen.dart';

class CampaignBoardContent extends StatefulWidget {
  const CampaignBoardContent({
    super.key,
    required this.workspaceId,
    WorkspaceRepository? repository,
  }) : _repository = repository;

  final String workspaceId;
  final WorkspaceRepository? _repository;

  @override
  State<CampaignBoardContent> createState() => _CampaignBoardContentState();
}

class _CampaignBoardContentState extends State<CampaignBoardContent> {
  late final WorkspaceRepository _repository =
      widget._repository ?? WorkspaceApiService();
  List<CampaignRecord> _allCampaigns = [];
  List<CampaignRecord> _filteredCampaigns = [];

  bool _isLoading = true;
  String? _error;

  String _searchQuery = '';
  String _filter = 'ALL';

  final List<String> _filters = [
    'ALL',
    'OPEN',
    'LIVE',
    'DRAFT',
    'ARCHIVED',
    'PAUSED',
    'CLOSED',
    'COMPLETED',
    'CANCELLED',
  ];

  @override
  void initState() {
    super.initState();
    _loadCampaigns();
  }

  @override
  void dispose() {
    if (widget._repository == null) _repository.close();
    super.dispose();
  }

  Future<void> _loadCampaigns() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final campaigns = await _repository.fetchWorkspaceCampaigns(
        widget.workspaceId,
      );
      if (mounted) {
        setState(() {
          _allCampaigns = campaigns;
          _applyFilters();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _applyFilters() {
    _filteredCampaigns = _allCampaigns.where((campaign) {
      final matchesSearch =
          _searchQuery.isEmpty ||
          campaign.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          campaign.brand.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesStatus =
          _filter == 'ALL' || campaign.status.toUpperCase() == _filter;

      return matchesSearch && matchesStatus;
    }).toList();
  }

  void _openFilterMenu() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showMenu<String>(
      context: context,
      position: const RelativeRect.fromLTRB(220, 150, 20, 0),
      color: isDark ? const Color(0xFF111A23) : Colors.white,
      items: _filters.map((filter) {
        return PopupMenuItem<String>(
          value: filter,
          child: Row(
            children: [
              Icon(
                _filter == filter
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 18,
                color: _filter == filter
                    ? const Color(0xFF23D6A7)
                    : (isDark ? const Color(0xFF8294AA) : Colors.black45),
              ),
              const SizedBox(width: 10),
              Text(
                filter == 'ALL' ? 'All statuses' : filter,
                style: TextStyle(
                  color: isDark ? const Color(0xFFE6EEF8) : Colors.black87,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    ).then((value) {
      if (value == null) return;
      setState(() {
        _filter = value;
        _applyFilters();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final boardText = isDark ? const Color(0xFFE9EEF7) : Colors.black87;
    final mutedText = isDark ? const Color(0xFF8DA1B8) : Colors.black45;
    final controlFill = isDark ? const Color(0xFF101820) : Colors.white;
    final controlBorder = isDark
        ? const Color(0xFF2A3542)
        : Colors.black.withValues(alpha: 0.08);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                height: 40,
                decoration: BoxDecoration(
                  color: controlFill,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: controlBorder),
                ),
                child: TextField(
                  style: TextStyle(fontSize: 15, color: boardText),
                  cursorColor: const Color(0xFF23D6A7),
                  decoration: InputDecoration(
                    hintText: 'Search campaigns...',
                    hintStyle: TextStyle(color: mutedText, fontSize: 15),
                    prefixIcon: Icon(Icons.search, size: 20, color: mutedText),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val;
                      _applyFilters();
                    });
                  },
                ),
              ),
            ),
            const SizedBox(width: 12),
            _RoundBoardButton(
              icon: Icons.tune_rounded,
              tooltip: 'Filter campaigns',
              foreground: mutedText,
              background: controlFill,
              border: controlBorder,
              onPressed: _openFilterMenu,
            ),
            const SizedBox(width: 12),
            _RoundBoardButton(
              icon: Icons.add_rounded,
              tooltip: 'Create campaign',
              foreground: isDark ? const Color(0xFF070D16) : Colors.white,
              background: isDark ? Colors.white : const Color(0xFF0F172A),
              border: Colors.transparent,
              onPressed: () async {
                final created = await Navigator.of(context).push<bool>(
                  MaterialPageRoute<bool>(
                    builder: (_) => WorkspaceCreateCampaignScreen(
                      workspaceId: widget.workspaceId,
                      repository: _repository,
                    ),
                  ),
                );
                if (created == true && mounted) _loadCampaigns();
              },
            ),
          ],
        ),

        const SizedBox(height: 18),

        // List Content
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.all(40.0),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          Padding(
            padding: const EdgeInsets.all(40.0),
            child: Center(
              child: Text(
                'Error: $_error',
                style: const TextStyle(color: Colors.red),
              ),
            ),
          )
        else if (_filteredCampaigns.isEmpty)
          Padding(
            padding: const EdgeInsets.all(40.0),
            child: Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : Colors.white.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.1)
                      : Colors.black.withValues(alpha: 0.06),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.article_outlined,
                    size: 48,
                    color: isDark ? Colors.white30 : Colors.black26,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _searchQuery.isNotEmpty
                        ? 'No campaigns found for "$_searchQuery"'
                        : 'No campaigns yet',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _searchQuery.isNotEmpty
                        ? 'Try adjusting your filters.'
                        : 'Create your first campaign from the web dashboard.',
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? Colors.white54 : Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: _filteredCampaigns.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final campaign = _filteredCampaigns[index];
              return WorkspaceCampaignCard(
                campaign: campaign,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => WorkspaceCampaignDetailsScreen(
                        campaignId: campaign.id,
                        initialCampaign: campaign,
                        repository: _repository,
                      ),
                    ),
                  );
                },
              );
            },
          ),

        const SizedBox(height: 40),
      ],
    );
  }
}

class _RoundBoardButton extends StatelessWidget {
  const _RoundBoardButton({
    required this.icon,
    required this.tooltip,
    required this.foreground,
    required this.background,
    required this.border,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final Color foreground;
  final Color background;
  final Color border;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      tooltip: tooltip,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(40),
        backgroundColor: background,
        foregroundColor: foreground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: border),
        ),
      ),
    );
  }
}
