import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../../auth/data/auth_session_store.dart';
import '../../discover/utils/discover_colors.dart';
import '../../discover/widgets/discover_avatar.dart';
import '../data/campaign_api_service.dart';
import '../data/campaign_models.dart';
import '../utils/campaign_colors.dart';
import '../utils/campaign_helpers.dart';
import '../widgets/campaign_card.dart';
import '../widgets/campaign_empty_or_error.dart';
import '../widgets/campaign_feed_footer.dart';
import '../widgets/campaign_feed_header.dart';
import '../widgets/campaign_typography.dart';
import 'campaign_details_screen.dart';

class CampaignsScreen extends StatefulWidget {
  const CampaignsScreen({super.key, CampaignRepository? repository})
    : _repository = repository;

  final CampaignRepository? _repository;

  @override
  State<CampaignsScreen> createState() => _CampaignsScreenState();
}

class _CampaignsScreenState extends State<CampaignsScreen> {
  static const _pageSize = 12;

  late final CampaignRepository _repository;
  late final bool _ownsRepository;
  final _scrollController = ScrollController();

  CampaignMode _activeMode = CampaignMode.forYou;
  List<CampaignRecord> _campaigns = const [];
  int _page = 1;
  int _total = 0;
  bool _hasMore = true;
  bool _isInitialLoading = true;
  bool _isLoadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repository = widget._repository ?? CampaignApiService();
    _ownsRepository = widget._repository == null;
    _scrollController.addListener(_maybeLoadMore);
    _loadFirstPage();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_maybeLoadMore);
    _scrollController.dispose();
    if (_ownsRepository) _repository.close();
    super.dispose();
  }

  Future<void> _loadFirstPage() async {
    setState(() {
      _isInitialLoading = true;
      _error = null;
      _page = 1;
    });

    try {
      final result = await _repository.searchCampaigns(
        mode: _activeMode,
        page: 1,
        limit: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        _campaigns = result.campaigns;
        _total = result.meta.total;
        _hasMore = result.meta.hasMore;
        _page = result.meta.page;
      });
      _queueLoadMoreIfNeeded();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = campaignErrorMessage(error));
    } finally {
      if (mounted) setState(() => _isInitialLoading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_isInitialLoading || _isLoadingMore || !_hasMore) return;

    setState(() {
      _isLoadingMore = true;
      _error = null;
    });

    try {
      final result = await _repository.searchCampaigns(
        mode: _activeMode,
        page: _page + 1,
        limit: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        final seenIds = _campaigns.map((c) => c.id).toSet();
        _campaigns = [
          ..._campaigns,
          ...result.campaigns.where((c) => !seenIds.contains(c.id)),
        ];
        _total = result.meta.total;
        _hasMore = result.meta.hasMore;
        _page = result.meta.page;
      });
      _queueLoadMoreIfNeeded();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = campaignErrorMessage(error));
    } finally {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  void _setMode(CampaignMode mode) {
    if (_activeMode == mode) return;
    setState(() {
      _activeMode = mode;
      _campaigns = const [];
      _hasMore = true;
      _total = 0;
    });
    _loadFirstPage();
  }

  void _maybeLoadMore() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.extentAfter < 700) _loadMore();
  }

  void _queueLoadMoreIfNeeded() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _maybeLoadMore();
    });
  }

  Future<void> _openDetails(CampaignRecord campaign) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CampaignDetailsScreen(
          campaignId: campaign.id,
          initialCampaign: campaign,
          repository: _repository,
          onCampaignUpdated: _replaceCampaign,
        ),
      ),
    );
  }

  void _replaceCampaign(CampaignRecord updated) {
    setState(() {
      _campaigns = _campaigns
          .map((c) => c.id == updated.id ? updated : c)
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = CampaignColors.of(context);
    final mode = _activeMode;

    return CampaignTypography(
      child: Material(
        color: colors.background,
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: colors.accent,
            onRefresh: _loadFirstPage,
            child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: _CampaignTopBar(colors: colors, title: 'Campaigns'),
                ),
                SliverToBoxAdapter(
                  child: CampaignFeedHeader(
                    colors: colors,
                    mode: mode,
                    total: _total,
                    onModeChange: _setMode,
                  ),
                ),
                if (_isInitialLoading)
                  SliverFillRemaining(
                    child: Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colors.accent,
                      ),
                    ),
                  )
                else if (_campaigns.isEmpty && _error != null)
                  SliverFillRemaining(
                    child: CampaignEmptyOrError(
                      colors: colors,
                      title: 'We could not load live campaigns',
                      message: _error!,
                      actionLabel: 'Retry',
                      onAction: _loadFirstPage,
                    ),
                  )
                else if (_campaigns.isEmpty)
                  SliverFillRemaining(
                    child: CampaignEmptyOrError(
                      colors: colors,
                      title: mode == CampaignMode.applied
                          ? 'No applied campaigns yet'
                          : 'No campaigns in this view',
                      message: mode == CampaignMode.applied
                          ? 'Campaigns move here after you send a pitch.'
                          : 'No campaigns match this view right now.',
                      actionLabel: 'Refresh',
                      onAction: _loadFirstPage,
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    sliver: SliverList.separated(
                      itemCount: _campaigns.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final campaign = _campaigns[index];
                        return CampaignCard(
                          key: ValueKey(campaign.id),
                          campaign: campaign,
                          colors: colors,
                          onDetails: () => _openDetails(campaign),
                        );
                      },
                    ),
                  ),
                if (!_isInitialLoading &&
                    _campaigns.isNotEmpty &&
                    (_hasMore || _isLoadingMore || _error != null))
                  SliverToBoxAdapter(
                    child: CampaignFeedFooter(
                      colors: colors,
                      isLoading: _isLoadingMore,
                      error: _error,
                      onRetry: _loadMore,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CampaignTopBar extends StatelessWidget {
  const _CampaignTopBar({required this.colors, required this.title});

  final CampaignColors colors;
  final String title;

  @override
  Widget build(BuildContext context) {
    final user = authSessionStore.user;
    final displayName = user?.displayName.isNotEmpty == true
        ? user!.displayName
        : 'Tierloom';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 7, 16, 8),
        child: SizedBox(
          height: 44,
          child: Row(
            children: [
              Tooltip(
                message: 'Open user menu',
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Scaffold.maybeOf(context)?.openDrawer(),
                  child: DiscoverAvatar(
                    name: displayName,
                    imageUrl: user?.avatarUrl,
                    size: 36,
                    colors: DiscoverColors.of(context),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleLarge.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                    fontFamilyFallback: campaignFontFallback,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
