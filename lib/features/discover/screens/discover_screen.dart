import 'package:flutter/material.dart';

import '../data/discover_api_service.dart';
import '../data/discover_models.dart';
import '../utils/discover_colors.dart';
import '../utils/discover_helpers.dart';
import '../widgets/discover_empty_state.dart';
import '../widgets/discover_error_state.dart';
import '../widgets/discover_feed_footer.dart';
import '../widgets/discover_header.dart';
import '../widgets/discover_post_card.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key, DiscoverFeedRepository? feedRepository})
      : _feedRepository = feedRepository;

  final DiscoverFeedRepository? _feedRepository;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  static const _pageSize = 10;

  late final DiscoverFeedRepository _feedRepository;
  late final bool _ownsRepository;
  final _scrollController = ScrollController();

  List<DiscoverPost> _posts = const [];
  String? _nextCursor;
  bool _hasMore = true;
  bool _isInitialLoading = true;
  bool _isLoadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _feedRepository = widget._feedRepository ?? DiscoverApiService();
    _ownsRepository = widget._feedRepository == null;
    _scrollController.addListener(_maybeLoadMore);
    _loadFirstPage();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_maybeLoadMore);
    _scrollController.dispose();
    if (_ownsRepository) _feedRepository.close();
    super.dispose();
  }

  Future<void> _loadFirstPage() async {
    setState(() {
      _isInitialLoading = true;
      _error = null;
    });

    try {
      final page = await _feedRepository.fetchFeed(limit: _pageSize);
      if (!mounted) return;
      setState(() {
        _posts = page.posts;
        _nextCursor = page.nextCursor;
        _hasMore = page.hasMore;
      });
      _queueLoadMoreIfNeeded();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = discoverErrorMessage(error));
    } finally {
      if (mounted) setState(() => _isInitialLoading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_isInitialLoading ||
        _isLoadingMore ||
        !_hasMore ||
        _nextCursor == null) {
      return;
    }

    setState(() {
      _isLoadingMore = true;
      _error = null;
    });

    try {
      final page = await _feedRepository.fetchFeed(
        cursor: _nextCursor,
        limit: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        final seenIds = _posts.map((post) => post.id).toSet();
        _posts = [
          ..._posts,
          ...page.posts.where((post) => !seenIds.contains(post.id)),
        ];
        _nextCursor = page.nextCursor;
        _hasMore = page.hasMore;
      });
      _queueLoadMoreIfNeeded();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = discoverErrorMessage(error));
    } finally {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  void _maybeLoadMore() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.extentAfter < 700) {
      _loadMore();
    }
  }

  void _queueLoadMoreIfNeeded() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _maybeLoadMore();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = DiscoverColors.of(context);

    return Material(
      color: colors.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DiscoverHeader(colors: colors),
            Expanded(child: _buildFeed(colors)),
          ],
        ),
      ),
    );
  }

  Widget _buildFeed(DiscoverColors colors) {
    if (_isInitialLoading) {
      return Center(
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: colors.accent,
        ),
      );
    }

    if (_posts.isEmpty && _error != null) {
      return DiscoverErrorState(
        colors: colors,
        message: _error!,
        onRetry: _loadFirstPage,
      );
    }

    if (_posts.isEmpty) {
      return RefreshIndicator(
        color: colors.accent,
        onRefresh: _loadFirstPage,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.62,
              child: DiscoverEmptyState(colors: colors),
            ),
          ],
        ),
      );
    }

    final footerCount =
        ((_hasMore && _nextCursor != null) || _isLoadingMore || _error != null)
            ? 1
            : 0;

    return RefreshIndicator(
      color: colors.accent,
      onRefresh: _loadFirstPage,
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: _posts.length + footerCount,
        separatorBuilder: (_, _) =>
            Divider(height: 1, thickness: 1, color: colors.border),
        itemBuilder: (context, index) {
          if (index < _posts.length) {
            return DiscoverPostCard(
              key: ValueKey(_posts[index].id),
              post: _posts[index],
            );
          }

          return DiscoverFeedFooter(
            colors: colors,
            error: _error,
            isLoading: _isLoadingMore,
            onRetry: _loadMore,
          );
        },
      ),
    );
  }
}
