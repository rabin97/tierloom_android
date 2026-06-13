import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_text_styles.dart';
import '../../campaigns/data/campaign_api_service.dart';
import '../../campaigns/screens/campaign_details_screen.dart';
import '../../discover/discover_screen.dart';
import '../../discover/utils/discover_colors.dart';
import '../../discover/widgets/discover_avatar.dart';
import '../../profile/profile_screen.dart';
import '../data/search_api_service.dart';
import '../data/search_models.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.initialQuery, this.initialType});

  final String? initialQuery;
  final GlobalSearchType? initialType;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const _pageSize = 20;
  static const _tabs = [
    GlobalSearchType.posts,
    GlobalSearchType.creators,
    GlobalSearchType.campaigns,
  ];

  late final GlobalSearchRepository _repository;
  late final TextEditingController _queryController;
  final _searchFocusNode = FocusNode();

  GlobalSearchType _type = GlobalSearchType.posts;
  GlobalSearchPage _result = const GlobalSearchPage.empty();
  bool _isLoading = false;
  String? _error;
  int _requestSerial = 0;

  @override
  void initState() {
    super.initState();
    _repository = GlobalSearchApiService();
    _type = widget.initialType ?? GlobalSearchType.posts;
    _queryController = TextEditingController(
      text: widget.initialQuery?.trim().toLowerCase() ?? '',
    );

    final initialQuery = _queryController.text.trim();
    if (initialQuery.isNotEmpty) {
      _runSearch(query: initialQuery, type: _type);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocusNode.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _repository.close();
    _queryController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _submitSearch(String value) async {
    final query = value.trim().toLowerCase();
    _queryController.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    await _runSearch(query: query, type: _type);
  }

  Future<void> _runSearch({
    required String query,
    required GlobalSearchType type,
    int page = 1,
  }) async {
    final trimmed = query.trim();
    final serial = ++_requestSerial;

    if (trimmed.isEmpty) {
      setState(() {
        _type = type;
        _result = GlobalSearchPage.empty(type: type);
        _isLoading = false;
        _error = null;
      });
      return;
    }

    setState(() {
      _type = type;
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await _repository.search(
        query: trimmed,
        type: type,
        page: page,
        limit: _pageSize,
      );
      if (!mounted || serial != _requestSerial) return;
      setState(() => _result = result);
    } catch (_) {
      if (!mounted || serial != _requestSerial) return;
      setState(() => _error = 'Search is unavailable right now.');
    } finally {
      if (mounted && serial == _requestSerial) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = DiscoverColors.of(context);
    final hasQuery = _queryController.text.trim().isNotEmpty;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: colors.systemOverlayStyle(context),
      child: Scaffold(
        backgroundColor: colors.chrome,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _SearchChrome(
                colors: colors,
                controller: _queryController,
                focusNode: _searchFocusNode,
                onBack: () => Navigator.of(context).pop(),
                onSubmitted: _submitSearch,
              ),
              Expanded(
                child: ColoredBox(
                  color: colors.background,
                  child: CustomScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      SliverToBoxAdapter(child: _buildTabs(colors)),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                        sliver: SliverList.list(
                          children: [
                            _buildSummary(colors, hasQuery),
                            const SizedBox(height: 14),
                            _buildResults(colors, hasQuery),
                            if (_result.totalPages > 1) ...[
                              const SizedBox(height: 14),
                              _PaginationBar(
                                colors: colors,
                                page: _result.page,
                                totalPages: _result.totalPages,
                                onPrevious: _result.page <= 1
                                    ? null
                                    : () => _runSearch(
                                        query: _queryController.text,
                                        type: _type,
                                        page: _result.page - 1,
                                      ),
                                onNext: _result.page >= _result.totalPages
                                    ? null
                                    : () => _runSearch(
                                        query: _queryController.text,
                                        type: _type,
                                        page: _result.page + 1,
                                      ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabs(DiscoverColors colors) {
    return Container(
      color: colors.background,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _tabs
              .map((type) {
                final active = type == _type;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    selected: active,
                    showCheckmark: false,
                    onSelected: (_) =>
                        _runSearch(query: _queryController.text, type: type),
                    avatar: Icon(
                      _iconFor(type),
                      size: 18,
                      color: active ? Colors.white : colors.textSecondary,
                    ),
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(type.label),
                        const SizedBox(width: 8),
                        Text(_formatCount(_result.counts.countFor(type))),
                      ],
                    ),
                    labelStyle: AppTextStyles.labelLarge.copyWith(
                      color: active ? Colors.white : colors.textSecondary,
                      letterSpacing: 0,
                    ),
                    selectedColor: const Color(0xFF8B5CF6),
                    backgroundColor: colors.card,
                    side: BorderSide(
                      color: active ? Colors.transparent : colors.border,
                    ),
                    shape: const StadiumBorder(),
                  ),
                );
              })
              .toList(growable: false),
        ),
      ),
    );
  }

  Widget _buildSummary(DiscoverColors colors, bool hasQuery) {
    final label = _tabs
        .firstWhere((tab) => tab == _type, orElse: () => GlobalSearchType.posts)
        .label;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          hasQuery
              ? '$label for "${_queryController.text.trim()}"'
              : 'Search Tierloom',
          style: AppTextStyles.headlineSmall.copyWith(
            color: colors.textPrimary,
            letterSpacing: 0,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          hasQuery
              ? '${_formatCount(_result.total)} indexed result${_result.total == 1 ? '' : 's'}'
              : 'Find posts first, then switch filters for creators or campaigns.',
          style: AppTextStyles.bodyMedium.copyWith(
            color: colors.textMuted,
            letterSpacing: 0,
          ),
        ),
      ],
    );
  }

  Widget _buildResults(DiscoverColors colors, bool hasQuery) {
    if (_isLoading) return _SearchSkeleton(colors: colors);

    if (_error != null) {
      return _SearchStateCard(
        colors: colors,
        icon: Icons.wifi_off_rounded,
        title: 'Search unavailable',
        message: _error!,
        actionLabel: 'Retry',
        onAction: () => _runSearch(query: _queryController.text, type: _type),
      );
    }

    if (_result.results.isEmpty) {
      return _SearchStateCard(
        colors: colors,
        icon: hasQuery ? Icons.manage_search_rounded : Icons.search_rounded,
        title: hasQuery ? 'No results found' : 'Start with a keyword',
        message: hasQuery
            ? 'Try a broader phrase, brand name, creator skill, campaign category, or post topic.'
            : 'Posts are the default result set, and each filter switches to that indexed collection.',
      );
    }

    return Column(
      children: _result.results
          .map(
            (result) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _SearchResultCard(
                colors: colors,
                result: result,
                onTap: () => _openResult(result),
              ),
            ),
          )
          .toList(growable: false),
    );
  }

  void _openResult(GlobalSearchResult result) {
    switch (result.type) {
      case GlobalSearchType.posts:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            settings: RouteSettings(name: '/discover/${result.id}'),
            builder: (_) => DiscoverScreen(
              singlePostId: result.id,
              singlePostContextLabel:
                  'Search result for "${_queryController.text.trim()}"',
            ),
          ),
        );
      case GlobalSearchType.creators:
      case GlobalSearchType.brands:
        final username = result.username ?? result.authorUsername;
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            settings: RouteSettings(
              name: username == null
                  ? '/profile/${result.id}'
                  : '/profile/$username',
            ),
            builder: (_) => ProfileScreen(
              profileId: result.id,
              username: username,
              profileType: result.type == GlobalSearchType.brands
                  ? 'BRAND'
                  : 'CREATOR',
            ),
          ),
        );
      case GlobalSearchType.campaigns:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            settings: RouteSettings(name: '/campaigns/${result.id}'),
            builder: (_) => _CampaignDetailsSearchRoute(campaignId: result.id),
          ),
        );
    }
  }
}

class _SearchChrome extends StatelessWidget {
  const _SearchChrome({
    required this.colors,
    required this.controller,
    required this.focusNode,
    required this.onBack,
    required this.onSubmitted,
  });

  final DiscoverColors colors;
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onBack;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.chrome,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 7, 12, 8),
        child: Row(
          children: [
            IconButton(
              onPressed: onBack,
              tooltip: 'Back',
              icon: Icon(Icons.arrow_back_rounded, color: colors.textPrimary),
            ),
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onSubmitted: onSubmitted,
                style: AppTextStyles.bodyLarge.copyWith(
                  color: colors.textPrimary,
                  letterSpacing: 0,
                ),
                decoration: InputDecoration(
                  hintText: 'Search',
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: colors.textMuted,
                  ),
                  suffixIcon: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller,
                    builder: (context, value, _) {
                      if (value.text.isEmpty) return const SizedBox.shrink();
                      return IconButton(
                        onPressed: controller.clear,
                        tooltip: 'Clear search',
                        icon: Icon(
                          Icons.close_rounded,
                          color: colors.textMuted,
                        ),
                      );
                    },
                  ),
                  filled: true,
                  fillColor: colors.searchFill,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(color: colors.accent),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchResultCard extends StatelessWidget {
  const _SearchResultCard({
    required this.colors,
    required this.result,
    required this.onTap,
  });

  final DiscoverColors colors;
  final GlobalSearchResult result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final meta = _metaFor(result);
    final snippet = _stripHtml(result.snippet);

    return Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: result.id.isEmpty ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DiscoverAvatar(
                name: result.displayName,
                imageUrl: result.avatarUrl,
                size: 48,
                colors: colors,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            result.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.titleMedium.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _TypePill(colors: colors, type: result.type),
                      ],
                    ),
                    if (meta.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        meta,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: colors.textMuted,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                    if (snippet != null && snippet.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        snippet,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: colors.textSecondary,
                          height: 1.45,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  const _TypePill({required this.colors, required this.type});

  final DiscoverColors colors;
  final GlobalSearchType type;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colors.searchFill,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.border),
      ),
      child: Text(
        type.apiValue,
        style: AppTextStyles.labelSmall.copyWith(
          color: colors.textSecondary,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

class _SearchStateCard extends StatelessWidget {
  const _SearchStateCard({
    required this.colors,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final DiscoverColors colors;
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 34),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: colors.textMuted, size: 42),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.titleMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: colors.textMuted,
              height: 1.45,
              letterSpacing: 0,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

class _SearchSkeleton extends StatelessWidget {
  const _SearchSkeleton({required this.colors});

  final DiscoverColors colors;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        5,
        (index) => Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.searchFill,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SkeletonLine(colors: colors, widthFactor: 0.45),
                    const SizedBox(height: 10),
                    _SkeletonLine(colors: colors, widthFactor: 0.72),
                    const SizedBox(height: 8),
                    _SkeletonLine(colors: colors, widthFactor: 0.9),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SkeletonLine extends StatelessWidget {
  const _SkeletonLine({required this.colors, required this.widthFactor});

  final DiscoverColors colors;
  final double widthFactor;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      alignment: Alignment.centerLeft,
      child: Container(
        height: 12,
        decoration: BoxDecoration(
          color: colors.searchFill,
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }
}

class _PaginationBar extends StatelessWidget {
  const _PaginationBar({
    required this.colors,
    required this.page,
    required this.totalPages,
    required this.onPrevious,
    required this.onNext,
  });

  final DiscoverColors colors;
  final int page;
  final int totalPages;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          OutlinedButton(onPressed: onPrevious, child: const Text('Previous')),
          Expanded(
            child: Text(
              'Page $page of $totalPages',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: colors.textMuted,
                letterSpacing: 0,
              ),
            ),
          ),
          OutlinedButton(onPressed: onNext, child: const Text('Next')),
        ],
      ),
    );
  }
}

class _CampaignDetailsSearchRoute extends StatefulWidget {
  const _CampaignDetailsSearchRoute({required this.campaignId});

  final String campaignId;

  @override
  State<_CampaignDetailsSearchRoute> createState() =>
      _CampaignDetailsSearchRouteState();
}

class _CampaignDetailsSearchRouteState
    extends State<_CampaignDetailsSearchRoute> {
  late final CampaignApiService _repository;

  @override
  void initState() {
    super.initState();
    _repository = CampaignApiService();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CampaignDetailsScreen(
      campaignId: widget.campaignId,
      repository: _repository,
    );
  }
}

IconData _iconFor(GlobalSearchType type) {
  switch (type) {
    case GlobalSearchType.posts:
      return Icons.chat_bubble_outline_rounded;
    case GlobalSearchType.creators:
      return Icons.group_outlined;
    case GlobalSearchType.campaigns:
      return Icons.business_center_outlined;
    case GlobalSearchType.brands:
      return Icons.storefront_outlined;
  }
}

String _metaFor(GlobalSearchResult result) {
  final entity = result.entity;

  switch (result.type) {
    case GlobalSearchType.posts:
      final author = _record(entity['author']);
      final authorName =
          [
            _string(author?['firstName']),
            _string(author?['lastName']),
          ].whereType<String>().join(' ').trim().ifEmpty(null) ??
          _string(author?['brandName']) ??
          _string(author?['username']) ??
          'Tierloom member';
      return [
        authorName,
        _dateLabel(entity['publishedAt']),
        '${_formatCount(_int(entity['likeCount']))} likes',
      ].whereType<String>().join(' - ');
    case GlobalSearchType.creators:
      final location = [
        _string(entity['city']),
        _string(entity['country']),
      ].whereType<String>().join(', ').trim();
      return [
        _string(entity['headline']) ??
            _string(entity['tagline']) ??
            'Creator profile',
        location.ifEmpty(null),
        '${_formatCount(_int(entity['totalFollowers']))} followers',
      ].whereType<String>().join(' - ');
    case GlobalSearchType.campaigns:
      final brand = _record(entity['brand']);
      final status = _string(entity['status'])?.replaceAll('_', ' ');
      final deadline = _dateLabel(entity['applicationDeadline']);
      return [
        _string(brand?['companyName']) ?? 'Brand campaign',
        status,
        if (deadline != null) 'Deadline $deadline',
      ].whereType<String>().join(' - ');
    case GlobalSearchType.brands:
      return [
        _string(entity['tagline']) ?? 'Brand profile',
        _string(entity['country']),
        '${_formatCount(_int(entity['totalCampaigns']))} campaigns',
      ].whereType<String>().join(' - ');
  }
}

String? _stripHtml(String? value) {
  if (value == null || value.trim().isEmpty) return null;
  return value
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

String _formatCount(int value) {
  if (value >= 10000) return '${(value / 1000).toStringAsFixed(0)}k';
  if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}k';
  return '$value';
}

String? _dateLabel(Object? value) {
  final raw = _string(value);
  if (raw == null) return null;
  final date = DateTime.tryParse(raw);
  if (date == null) return null;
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
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}

Map<String, Object?>? _record(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) {
    return value.map((key, value) => MapEntry(key.toString(), value));
  }
  return null;
}

String? _string(Object? value) {
  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  return null;
}

int _int(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

extension on String {
  String? ifEmpty(String? fallback) => isEmpty ? fallback : this;
}
