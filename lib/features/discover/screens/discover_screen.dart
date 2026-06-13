import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../../../core/platform/native_share_service.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../auth/data/auth_session_store.dart';
import '../../profile/profile_screen.dart';
import '../../search/screens/search_screen.dart';
import '../data/discover_api_service.dart';
import '../data/discover_models.dart';
import '../utils/discover_colors.dart';
import '../utils/discover_helpers.dart';
import '../utils/discover_share_links.dart';
import '../widgets/discover_empty_state.dart';
import '../widgets/discover_error_state.dart';
import '../widgets/discover_feed_footer.dart';
import '../widgets/discover_header.dart';
import '../widgets/discover_comments_sheet.dart';
import '../widgets/discover_post_card.dart';
import '../widgets/discover_post_composer_sheet.dart';

class DiscoverActionController {
  Future<void> Function()? _openPostComposer;

  Future<void> openPostComposer() async {
    await _openPostComposer?.call();
  }

  void dispose() {
    _detach();
  }

  void _attach(Future<void> Function() openPostComposer) {
    _openPostComposer = openPostComposer;
  }

  void _detach() {
    _openPostComposer = null;
  }
}

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({
    super.key,
    DiscoverFeedRepository? feedRepository,
    String? singlePostId,
    String? singlePostContextLabel,
    ValueChanged<bool>? onChromeVisibilityChanged,
    DiscoverActionController? actionController,
    VoidCallback? onOpenInbox,
    VoidCallback? onCreate,
  }) : _feedRepository = feedRepository,
       _singlePostId = singlePostId,
       _singlePostContextLabel = singlePostContextLabel,
       _onChromeVisibilityChanged = onChromeVisibilityChanged,
       _actionController = actionController,
       _onOpenInbox = onOpenInbox,
       _onCreate = onCreate;

  final DiscoverFeedRepository? _feedRepository;
  final String? _singlePostId;
  final String? _singlePostContextLabel;
  final ValueChanged<bool>? _onChromeVisibilityChanged;
  final DiscoverActionController? _actionController;
  final VoidCallback? _onOpenInbox;
  final VoidCallback? _onCreate;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  static const _pageSize = 10;
  static const _chromeToggleDistance = 18.0;

  late final DiscoverFeedRepository _feedRepository;
  late final bool _ownsRepository;
  final _shareService = const NativeShareService();
  final _scrollController = ScrollController();

  List<DiscoverPost> _posts = const [];
  String? _nextCursor;
  bool _hasMore = true;
  bool _isInitialLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  final Map<String, bool> _followOverrides = {};
  final Set<String> _pendingFollowKeys = {};
  final Map<String, bool> _likeOverrides = {};
  final Map<String, int> _likeCountOverrides = {};
  final Set<String> _pendingLikePostIds = {};
  final Map<String, bool> _repostOverrides = {};
  final Map<String, int> _repostCountOverrides = {};
  final Set<String> _pendingRepostTargetIds = {};
  final Map<String, int> _commentCountOverrides = {};
  final Set<String> _pendingDeletePostIds = {};
  bool _isChromeVisible = true;
  double _lastScrollOffset = 0;
  double _scrollIntentDistance = 0;
  ScrollDirection _lastScrollDirection = ScrollDirection.idle;

  bool get _isSearchResultPost =>
      widget._singlePostId != null &&
      widget._singlePostContextLabel?.trim().isNotEmpty == true;

  @override
  void initState() {
    super.initState();
    _feedRepository = widget._feedRepository ?? DiscoverApiService();
    _ownsRepository = widget._feedRepository == null;
    _scrollController.addListener(_handleFeedScroll);
    widget._actionController?._attach(_openPostComposer);
    _loadFirstPage();
  }

  @override
  void didUpdateWidget(covariant DiscoverScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget._actionController != widget._actionController) {
      oldWidget._actionController?._detach();
      widget._actionController?._attach(_openPostComposer);
    }
    if (oldWidget._singlePostId != widget._singlePostId) {
      _posts = const [];
      _nextCursor = null;
      _hasMore = true;
      _error = null;
      _setChromeVisible(true);
      _loadFirstPage();
    }
  }

  @override
  void dispose() {
    widget._actionController?._detach();
    _scrollController.removeListener(_handleFeedScroll);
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
      final singlePostId = widget._singlePostId;
      final page = singlePostId == null
          ? await _feedRepository.fetchFeed(limit: _pageSize)
          : DiscoverFeedPage(
              posts: [await _feedRepository.fetchPost(singlePostId)],
              nextCursor: null,
              hasMore: false,
            );
      if (!mounted) return;
      setState(() {
        _posts = singlePostId == null
            ? _communityPosts(page.posts)
            : page.posts;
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

  bool _resolveFollowing(DiscoverPost post) {
    final key = _actorFollowKey(post);
    return key == null
        ? post.viewerFollowing
        : (_followOverrides[key] ?? post.viewerFollowing);
  }

  bool _isFollowPending(DiscoverPost post) {
    final key = _actorFollowKey(post);
    return key != null && _pendingFollowKeys.contains(key);
  }

  bool _canFollow(DiscoverPost post) {
    final actorId = post.actorId;
    if (actorId == null || actorId.isEmpty) return false;

    final user = authSessionStore.user;
    if (user == null) return false;
    if (actorId == user.id) return false;

    return _normalizeHandle(post.actorHandle) !=
        _normalizeHandle(user.username);
  }

  Future<void> _toggleFollow(DiscoverPost post) async {
    final key = _actorFollowKey(post);
    final actorId = post.actorId;
    if (key == null ||
        actorId == null ||
        !_canFollow(post) ||
        _pendingFollowKeys.contains(key)) {
      return;
    }

    final previous = _resolveFollowing(post);
    final next = !previous;

    setState(() {
      _followOverrides[key] = next;
      _pendingFollowKeys.add(key);
    });
    if (next) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Following now')));
    }

    try {
      final result = next
          ? await _feedRepository.followUser(actorId)
          : await _feedRepository.unfollowUser(actorId);
      if (!mounted) return;
      setState(() => _followOverrides[key] = result.isFollowing);
    } catch (_) {
      if (!mounted) return;
      setState(() => _followOverrides[key] = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Follow failed. Please try again later.')),
      );
    } finally {
      if (mounted) {
        setState(() => _pendingFollowKeys.remove(key));
      }
    }
  }

  String? _actorFollowKey(DiscoverPost post) {
    final actorId = post.actorId?.trim();
    if (actorId != null && actorId.isNotEmpty) return actorId;
    final handle = _normalizeHandle(post.actorHandle);
    return handle.isEmpty ? null : handle;
  }

  String _normalizeHandle(String value) =>
      value.trim().replaceFirst(RegExp(r'^@'), '').toLowerCase();

  bool _resolveLiked(DiscoverPost post) =>
      _likeOverrides[post.id] ?? post.viewerLiked;

  int _resolveLikeCount(DiscoverPost post) =>
      _likeCountOverrides[post.id] ?? post.engagement.likes;

  bool _isLikePending(DiscoverPost post) =>
      _pendingLikePostIds.contains(post.id);

  Future<void> _togglePostLike(DiscoverPost post) async {
    if (_pendingLikePostIds.contains(post.id)) return;

    final previousLiked = _resolveLiked(post);
    final previousCount = _resolveLikeCount(post);
    final nextLiked = !previousLiked;
    final rawNextCount = previousCount + (nextLiked ? 1 : -1);
    final nextCount = rawNextCount < 0 ? 0 : rawNextCount;

    setState(() {
      _likeOverrides[post.id] = nextLiked;
      _likeCountOverrides[post.id] = nextCount;
      _pendingLikePostIds.add(post.id);
    });

    try {
      final result = await _feedRepository.togglePostLike(post.id);
      if (!mounted) return;
      setState(() {
        _likeOverrides[post.id] = result.active;
        _likeCountOverrides[post.id] = result.count;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _likeOverrides[post.id] = previousLiked;
        _likeCountOverrides[post.id] = previousCount;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Like failed. Please try again later.')),
      );
    } finally {
      if (mounted) {
        setState(() => _pendingLikePostIds.remove(post.id));
      }
    }
  }

  bool _resolveReposted(DiscoverPost post) {
    final targetId = post.repostTargetId;
    return _repostOverrides[targetId] ?? post.viewerReposted;
  }

  int _resolveRepostCount(DiscoverPost post) {
    final targetId = post.repostTargetId;
    return _repostCountOverrides[targetId] ?? post.engagement.reposts;
  }

  bool _isRepostPending(DiscoverPost post) =>
      _pendingRepostTargetIds.contains(post.repostTargetId);

  bool _canRepost(DiscoverPost post) {
    final user = authSessionStore.user;
    if (user == null) return false;
    if (_isCurrentUserRepost(post)) return false;
    return !_resolveReposted(post);
  }

  Future<void> _repostPost(DiscoverPost post) async {
    final targetId = post.repostTargetId;
    if (_pendingRepostTargetIds.contains(targetId) ||
        _resolveReposted(post) ||
        _isCurrentUserRepost(post)) {
      return;
    }

    final previousReposted = _resolveReposted(post);
    final previousCount = _resolveRepostCount(post);

    setState(() {
      _repostOverrides[targetId] = true;
      _repostCountOverrides[targetId] = previousCount + 1;
      _pendingRepostTargetIds.add(targetId);
    });

    try {
      await _feedRepository.repostPost(targetId);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _repostOverrides[targetId] = previousReposted;
        _repostCountOverrides[targetId] = previousCount;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Repost failed. Please try again later.')),
      );
    } finally {
      if (mounted) {
        setState(() => _pendingRepostTargetIds.remove(targetId));
      }
    }
  }

  bool _isCurrentUserActor(DiscoverPost post) {
    final user = authSessionStore.user;
    if (user == null) return false;
    if (post.actorId == user.id) return true;
    return _normalizeHandle(post.actorHandle) ==
        _normalizeHandle(user.username);
  }

  bool _isCurrentUserRepost(DiscoverPost post) =>
      post.originalPostId != null && _isCurrentUserActor(post);

  Future<void> _sharePost(DiscoverPost post) async {
    final shareUri = buildDiscoverPostShareUri(
      postId: post.repostTargetId,
      referrer: authSessionStore.user,
    );
    final shareText = 'Check out this post on Tierloom: $shareUri';

    try {
      await _shareService.shareText(text: shareText, subject: post.title);
      try {
        await _feedRepository.sharePost(post.repostTargetId);
      } catch (_) {
        // Sharing still succeeded locally; recording is best-effort.
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Share failed. Please try again later.')),
      );
    }
  }

  bool _canManagePost(DiscoverPost post) => _isCurrentUserActor(post);

  bool _isDeletingPost(DiscoverPost post) =>
      _pendingDeletePostIds.contains(post.id);

  Future<void> _deletePost(DiscoverPost post) async {
    if (!_canManagePost(post) || _pendingDeletePostIds.contains(post.id)) {
      return;
    }

    final previousPosts = _posts;

    setState(() {
      _pendingDeletePostIds.add(post.id);
      _posts = _posts.where((item) => item.id != post.id).toList();
    });

    try {
      await _feedRepository.deletePost(post.id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Post deleted.')));
    } catch (_) {
      if (!mounted) return;
      setState(() => _posts = previousPosts);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Delete failed. Please try again later.')),
      );
    } finally {
      if (mounted) {
        setState(() => _pendingDeletePostIds.remove(post.id));
      }
    }
  }

  Future<void> _confirmDeletePost(DiscoverPost post) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete post?'),
        content: const Text(
          'This will remove your Discover post from the feed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE11D48),
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _deletePost(post);
    }
  }

  void _openPostOptions(DiscoverPost post) {
    final colors = DiscoverColors.of(context);

    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        child: Container(
          margin: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: Icon(Icons.send_outlined, color: colors.textSecondary),
                title: const Text('Share post'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _sharePost(post);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xFFE11D48),
                ),
                title: const Text('Delete post'),
                textColor: const Color(0xFFE11D48),
                enabled: !_isDeletingPost(post),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _confirmDeletePost(post);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  int _resolveCommentCount(DiscoverPost post) =>
      _commentCountOverrides[post.id] ?? post.engagement.comments;

  void _adjustCommentCount(DiscoverPost post, int delta) {
    final targetId = post.id;
    final next = (_resolveCommentCount(post) + delta).clamp(0, 1 << 31);
    setState(() => _commentCountOverrides[targetId] = next);
  }

  void _openComments(DiscoverPost post) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DiscoverCommentsSheet(
        post: post,
        repository: _feedRepository,
        onCommentCountChanged: (delta) => _adjustCommentCount(post, delta),
      ),
    );
  }

  Future<void> _openPostComposer() async {
    final post = await DiscoverPostComposerSheet.show(
      context,
      repository: _feedRepository,
    );
    if (!mounted || post == null) return;
    setState(() => _posts = [post, ..._posts]);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Post published.')));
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
          ..._communityPosts(
            page.posts,
          ).where((post) => !seenIds.contains(post.id)),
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

  void _handleFeedScroll() {
    if (!_scrollController.hasClients) return;
    _maybeLoadMore();
    _updateChromeVisibilityForScroll();
  }

  void _updateChromeVisibilityForScroll() {
    final position = _scrollController.position;
    final offset = position.pixels;
    final direction = position.userScrollDirection;

    if (offset <= 0) {
      _lastScrollOffset = 0;
      _scrollIntentDistance = 0;
      _lastScrollDirection = ScrollDirection.idle;
      _setChromeVisible(true);
      return;
    }

    if (direction == ScrollDirection.idle) {
      _lastScrollOffset = offset;
      return;
    }

    final delta = (offset - _lastScrollOffset).abs();
    if (direction != _lastScrollDirection) {
      _scrollIntentDistance = 0;
      _lastScrollDirection = direction;
    }
    _scrollIntentDistance += delta;
    _lastScrollOffset = offset;

    if (_scrollIntentDistance < _chromeToggleDistance) return;

    if (direction == ScrollDirection.reverse) {
      _setChromeVisible(false);
    } else if (direction == ScrollDirection.forward) {
      _setChromeVisible(true);
    }
  }

  void _setChromeVisible(bool visible) {
    if (_isChromeVisible == visible) return;
    setState(() => _isChromeVisible = visible);
    widget._onChromeVisibilityChanged?.call(visible);
  }

  void _queueLoadMoreIfNeeded() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _maybeLoadMore();
    });
  }

  List<DiscoverPost> _communityPosts(List<DiscoverPost> posts) {
    return posts
        .where((post) => post.mediaKind != DiscoverMediaKind.video)
        .toList(growable: false);
  }

  void _openSearch() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/search'),
        builder: (_) => const SearchScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = DiscoverColors.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: colors.systemOverlayStyle(context),
      child: Material(
        color: colors.chrome,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              ClipRect(
                child: AnimatedAlign(
                  alignment: Alignment.bottomCenter,
                  heightFactor: _isSearchResultPost || _isChromeVisible ? 1 : 0,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: _isSearchResultPost
                      ? _DiscoverResultHeader(
                          colors: colors,
                          title: widget._singlePostContextLabel!.trim(),
                          onBack: () => Navigator.of(context).maybePop(),
                        )
                      : DiscoverHeader(
                          colors: colors,
                          onSearchTap: _openSearch,
                          onOpenInbox: widget._onOpenInbox,
                          onCreate: widget._onCreate,
                        ),
                ),
              ),
              Expanded(
                child: ColoredBox(
                  color: colors.background,
                  child: _buildFeed(colors),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeed(DiscoverColors colors) {
    if (_isInitialLoading) {
      return Center(
        child: CircularProgressIndicator(strokeWidth: 2, color: colors.accent),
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
              isFollowing: _resolveFollowing(_posts[index]),
              isFollowPending: _isFollowPending(_posts[index]),
              canFollow: _canFollow(_posts[index]),
              onToggleFollow: () => _toggleFollow(_posts[index]),
              isLiked: _resolveLiked(_posts[index]),
              likeCount: _resolveLikeCount(_posts[index]),
              isLikePending: _isLikePending(_posts[index]),
              onToggleLike: () => _togglePostLike(_posts[index]),
              onOpenProfile: () => _openActorProfile(_posts[index]),
              isReposted: _resolveReposted(_posts[index]),
              repostCount: _resolveRepostCount(_posts[index]),
              commentCount: _resolveCommentCount(_posts[index]),
              isRepostPending: _isRepostPending(_posts[index]),
              canRepost: _canRepost(_posts[index]),
              canManage: _canManagePost(_posts[index]),
              isDeleting: _isDeletingPost(_posts[index]),
              onRepost: () => _repostPost(_posts[index]),
              onOpenComments: () => _openComments(_posts[index]),
              onOpenPostOptions: () => _openPostOptions(_posts[index]),
              onShare: () => _sharePost(_posts[index]),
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

  void _openActorProfile(DiscoverPost post) {
    final username = _normalizeHandle(post.actorHandle);
    final profileId = post.actorId?.trim();
    if (username.isEmpty && (profileId == null || profileId.isEmpty)) return;

    final lookup = username.isNotEmpty ? username : profileId!;
    final isBrand = post.role.trim().toUpperCase() == 'BRAND';
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: RouteSettings(
          name: isBrand ? '/brand/$lookup' : '/profile/$lookup',
        ),
        builder: (_) => ProfileScreen(
          profileId: profileId,
          username: username.isEmpty ? null : username,
          profileType: post.role,
        ),
      ),
    );
  }
}

class _DiscoverResultHeader extends StatelessWidget {
  const _DiscoverResultHeader({
    required this.colors,
    required this.title,
    required this.onBack,
  });

  final DiscoverColors colors;
  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.chrome,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 12, 7),
        child: SizedBox(
          height: 44,
          child: Row(
            children: [
              IconButton(
                onPressed: onBack,
                tooltip: 'Back to search results',
                icon: Icon(Icons.arrow_back_rounded, color: colors.textPrimary),
              ),
              const SizedBox(width: 2),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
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
