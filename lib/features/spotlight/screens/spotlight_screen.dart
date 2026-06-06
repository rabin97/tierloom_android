import 'package:flutter/material.dart';

import '../../../core/platform/native_share_service.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import '../../discover/data/discover_api_service.dart';
import '../../discover/data/discover_models.dart';
import '../../discover/utils/discover_colors.dart';
import '../../discover/utils/discover_helpers.dart';
import '../../discover/utils/discover_share_links.dart';
import '../../discover/widgets/discover_avatar.dart';
import '../../discover/widgets/discover_comments_sheet.dart';
import '../../profile/profile_screen.dart';

class SpotlightScreen extends StatefulWidget {
  const SpotlightScreen({super.key, DiscoverFeedRepository? feedRepository})
    : _feedRepository = feedRepository;

  final DiscoverFeedRepository? _feedRepository;

  @override
  State<SpotlightScreen> createState() => _SpotlightScreenState();
}

class _SpotlightScreenState extends State<SpotlightScreen> {
  static const _pageSize = 12;
  static const _categories = [
    'All',
    'Fashion',
    'Beauty',
    'Lifestyle',
    'Travel',
    'Food',
    'Fitness',
    'Tech',
    'Gaming',
    'Education',
    'UGC',
    'Photography',
  ];

  late final DiscoverFeedRepository _repository;
  late final bool _ownsRepository;
  final _pageController = PageController();
  final _shareService = const NativeShareService();

  List<DiscoverPost> _videos = const [];
  String? _nextCursor;
  String _category = 'All';
  bool _hasMore = true;
  bool _isInitialLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  final Map<String, bool> _likeOverrides = {};
  final Map<String, int> _likeCountOverrides = {};
  final Set<String> _pendingLikeIds = {};
  final Map<String, bool> _followOverrides = {};
  final Set<String> _pendingFollowKeys = {};
  final Map<String, int> _commentCountOverrides = {};

  @override
  void initState() {
    super.initState();
    _repository = widget._feedRepository ?? DiscoverApiService();
    _ownsRepository = widget._feedRepository == null;
    _loadFirstPage();
  }

  @override
  void dispose() {
    _pageController.dispose();
    if (_ownsRepository) _repository.close();
    super.dispose();
  }

  Future<void> _loadFirstPage() async {
    setState(() {
      _isInitialLoading = true;
      _error = null;
      _nextCursor = null;
      _hasMore = true;
    });

    try {
      final page = await _repository.fetchFeed(limit: _pageSize);
      if (!mounted) return;
      setState(() {
        _videos = _videoPosts(page.posts);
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
    if (_isLoadingMore || !_hasMore || _nextCursor == null) return;
    setState(() => _isLoadingMore = true);

    try {
      final page = await _repository.fetchFeed(
        cursor: _nextCursor,
        limit: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        final seen = _videos.map((post) => post.id).toSet();
        _videos = [
          ..._videos,
          ..._videoPosts(page.posts).where((post) => !seen.contains(post.id)),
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

  void _queueLoadMoreIfNeeded() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _videos.length >= 4 || !_hasMore) return;
      _loadMore();
    });
  }

  List<DiscoverPost> _videoPosts(List<DiscoverPost> posts) {
    return posts
        .where((post) => post.mediaKind == DiscoverMediaKind.video)
        .where(_matchesCategory)
        .toList(growable: false);
  }

  bool _matchesCategory(DiscoverPost post) {
    if (_category == 'All') return true;
    final needle = _category.toLowerCase();
    final haystack =
        '${post.formatLabel} ${post.mediaTitle} ${post.mediaMeta} ${post.title} ${post.body}'
            .toLowerCase();
    return haystack.contains(needle);
  }

  List<DiscoverPost> get _visibleVideos => _videos;

  bool _resolveLiked(DiscoverPost post) =>
      _likeOverrides[post.id] ?? post.viewerLiked;

  int _resolveLikeCount(DiscoverPost post) =>
      _likeCountOverrides[post.id] ?? post.engagement.likes;

  int _resolveCommentCount(DiscoverPost post) =>
      _commentCountOverrides[post.id] ?? post.engagement.comments;

  bool _resolveFollowing(DiscoverPost post) {
    final key = _actorFollowKey(post);
    if (key == null) return post.viewerFollowing;
    return _followOverrides[key] ?? post.viewerFollowing;
  }

  bool _canFollow(DiscoverPost post) {
    final actorId = post.actorId;
    final user = authSessionStore.user;
    if (actorId == null || actorId.isEmpty || user == null) return false;
    if (actorId == user.id) return false;
    return _normalizeHandle(post.actorHandle) !=
        _normalizeHandle(user.username);
  }

  bool _isFollowPending(DiscoverPost post) {
    final key = _actorFollowKey(post);
    return key != null && _pendingFollowKeys.contains(key);
  }

  String? _actorFollowKey(DiscoverPost post) {
    final actorId = post.actorId?.trim();
    if (actorId != null && actorId.isNotEmpty) return actorId;
    final handle = _normalizeHandle(post.actorHandle);
    return handle.isEmpty ? null : handle;
  }

  String _normalizeHandle(String value) =>
      value.trim().replaceFirst(RegExp(r'^@'), '').toLowerCase();

  Future<void> _toggleLike(DiscoverPost post) async {
    if (_pendingLikeIds.contains(post.id)) return;

    final previousLiked = _resolveLiked(post);
    final previousCount = _resolveLikeCount(post);
    final nextLiked = !previousLiked;
    final nextCount = (previousCount + (nextLiked ? 1 : -1)).clamp(0, 1 << 31);

    setState(() {
      _likeOverrides[post.id] = nextLiked;
      _likeCountOverrides[post.id] = nextCount;
      _pendingLikeIds.add(post.id);
    });

    try {
      final result = await _repository.togglePostLike(post.id);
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
      _showMessage('Like failed. Please try again later.');
    } finally {
      if (mounted) setState(() => _pendingLikeIds.remove(post.id));
    }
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

    try {
      final result = next
          ? await _repository.followUser(actorId)
          : await _repository.unfollowUser(actorId);
      if (!mounted) return;
      setState(() => _followOverrides[key] = result.isFollowing);
    } catch (_) {
      if (!mounted) return;
      setState(() => _followOverrides[key] = previous);
      _showMessage('Follow failed. Please try again later.');
    } finally {
      if (mounted) setState(() => _pendingFollowKeys.remove(key));
    }
  }

  Future<void> _sharePost(DiscoverPost post) async {
    final shareUri = buildDiscoverPostShareUri(
      postId: post.repostTargetId,
      referrer: authSessionStore.user,
    );
    try {
      await _shareService.shareText(
        text: 'Watch this creator spotlight on Tierloom: $shareUri',
        subject: post.title,
      );
      try {
        await _repository.sharePost(post.repostTargetId);
      } catch (_) {}
    } catch (_) {
      if (!mounted) return;
      _showMessage('Share failed. Please try again later.');
    }
  }

  void _openComments(DiscoverPost post) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DiscoverCommentsSheet(
        post: post,
        repository: _repository,
        onCommentCountChanged: (delta) {
          final next = (_resolveCommentCount(post) + delta).clamp(0, 1 << 31);
          setState(() => _commentCountOverrides[post.id] = next);
        },
      ),
    );
  }

  void _openProfile(DiscoverPost post) {
    final username = _normalizeHandle(post.actorHandle);
    final profileId = post.actorId?.trim();
    if (username.isEmpty && (profileId == null || profileId.isEmpty)) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(
          profileId: profileId,
          username: username.isEmpty ? null : username,
          profileType: post.role,
        ),
      ),
    );
  }

  void _showProfilePreview(DiscoverPost post) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SpotlightProfilePreview(
        post: post,
        isFollowing: _resolveFollowing(post),
        canFollow: _canFollow(post),
        onFollow: () {
          Navigator.of(context).pop();
          _toggleFollow(post);
        },
        onOpenProfile: () {
          Navigator.of(context).pop();
          _openProfile(post);
        },
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  bool get _isBrandUser {
    final role = authSessionStore.user?.systemRole;
    return role == SystemRole.brand || role == SystemRole.agency;
  }

  @override
  Widget build(BuildContext context) {
    final videos = _visibleVideos;

    return Material(
      color: Colors.black,
      child: Stack(
        children: [
          if (_isInitialLoading)
            const Center(child: CircularProgressIndicator(strokeWidth: 2))
          else if (videos.isEmpty)
            _SpotlightEmptyState(
              error: _error,
              onRetry: _loadFirstPage,
              isLoading: _isLoadingMore,
            )
          else
            RefreshIndicator(
              onRefresh: _loadFirstPage,
              child: PageView.builder(
                controller: _pageController,
                scrollDirection: Axis.vertical,
                itemCount: videos.length,
                onPageChanged: (index) {
                  if (index >= videos.length - 3) _loadMore();
                },
                itemBuilder: (context, index) {
                  final post = videos[index];
                  return _SpotlightVideoPage(
                    post: post,
                    likeCount: _resolveLikeCount(post),
                    commentCount: _resolveCommentCount(post),
                    repostCount: post.engagement.reposts,
                    shareCount: post.engagement.shares,
                    saveCount: post.engagement.signals,
                    isLiked: _resolveLiked(post),
                    isFollowing: _resolveFollowing(post),
                    canFollow: _canFollow(post),
                    isFollowPending: _isFollowPending(post),
                    showBrandTools: _isBrandUser,
                    onLike: () => _toggleLike(post),
                    onComments: () => _openComments(post),
                    onShare: () => _sharePost(post),
                    onRepost: () =>
                        _showMessage('Repost workflow coming soon.'),
                    onSave: () =>
                        _showMessage('Saved to your creator shortlist.'),
                    onProfile: () => _openProfile(post),
                    onPreview: () => _showProfilePreview(post),
                    onFollow: () => _toggleFollow(post),
                    onCollab: () => _showMessage(
                      'Collaboration offer workflow coming soon.',
                    ),
                    onShortlist: () => _showMessage('Creator shortlisted.'),
                    onContact: () =>
                        _showMessage('Contact workflow coming soon.'),
                  );
                },
              ),
            ),
          Positioned(
            left: 16,
            right: 16,
            top: MediaQuery.paddingOf(context).top + 10,
            child: _SpotlightTopBar(
              categories: _categories,
              selectedCategory: _category,
              onCategoryChanged: (category) {
                setState(() => _category = category);
                _loadFirstPage();
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SpotlightTopBar extends StatelessWidget {
  const _SpotlightTopBar({
    required this.categories,
    required this.selectedCategory,
    required this.onCategoryChanged,
  });

  final List<String> categories;
  final String selectedCategory;
  final ValueChanged<String> onCategoryChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        PopupMenuButton<String>(
          initialValue: selectedCategory,
          onSelected: onCategoryChanged,
          color: Colors.black.withValues(alpha: 0.88),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
          ),
          itemBuilder: (context) => [
            for (final category in categories)
              PopupMenuItem<String>(
                value: category,
                child: Text(
                  category,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: Colors.white,
                    letterSpacing: 0,
                  ),
                ),
              ),
          ],
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Spotlight',
                style: AppTextStyles.titleLarge.copyWith(
                  color: Colors.white,
                  fontSize: 18,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Colors.white,
                size: 22,
              ),
            ],
          ),
        ),
        if (selectedCategory != 'All') ...[
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
            ),
            child: Text(
              selectedCategory,
              style: AppTextStyles.labelMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
              ),
            ),
          ),
        ],
        const Spacer(),
        IconButton(
          onPressed: () {},
          tooltip: 'Create spotlight',
          icon: const Icon(Icons.photo_camera_outlined, color: Colors.white),
        ),
      ],
    );
  }
}

class _SpotlightVideoPage extends StatelessWidget {
  const _SpotlightVideoPage({
    required this.post,
    required this.likeCount,
    required this.commentCount,
    required this.repostCount,
    required this.shareCount,
    required this.saveCount,
    required this.isLiked,
    required this.isFollowing,
    required this.canFollow,
    required this.isFollowPending,
    required this.showBrandTools,
    required this.onLike,
    required this.onComments,
    required this.onShare,
    required this.onRepost,
    required this.onSave,
    required this.onProfile,
    required this.onPreview,
    required this.onFollow,
    required this.onCollab,
    required this.onShortlist,
    required this.onContact,
  });

  final DiscoverPost post;
  final int likeCount;
  final int commentCount;
  final int repostCount;
  final int shareCount;
  final int saveCount;
  final bool isLiked;
  final bool isFollowing;
  final bool canFollow;
  final bool isFollowPending;
  final bool showBrandTools;
  final VoidCallback onLike;
  final VoidCallback onComments;
  final VoidCallback onShare;
  final VoidCallback onRepost;
  final VoidCallback onSave;
  final VoidCallback onProfile;
  final VoidCallback onPreview;
  final VoidCallback onFollow;
  final VoidCallback onCollab;
  final VoidCallback onShortlist;
  final VoidCallback onContact;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Stack(
      fit: StackFit.expand,
      children: [
        _SpotlightVideoSurface(post: post),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.black54, Colors.transparent, Colors.black87],
              stops: [0, 0.42, 1],
            ),
          ),
        ),
        Positioned(
          right: 12,
          bottom: bottomInset + 104,
          child: _SpotlightActions(
            post: post,
            likeCount: likeCount,
            commentCount: commentCount,
            repostCount: repostCount,
            shareCount: shareCount,
            saveCount: saveCount,
            isLiked: isLiked,
            onLike: onLike,
            onComments: onComments,
            onShare: onShare,
            onRepost: onRepost,
            onSave: onSave,
            onProfile: onProfile,
          ),
        ),
        Positioned(
          left: 16,
          right: 76,
          bottom: bottomInset + 16,
          child: _SpotlightCreatorInfo(
            post: post,
            isFollowing: isFollowing,
            canFollow: canFollow,
            isFollowPending: isFollowPending,
            showBrandTools: showBrandTools,
            onPreview: onPreview,
            onFollow: onFollow,
            onOpenProfile: onProfile,
            onCollab: onCollab,
            onShortlist: onShortlist,
            onContact: onContact,
          ),
        ),
      ],
    );
  }
}

class _SpotlightVideoSurface extends StatelessWidget {
  const _SpotlightVideoSurface({required this.post});

  final DiscoverPost post;

  @override
  Widget build(BuildContext context) {
    final imageUrl = post.previewImageUrl ?? post.mediaUrl;

    return DecoratedBox(
      decoration: const BoxDecoration(color: Colors.black),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (imageUrl != null)
            Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const _SpotlightFallbackArt(),
            )
          else
            const _SpotlightFallbackArt(),
        ],
      ),
    );
  }
}

class _SpotlightFallbackArt extends StatelessWidget {
  const _SpotlightFallbackArt();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F172A), Color(0xFF7C3AED), Color(0xFF0891B2)],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.movie_creation_outlined,
          color: Colors.white54,
          size: 92,
        ),
      ),
    );
  }
}

class _SpotlightActions extends StatelessWidget {
  const _SpotlightActions({
    required this.post,
    required this.likeCount,
    required this.commentCount,
    required this.repostCount,
    required this.shareCount,
    required this.saveCount,
    required this.isLiked,
    required this.onLike,
    required this.onComments,
    required this.onShare,
    required this.onRepost,
    required this.onSave,
    required this.onProfile,
  });

  final DiscoverPost post;
  final int likeCount;
  final int commentCount;
  final int repostCount;
  final int shareCount;
  final int saveCount;
  final bool isLiked;
  final VoidCallback onLike;
  final VoidCallback onComments;
  final VoidCallback onShare;
  final VoidCallback onRepost;
  final VoidCallback onSave;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _SpotlightActionButton(
          icon: isLiked
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          label: formatCount(likeCount),
          active: isLiked,
          onTap: onLike,
        ),
        _SpotlightActionButton(
          icon: Icons.mode_comment_outlined,
          label: formatCount(commentCount),
          onTap: onComments,
        ),
        _SpotlightActionButton(
          icon: Icons.repeat_rounded,
          label: formatCount(repostCount),
          onTap: onRepost,
        ),
        _SpotlightActionButton(
          icon: Icons.send_outlined,
          label: formatCount(shareCount),
          onTap: onShare,
        ),
        _SpotlightActionButton(
          icon: Icons.bookmark_border_rounded,
          label: formatCount(saveCount),
          onTap: onSave,
        ),
        _SpotlightActionButton(
          icon: Icons.more_vert_rounded,
          label: '',
          onTap: onProfile,
        ),
      ],
    );
  }
}

class _SpotlightActionButton extends StatelessWidget {
  const _SpotlightActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? const Color(0xFFFF3B6B) : Colors.white;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 34),
            const SizedBox(height: 3),
            if (label.isNotEmpty)
              Text(
                label,
                style: AppTextStyles.labelMedium.copyWith(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0,
                  shadows: const [Shadow(color: Colors.black54, blurRadius: 6)],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SpotlightCreatorInfo extends StatelessWidget {
  const _SpotlightCreatorInfo({
    required this.post,
    required this.isFollowing,
    required this.canFollow,
    required this.isFollowPending,
    required this.showBrandTools,
    required this.onPreview,
    required this.onFollow,
    required this.onOpenProfile,
    required this.onCollab,
    required this.onShortlist,
    required this.onContact,
  });

  final DiscoverPost post;
  final bool isFollowing;
  final bool canFollow;
  final bool isFollowPending;
  final bool showBrandTools;
  final VoidCallback onPreview;
  final VoidCallback onFollow;
  final VoidCallback onOpenProfile;
  final VoidCallback onCollab;
  final VoidCallback onShortlist;
  final VoidCallback onContact;

  @override
  Widget build(BuildContext context) {
    final caption = post.body.trim().isEmpty ? post.title : post.body.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            GestureDetector(
              onTap: onPreview,
              child: _GradientAvatarRing(
                child: DiscoverAvatar(
                  name: post.actorName,
                  imageUrl: post.actorAvatarUrl,
                  size: 44,
                  colors: DiscoverColors.of(context),
                  tone: post.tone,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: GestureDetector(
                            onTap: onPreview,
                            child: Text(
                              post.actorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.titleMedium.copyWith(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0,
                                shadows: const [
                                  Shadow(color: Colors.black54, blurRadius: 6),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Icon(
                          Icons.verified_rounded,
                          color: Color(0xFF60A5FA),
                          size: 16,
                        ),
                        if (canFollow) ...[
                          const SizedBox(width: 10),
                          _FollowPill(
                            isFollowing: isFollowing,
                            isPending: isFollowPending,
                            onFollow: onFollow,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        post.mediaMeta.isEmpty
                            ? post.actorRoleLabel
                            : post.mediaMeta,
                        'Suggested',
                      ].where((item) => item.isNotEmpty).join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: Colors.white.withValues(alpha: 0.86),
                        fontSize: 13,
                        letterSpacing: 0,
                        shadows: const [
                          Shadow(color: Colors.black54, blurRadius: 5),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          caption,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.bodyMedium.copyWith(
            color: Colors.white,
            fontSize: 15,
            height: 1.28,
            letterSpacing: 0,
            shadows: const [Shadow(color: Colors.black54, blurRadius: 7)],
          ),
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            Expanded(
              child: _AudioLine(
                label: '${post.actorName} • Original audio',
                onTap: onPreview,
              ),
            ),
            const SizedBox(width: 10),
            _AudioTile(post: post),
          ],
        ),
        if (showBrandTools) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _MiniCta(label: 'Offer', onTap: onCollab),
              _MiniCta(label: 'Shortlist', onTap: onShortlist),
              _MiniCta(label: 'Contact', onTap: onContact),
            ],
          ),
        ],
      ],
    );
  }
}

class _GradientAvatarRing extends StatelessWidget {
  const _GradientAvatarRing({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            Color(0xFFFFD600),
            Color(0xFFFF7A00),
            Color(0xFFFF0069),
            Color(0xFF7638FA),
          ],
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: const BoxDecoration(
          color: Colors.black,
          shape: BoxShape.circle,
        ),
        child: child,
      ),
    );
  }
}

class _FollowPill extends StatelessWidget {
  const _FollowPill({
    required this.isFollowing,
    required this.isPending,
    required this.onFollow,
  });

  final bool isFollowing;
  final bool isPending;
  final VoidCallback onFollow;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: isPending ? null : onFollow,
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        disabledForegroundColor: Colors.white60,
        side: const BorderSide(color: Colors.white, width: 1.2),
        visualDensity: VisualDensity.compact,
        minimumSize: const Size(78, 34),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: AppTextStyles.labelLarge.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: 0,
        ),
      ),
      child: Text(isFollowing ? 'Following' : 'Follow'),
    );
  }
}

class _AudioLine extends StatelessWidget {
  const _AudioLine({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.north_east_rounded, color: Colors.white, size: 18),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodyMedium.copyWith(
                color: Colors.white.withValues(alpha: 0.92),
                fontSize: 14,
                letterSpacing: 0,
                shadows: const [Shadow(color: Colors.black54, blurRadius: 5)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AudioTile extends StatelessWidget {
  const _AudioTile({required this.post});

  final DiscoverPost post;

  @override
  Widget build(BuildContext context) {
    final imageUrl = post.previewImageUrl ?? post.actorAvatarUrl;
    return Container(
      width: 42,
      height: 42,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.76),
          width: 1.2,
        ),
      ),
      child: imageUrl == null
          ? const Icon(Icons.music_note_rounded, color: Colors.white, size: 22)
          : Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Icon(
                Icons.music_note_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
    );
  }
}

class _MiniCta extends StatelessWidget {
  const _MiniCta({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.16),
        foregroundColor: Colors.white,
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        textStyle: AppTextStyles.labelMedium.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: 0,
        ),
      ),
      child: Text(label),
    );
  }
}

class _SpotlightProfilePreview extends StatelessWidget {
  const _SpotlightProfilePreview({
    required this.post,
    required this.isFollowing,
    required this.canFollow,
    required this.onFollow,
    required this.onOpenProfile,
  });

  final DiscoverPost post;
  final bool isFollowing;
  final bool canFollow;
  final VoidCallback onFollow;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final colors = DiscoverColors.of(context);
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DiscoverAvatar(
                name: post.actorName,
                imageUrl: post.actorAvatarUrl,
                size: 58,
                colors: colors,
                tone: post.tone,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.actorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleLarge.copyWith(
                        color: colors.textPrimary,
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        post.actorRoleLabel,
                        post.mediaMeta,
                      ].where((item) => item.isNotEmpty).join(' • '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: colors.textSecondary,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _PreviewMetric(
                label: 'Likes',
                value: formatCount(post.engagement.likes),
              ),
              _PreviewMetric(
                label: 'Comments',
                value: formatCount(post.engagement.comments),
              ),
              _PreviewMetric(
                label: 'Shares',
                value: formatCount(post.engagement.shares),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (canFollow)
                Expanded(
                  child: OutlinedButton(
                    onPressed: onFollow,
                    child: Text(isFollowing ? 'Following' : 'Follow'),
                  ),
                ),
              if (canFollow) const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: onOpenProfile,
                  child: const Text('View Creator Profile'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PreviewMetric extends StatelessWidget {
  const _PreviewMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = DiscoverColors.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: AppTextStyles.titleMedium.copyWith(
              color: colors.textPrimary,
              letterSpacing: 0,
            ),
          ),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: colors.textMuted,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _SpotlightEmptyState extends StatelessWidget {
  const _SpotlightEmptyState({
    required this.error,
    required this.onRetry,
    required this.isLoading,
  });

  final String? error;
  final VoidCallback onRetry;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.play_circle_outline_rounded,
              color: Colors.white,
              size: 54,
            ),
            const SizedBox(height: 14),
            Text(
              error ?? 'No creator spotlights yet',
              textAlign: TextAlign.center,
              style: AppTextStyles.titleMedium.copyWith(
                color: Colors.white,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Short-form creator videos will appear here separately from Discover.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: Colors.white70,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton(
              onPressed: isLoading ? null : onRetry,
              style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
              child: Text(isLoading ? 'Loading...' : 'Refresh'),
            ),
          ],
        ),
      ),
    );
  }
}
