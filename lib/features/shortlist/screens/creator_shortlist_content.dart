import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/data/auth_session_store.dart';
import '../../auth/data/auth_models.dart';
import '../../settings/data/settings_api_service.dart';
import '../data/shortlist_api_service.dart';
import '../data/shortlist_models.dart';
import '../widgets/premium_upsell_banner.dart';
import '../widgets/creator_card.dart';
import '../widgets/shortlist_metrics.dart';
import '../../premium/screens/premium_upgrade_screen.dart';

class CreatorShortlistContent extends StatefulWidget {
  const CreatorShortlistContent({super.key, this.campaignId});

  final String? campaignId;

  @override
  State<CreatorShortlistContent> createState() => _CreatorShortlistContentState();
}

class _CreatorShortlistContentState extends State<CreatorShortlistContent> {
  late final ShortlistRepository _shortlistRepo;
  late final SettingsRepository _settingsRepo;

  bool _isLoadingPremium = true;
  bool _isPremium = false;

  bool _isLoadingShortlist = false;
  String? _error;
  List<CreatorShortlistItem> _creators = [];
  String? _activeShortlistId;
  
  String _searchQuery = '';
  List<CreatorShortlistStatus> _activeFilters = [];

  @override
  void initState() {
    super.initState();
    _shortlistRepo = ShortlistApiService();
    _settingsRepo = SettingsApiService();
    _checkPremiumStatus();
  }

  @override
  void dispose() {
    _shortlistRepo.close();
    _settingsRepo.close();
    super.dispose();
  }

  Future<void> _checkPremiumStatus() async {
    final user = authSessionStore.user;
    if (user?.subscriptionTier == SubscriptionTier.premium) {
      setState(() {
        _isPremium = true;
        _isLoadingPremium = false;
      });
      _fetchShortlist();
      return;
    }

    try {
      final subscription = await _settingsRepo.fetchSubscription();
      if (!mounted) return;
      setState(() {
        _isPremium = subscription.isPremium;
        _isLoadingPremium = false;
      });
      if (_isPremium) {
        _fetchShortlist();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingPremium = false;
      });
    }
  }

  Future<void> _fetchShortlist() async {
    setState(() {
      _isLoadingShortlist = true;
      _error = null;
    });

    try {
      final user = authSessionStore.user;
      final workspaceId = user?.brandProfile?.workspaceId ?? user?.agencyProfile?.workspaceId;
      
      if (workspaceId == null) {
        setState(() {
          _error = 'No workspace found.';
          _isLoadingShortlist = false;
        });
        return;
      }

      final lists = await _shortlistRepo.listShortlists(
        workspaceId: workspaceId,
        campaignId: widget.campaignId,
      );

      if (lists.isNotEmpty) {
        final firstListId = lists.first['id'] as String;
        _activeShortlistId = firstListId;
        final details = await _shortlistRepo.getShortlist(firstListId);
        if (!mounted) return;
        setState(() {
          _creators = details.entries;
          _isLoadingShortlist = false;
        });
      } else {
        if (widget.campaignId != null) {
          final newShortlist = await _shortlistRepo.generateShortlist(widget.campaignId!);
          if (!mounted) return;
          _activeShortlistId = newShortlist.id;
          setState(() {
            _creators = newShortlist.entries;
            _isLoadingShortlist = false;
          });
        } else {
          setState(() {
            _isLoadingShortlist = false;
          });
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoadingShortlist = false;
      });
    }
  }
  
  Future<void> _updateCreatorStatus(CreatorShortlistItem creator, CreatorShortlistStatus newStatus) async {
    if (_activeShortlistId == null || creator.entryId == null) return;
    try {
      final updated = await _shortlistRepo.updateCreatorStatus(
        shortlistId: _activeShortlistId!,
        entryId: creator.entryId!,
        status: newStatus,
      );
      if (!mounted) return;
      setState(() {
        final index = _creators.indexWhere((c) => c.id == creator.id);
        if (index != -1) {
          _creators[index] = updated;
        }
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update status: $e')),
      );
    }
  }

  void _onUpgradePressed() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PremiumUpgradeScreen(
          onBack: () => Navigator.of(context).pop(),
        ),
      ),
    ).then((_) => _checkPremiumStatus());
  }

  List<CreatorShortlistItem> get _filteredCreators {
    List<CreatorShortlistItem> filtered = List.from(_creators);
    
    // Sort by match score
    filtered.sort((a, b) => b.matchScore.compareTo(a.matchScore));

    // Filter by status
    if (_activeFilters.isNotEmpty) {
      filtered = filtered.where((c) => _activeFilters.contains(c.status)).toList();
    }

    // Filter by search query
    if (_searchQuery.trim().isNotEmpty) {
      final query = _searchQuery.trim().toLowerCase();
      filtered = filtered.where((c) {
        return c.name.toLowerCase().contains(query) ||
               c.username.toLowerCase().contains(query) ||
               c.niche.toLowerCase().contains(query) ||
               c.headline.toLowerCase().contains(query);
      }).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_isLoadingPremium)
          const Padding(
            padding: EdgeInsets.all(40.0),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (!_isPremium)
          PremiumUpsellBanner(
            onUpgradePressed: _onUpgradePressed,
          )
        else if (_isLoadingShortlist)
          Padding(
            padding: const EdgeInsets.all(40.0),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(color: AppColors.secondary),
                  const SizedBox(height: 16),
                  Text(
                    'Scanning creators...',
                    style: TextStyle(
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tierloom is scoring every eligible creator. This usually takes a few seconds.',
                    style: TextStyle(
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else if (_error != null)
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.errorContainerLight,
            child: Text(_error!, style: const TextStyle(color: AppColors.errorLight)),
          )
        else if (_creators.isEmpty)
          Padding(
            padding: const EdgeInsets.all(40.0),
            child: Center(
              child: Text(
                'No creators matched yet.',
                style: TextStyle(
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          )
        else
          _buildActiveShortlist(isDark),
      ],
    );
  }

  Widget _buildActiveShortlist(bool isDark) {
    final filtered = _filteredCreators;
    final priorityCount = _creators.where((c) => c.status == CreatorShortlistStatus.priority).length;
    final negotiatingCount = _creators.where((c) => c.status == CreatorShortlistStatus.negotiating).length;
    final avgMatch = _creators.isNotEmpty ? (_creators.map((c) => c.matchScore).reduce((a, b) => a + b) / _creators.length).round() : 0;
    final fastestReply = _creators.isNotEmpty ? _creators.first.responseTime : '–';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ShortlistMetrics(
          shortlistedCount: _creators.length,
          priorityCount: priorityCount,
          averageMatch: avgMatch,
          negotiatingCount: negotiatingCount,
          fastestReply: fastestReply,
        ),
        const SizedBox(height: 24),
        _buildFilterBar(isDark),
        const SizedBox(height: 24),
        if (filtered.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Text(
                'No creators match this view. Try a different status or search term.',
                textAlign: TextAlign.center,
                style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
              ),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 400,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              mainAxisExtent: 480,
            ),
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              return CreatorCard(
                creator: filtered[index],
                onStatusChange: (status) => _updateCreatorStatus(filtered[index], status),
              );
            },
          ),
      ],
    );
  }

  Widget _buildFilterBar(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceElevatedDark : AppColors.surfaceElevatedLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Search creators',
                prefixIcon: const Icon(Icons.search_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
            ),
          ),
          const SizedBox(width: 12),
          PopupMenuButton<CreatorShortlistStatus>(
            icon: Icon(
              Icons.filter_list_rounded,
              color: _activeFilters.isNotEmpty 
                  ? AppColors.secondary 
                  : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
            ),
            onSelected: (status) {
              setState(() {
                if (_activeFilters.contains(status)) {
                  _activeFilters.remove(status);
                } else {
                  _activeFilters.add(status);
                }
              });
            },
            itemBuilder: (context) {
              return CreatorShortlistStatus.values.map((status) {
                final isSelected = _activeFilters.contains(status);
                return PopupMenuItem(
                  value: status,
                  child: Row(
                    children: [
                      Icon(
                        isSelected ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                        color: isSelected ? AppColors.secondary : null,
                      ),
                      const SizedBox(width: 8),
                      Text(status.label),
                    ],
                  ),
                );
              }).toList();
            },
          ),
        ],
      ),
    );
  }
}
