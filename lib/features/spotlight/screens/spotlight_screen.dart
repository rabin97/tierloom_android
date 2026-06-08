import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shimmer/shimmer.dart';
import 'package:video_player/video_player.dart';

import '../../../core/platform/native_share_service.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import '../../discover/data/discover_api_service.dart';
import '../../discover/data/discover_models.dart';
import '../../discover/utils/discover_colors.dart';
import '../../discover/utils/discover_helpers.dart';
import '../../discover/widgets/discover_avatar.dart';
import '../../profile/profile_screen.dart';
import '../data/reel_api_service.dart';
import '../data/reel_models.dart';
import '../utils/reel_share_links.dart';

// Manages a sliding window of pre-initialized VideoPlayerControllers so that
// videos adjacent to the current page are ready before the user swipes to them.
class _VideoControllerPool {
  static const _ahead = 2;
  static const _behind = 1;

  final Map<int, VideoPlayerController> _controllers = {};
  final Map<int, Future<void>> _futures = {};
  bool _isMuted = false;

  void update({
    required int activeIndex,
    required List<SpotlightReel> reels,
    required bool isMuted,
  }) {
    _isMuted = isMuted;

    final keep = <int>{};
    for (var i = activeIndex - _behind; i <= activeIndex + _ahead; i++) {
      if (i >= 0 && i < reels.length) keep.add(i);
    }

    // Dispose controllers outside the window.
    for (final idx in List.of(_controllers.keys)) {
      if (!keep.contains(idx)) {
        _controllers.remove(idx)?.dispose();
        _futures.remove(idx);
      }
    }

    // Initialize any in-window controllers that aren't created yet.
    for (final idx in keep) {
      if (_controllers.containsKey(idx)) continue;
      final reel = reels[idx];
      if (reel.isImageSpotlight) continue;
      final url = reel.mediaUrl.trim();
      if (url.isEmpty || Uri.tryParse(url) == null) continue;

      final ctrl = VideoPlayerController.networkUrl(
        Uri.parse(url),
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      _controllers[idx] = ctrl;
      _futures[idx] = ctrl
          .initialize()
          .then((_) async {
            await ctrl.setLooping(true);
            await ctrl.setVolume(_isMuted ? 0 : 1);
            // Active controller is told to play by the surface via isActive prop.
          })
          .catchError((_) {});
    }
  }

  void syncVolume(bool isMuted) {
    _isMuted = isMuted;
    for (final ctrl in _controllers.values) {
      if (ctrl.value.isInitialized) {
        unawaited(ctrl.setVolume(isMuted ? 0 : 1));
      }
    }
  }

  VideoPlayerController? controllerAt(int index) => _controllers[index];
  Future<void>? futureAt(int index) => _futures[index];

  void dispose() {
    for (final ctrl in _controllers.values) {
      ctrl.dispose();
    }
    _controllers.clear();
    _futures.clear();
  }
}

class SpotlightScreen extends StatefulWidget {
  const SpotlightScreen({
    super.key,
    this.initialReelId,
    this.isVisible = true,
    this.onCreate,
    ReelFeedRepository? reelRepository,
    DiscoverFeedRepository? feedRepository,
  }) : _reelRepository = reelRepository,
       _legacyFeedRepository = feedRepository;

  final String? initialReelId;
  final bool isVisible;
  final VoidCallback? onCreate;
  final ReelFeedRepository? _reelRepository;
  final DiscoverFeedRepository? _legacyFeedRepository;

  @override
  State<SpotlightScreen> createState() => _SpotlightScreenState();
}

class _SpotlightScreenState extends State<SpotlightScreen> {
  static const _audioPreferenceKey = 'tierloom.spotlight.audio.muted.v1';
  static const _audioPreferenceStorage = FlutterSecureStorage();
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

  late final ReelFeedRepository _repository;
  late final bool _ownsRepository;
  final _pageController = PageController();
  final _shareService = const NativeShareService();
  final _pool = _VideoControllerPool();

  List<SpotlightReel> _reels = const [];
  String? _nextCursor;
  String _category = 'All';
  bool _hasMore = true;
  bool _isInitialLoading = true;
  bool _isLoadingMore = false;
  bool _isMuted = false;
  int _activeIndex = 0;
  String? _error;
  final Map<String, bool> _likeOverrides = {};
  final Map<String, int> _likeCountOverrides = {};
  final Set<String> _pendingLikeIds = {};
  final Map<String, bool> _followOverrides = {};
  final Set<String> _pendingFollowKeys = {};
  final Map<String, int> _commentCountOverrides = {};
  final Map<String, bool> _saveOverrides = {};
  final Map<String, int> _saveCountOverrides = {};
  final Set<String> _pendingSaveIds = {};
  final Set<String> _trackedViewIds = {};

  @override
  void initState() {
    super.initState();
    _repository =
        widget._reelRepository ??
        (widget._legacyFeedRepository == null
            ? ReelApiService()
            : _DiscoverReelRepositoryAdapter(widget._legacyFeedRepository!));
    _ownsRepository =
        widget._reelRepository == null && widget._legacyFeedRepository == null;
    unawaited(_restoreAudioPreference());
    _loadFirstPage();
  }

  @override
  void didUpdateWidget(covariant SpotlightScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialReelId != widget.initialReelId) {
      _loadFirstPage();
    }
  }

  @override
  void dispose() {
    _pool.dispose();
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
      _activeIndex = 0;
      _trackedViewIds.clear();
    });

    try {
      final initialReelId = widget.initialReelId;
      final pinnedReel = initialReelId == null
          ? null
          : await _repository.fetchReel(initialReelId);
      final page = await _repository.fetchFeed(
        limit: _pageSize,
        tag: _categoryTag,
      );
      if (!mounted) return;
      setState(() {
        final feed = page.reels;
        _reels = pinnedReel == null
            ? feed
            : [pinnedReel, ...feed.where((reel) => reel.id != pinnedReel.id)];
        _nextCursor = page.nextCursor;
        _hasMore = page.hasMore;
      });
      _pool.update(activeIndex: 0, reels: _reels, isMuted: _isMuted);
      _trackVisibleReel(0);
      _queueLoadMoreIfNeeded();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _reelErrorMessage(error));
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
        tag: _categoryTag,
      );
      if (!mounted) return;
      setState(() {
        final seen = _reels.map((post) => post.id).toSet();
        _reels = [
          ..._reels,
          ...page.reels.where((post) => !seen.contains(post.id)),
        ];
        _nextCursor = page.nextCursor;
        _hasMore = page.hasMore;
      });
      _pool.update(activeIndex: _activeIndex, reels: _reels, isMuted: _isMuted);
      _queueLoadMoreIfNeeded();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _reelErrorMessage(error));
    } finally {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  void _queueLoadMoreIfNeeded() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _reels.length >= 4 || !_hasMore) return;
      _loadMore();
    });
  }

  String? get _categoryTag =>
      _category == 'All' ? null : _category.toLowerCase();

  List<SpotlightReel> get _visibleReels => _reels;

  bool _resolveLiked(SpotlightReel reel) =>
      _likeOverrides[reel.id] ?? reel.viewerHasLiked;

  int _resolveLikeCount(SpotlightReel reel) =>
      _likeCountOverrides[reel.id] ?? reel.counts.likes;

  int _resolveCommentCount(SpotlightReel reel) =>
      _commentCountOverrides[reel.id] ?? reel.counts.comments;

  bool _resolveSaved(SpotlightReel reel) =>
      _saveOverrides[reel.id] ?? reel.viewerHasSaved;

  int _resolveSaveCount(SpotlightReel reel) =>
      _saveCountOverrides[reel.id] ?? reel.counts.saves;

  bool _resolveFollowing(SpotlightReel reel) {
    final key = _actorFollowKey(reel);
    if (key == null) return reel.creator.viewerFollowsCreator;
    return _followOverrides[key] ?? reel.creator.viewerFollowsCreator;
  }

  bool _canFollow(SpotlightReel reel) {
    final actorId = reel.creatorId;
    final user = authSessionStore.user;
    if (actorId.isEmpty || user == null) return false;
    if (actorId == user.id) return false;
    return _normalizeHandle(reel.actorHandle) !=
        _normalizeHandle(user.username);
  }

  bool _isFollowPending(SpotlightReel reel) {
    final key = _actorFollowKey(reel);
    return key != null && _pendingFollowKeys.contains(key);
  }

  String? _actorFollowKey(SpotlightReel reel) {
    final actorId = reel.creatorId.trim();
    if (actorId.isNotEmpty) return actorId;
    final handle = _normalizeHandle(reel.actorHandle);
    return handle.isEmpty ? null : handle;
  }

  String _normalizeHandle(String value) =>
      value.trim().replaceFirst(RegExp(r'^@'), '').toLowerCase();

  Future<void> _toggleLike(SpotlightReel reel) async {
    if (_pendingLikeIds.contains(reel.id)) return;

    final previousLiked = _resolveLiked(reel);
    final previousCount = _resolveLikeCount(reel);
    final nextLiked = !previousLiked;
    final nextCount = (previousCount + (nextLiked ? 1 : -1)).clamp(0, 1 << 31);

    setState(() {
      _likeOverrides[reel.id] = nextLiked;
      _likeCountOverrides[reel.id] = nextCount;
      _pendingLikeIds.add(reel.id);
    });

    try {
      final result = await _repository.toggleLike(reel.id);
      if (!mounted) return;
      setState(() {
        _likeOverrides[reel.id] = result.active;
        _likeCountOverrides[reel.id] = result.count;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _likeOverrides[reel.id] = previousLiked;
        _likeCountOverrides[reel.id] = previousCount;
      });
      _showMessage('Like failed. Please try again later.');
    } finally {
      if (mounted) setState(() => _pendingLikeIds.remove(reel.id));
    }
  }

  Future<void> _toggleFollow(SpotlightReel reel) async {
    final key = _actorFollowKey(reel);
    if (key == null || !_canFollow(reel) || _pendingFollowKeys.contains(key)) {
      return;
    }

    final previous = _resolveFollowing(reel);
    if (previous) {
      _showMessage('You are already following this creator.');
      return;
    }

    setState(() {
      _followOverrides[key] = true;
      _pendingFollowKeys.add(key);
    });

    try {
      final result = await _repository.followCreator(reel.id);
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

  Future<void> _shareReel(SpotlightReel reel) async {
    final shareUri = buildReelShareUri(
      reelId: reel.id,
      referrer: authSessionStore.user,
    );
    try {
      await _shareService.shareText(
        text: 'Watch this reel on Tierloom: $shareUri',
        subject: reel.title,
      );
      try {
        final result = await _repository.shareReel(
          reel.id,
          target: 'copy-link',
        );
        if (!mounted) return;
        setState(() {
          _reels = _reels
              .map(
                (item) => item.id == reel.id
                    ? item.copyWith(
                        counts: item.counts.copyWith(shares: result.shareCount),
                      )
                    : item,
              )
              .toList();
        });
      } catch (_) {}
    } catch (_) {
      if (!mounted) return;
      _showMessage('Share failed. Please try again later.');
    }
  }

  Future<void> _toggleSave(SpotlightReel reel) async {
    if (_pendingSaveIds.contains(reel.id)) return;

    final previousSaved = _resolveSaved(reel);
    final previousCount = _resolveSaveCount(reel);
    final nextSaved = !previousSaved;
    final nextCount = (previousCount + (nextSaved ? 1 : -1)).clamp(0, 1 << 31);

    setState(() {
      _saveOverrides[reel.id] = nextSaved;
      _saveCountOverrides[reel.id] = nextCount;
      _pendingSaveIds.add(reel.id);
    });

    try {
      final result = await _repository.toggleSave(reel.id);
      if (!mounted) return;
      setState(() {
        _saveOverrides[reel.id] = result.active;
        _saveCountOverrides[reel.id] = result.count;
      });
      _showMessage(
        result.active ? 'Saved to Saved Reels.' : 'Removed from Saved Reels.',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saveOverrides[reel.id] = previousSaved;
        _saveCountOverrides[reel.id] = previousCount;
      });
      _showMessage('Save failed. Please try again later.');
    } finally {
      if (mounted) setState(() => _pendingSaveIds.remove(reel.id));
    }
  }

  void _openComments(SpotlightReel reel) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ReelCommentsSheet(
        reel: reel,
        repository: _repository,
        onCommentCountChanged: (delta) {
          final next = (_resolveCommentCount(reel) + delta).clamp(0, 1 << 31);
          setState(() => _commentCountOverrides[reel.id] = next);
        },
      ),
    );
  }

  void _openProfile(SpotlightReel reel) {
    final username = _normalizeHandle(reel.actorHandle);
    final profileId = reel.creatorId.trim();
    if (username.isEmpty && profileId.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(
          profileId: profileId.isEmpty ? null : profileId,
          username: username.isEmpty ? null : username,
          profileType: reel.role,
        ),
      ),
    );
  }

  void _showProfilePreview(SpotlightReel reel) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SpotlightProfilePreview(
        reel: reel,
        isFollowing: _resolveFollowing(reel),
        canFollow: _canFollow(reel),
        onFollow: () {
          Navigator.of(context).pop();
          _toggleFollow(reel);
        },
        onOpenProfile: () {
          Navigator.of(context).pop();
          _openProfile(reel);
        },
      ),
    );
  }

  void _trackVisibleReel(int index) {
    if (index < 0 || index >= _reels.length) return;
    final reel = _reels[index];
    if (!_trackedViewIds.add(reel.id)) return;
    unawaited(
      _repository.trackView(
        reelId: reel.id,
        eventId:
            'mobile-${authSessionStore.user?.id ?? 'guest'}-${reel.id}-${DateTime.now().microsecondsSinceEpoch}',
        event: 'VIEWED',
        watchDurationMs: 1000,
        completionPercentage: 1,
      ),
    );
  }

  Future<void> _restoreAudioPreference() async {
    try {
      final raw = await _audioPreferenceStorage.read(key: _audioPreferenceKey);
      if (!mounted || raw == null) return;
      setState(() => _isMuted = raw == 'true');
    } catch (_) {}
  }

  void _toggleAudio() {
    final nextMuted = !_isMuted;
    setState(() => _isMuted = nextMuted);
    _pool.syncVolume(nextMuted);
    unawaited(
      _audioPreferenceStorage.write(
        key: _audioPreferenceKey,
        value: '$nextMuted',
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
    final reels = _visibleReels;

    return Material(
      color: Colors.black,
      child: Stack(
        children: [
          if (_isInitialLoading)
            const Center(child: CircularProgressIndicator(strokeWidth: 2))
          else if (reels.isEmpty)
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
                itemCount: reels.length,
                onPageChanged: (index) {
                  setState(() => _activeIndex = index);
                  _pool.update(
                    activeIndex: index,
                    reels: reels,
                    isMuted: _isMuted,
                  );
                  _trackVisibleReel(index);
                  if (index >= reels.length - 3) _loadMore();
                },
                itemBuilder: (context, index) {
                  final reel = reels[index];
                  return _SpotlightVideoPage(
                    reel: reel,
                    isActive: widget.isVisible && index == _activeIndex,
                    isMuted: _isMuted,
                    preloadedController: _pool.controllerAt(index),
                    preloadFuture: _pool.futureAt(index),
                    likeCount: _resolveLikeCount(reel),
                    commentCount: _resolveCommentCount(reel),
                    viewCount: reel.counts.views,
                    shareCount: reel.counts.shares,
                    saveCount: _resolveSaveCount(reel),
                    isLiked: _resolveLiked(reel),
                    isSaved: _resolveSaved(reel),
                    isFollowing: _resolveFollowing(reel),
                    canFollow: _canFollow(reel),
                    isFollowPending: _isFollowPending(reel),
                    showBrandTools: _isBrandUser,
                    onLike: () => _toggleLike(reel),
                    onComments: () => _openComments(reel),
                    onShare: () => _shareReel(reel),
                    onSave: () => _toggleSave(reel),
                    onProfile: () => _openProfile(reel),
                    onPreview: () => _showProfilePreview(reel),
                    onFollow: () => _toggleFollow(reel),
                    onToggleAudio: _toggleAudio,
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
              onCreate: widget.onCreate,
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

String _reelErrorMessage(Object error) {
  if (error is ApiException) {
    final message = error.message.toLowerCase();
    if (error.statusCode == 404 &&
        message.contains('cannot get') &&
        message.contains('/reels/')) {
      return 'Reels are not available on this server yet.';
    }
    return error.message;
  }
  return discoverErrorMessage(error);
}

String formatDuration(int durationMs) {
  if (durationMs <= 0) return '';
  final totalSeconds = (durationMs / 1000).round();
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

class _DiscoverReelRepositoryAdapter implements ReelFeedRepository {
  _DiscoverReelRepositoryAdapter(this._repository);

  final DiscoverFeedRepository _repository;

  @override
  void close() => _repository.close();

  @override
  Future<ReelFeedPage> fetchFeed({
    String? cursor,
    int limit = 12,
    ReelFeedScope scope = ReelFeedScope.all,
    String? creator,
    String? tag,
  }) async {
    final page = await _repository.fetchFeed(cursor: cursor, limit: limit);
    final reels = page.posts
        .where((post) => post.mediaKind == DiscoverMediaKind.video)
        .where((post) => _matchesTag(post, tag))
        .map(_fromDiscoverPost)
        .toList();
    return ReelFeedPage(
      reels: reels,
      nextCursor: page.nextCursor,
      hasMore: page.hasMore,
    );
  }

  @override
  Future<SpotlightReel> fetchReel(String reelId) async {
    return _fromDiscoverPost(await _repository.fetchPost(reelId));
  }

  @override
  Future<SpotlightReel> createReel(
    ReelCreateDraft draft, {
    ReelPublishProgress? onProgress,
  }) {
    throw const ApiException('Reel creation requires the reels server module.');
  }

  @override
  Future<ReelToggleState> toggleLike(String reelId) async {
    final result = await _repository.togglePostLike(reelId);
    return ReelToggleState(active: result.active, count: result.count);
  }

  @override
  Future<ReelToggleState> toggleSave(String reelId) async {
    return const ReelToggleState(active: true, count: 1);
  }

  @override
  Future<ReelShareState> shareReel(String reelId, {String? target}) async {
    final result = await _repository.sharePost(reelId);
    return ReelShareState(
      shareCount: result.shareCount,
      alreadyShared: result.alreadyShared,
    );
  }

  @override
  Future<ReelFollowState> followCreator(String reelId) async {
    final reel = await fetchReel(reelId);
    final result = await _repository.followUser(reel.creatorId);
    return ReelFollowState(
      creatorId: reel.creatorId,
      isFollowing: result.isFollowing,
    );
  }

  @override
  Future<void> trackView({
    required String reelId,
    required String eventId,
    String event = 'VIEWED',
    int watchDurationMs = 0,
    int completionPercentage = 0,
    String source = 'spotlight',
  }) async {}

  @override
  Future<ReelCommentsPage> fetchComments({
    required String reelId,
    String? cursor,
    int limit = 20,
    String sort = 'new',
    int replyPreview = 2,
  }) async {
    throw const ApiException('Legacy comments are unavailable for reels.');
  }

  @override
  Future<ReelCommentsPage> fetchReplies({
    required String parentId,
    String? cursor,
    int limit = 10,
  }) async {
    throw const ApiException('Legacy replies are unavailable for reels.');
  }

  @override
  Future<ReelComment> createComment({
    required String reelId,
    required String body,
    String? parentId,
  }) async {
    throw const ApiException('Legacy comments are unavailable for reels.');
  }

  @override
  Future<ReelCommentLikeState> toggleCommentLike(String commentId) async {
    throw const ApiException('Legacy comments are unavailable for reels.');
  }

  @override
  Future<void> deleteComment(String commentId) async {
    throw const ApiException('Legacy comments are unavailable for reels.');
  }

  bool _matchesTag(DiscoverPost post, String? tag) {
    if (tag == null || tag.isEmpty) return true;
    final needle = tag.toLowerCase();
    final haystack =
        '${post.formatLabel} ${post.mediaTitle} ${post.mediaMeta} ${post.title} ${post.body}'
            .toLowerCase();
    return haystack.contains(needle);
  }

  SpotlightReel _fromDiscoverPost(DiscoverPost post) {
    final handle = post.actorHandle.startsWith('@')
        ? post.actorHandle
        : '@${post.actorHandle}';
    final creatorId = post.actorId ?? _normalizeLegacyHandle(handle);

    return SpotlightReel(
      id: post.repostTargetId,
      creatorId: creatorId,
      creator: ReelCreator(
        id: creatorId,
        name: post.actorName,
        handle: handle,
        avatarUrl: post.actorAvatarUrl,
        category: post.mediaMeta.isEmpty ? post.actorRoleLabel : post.mediaMeta,
        isVerified: true,
        viewerFollowsCreator: post.viewerFollowing,
        role: post.role,
      ),
      caption: post.body.trim().isEmpty ? post.title : post.body,
      hashtags: const [],
      brandMentions: const [],
      campaignTags: const [],
      videoUrl: post.mediaUrl ?? '',
      playbackUrl: post.mediaUrl ?? '',
      thumbnailUrl: post.previewImageUrl,
      durationMs: 0,
      counts: ReelCounts(
        views: 0,
        likes: post.engagement.likes,
        comments: post.engagement.comments,
        shares: post.engagement.shares,
        saves: post.engagement.signals,
      ),
      viewerHasLiked: post.viewerLiked,
      viewerHasSaved: false,
    );
  }

  String _normalizeLegacyHandle(String value) =>
      value.trim().replaceFirst(RegExp(r'^@'), '').toLowerCase();
}

class _ReelCommentsSheet extends StatefulWidget {
  const _ReelCommentsSheet({
    required this.reel,
    required this.repository,
    required this.onCommentCountChanged,
  });

  final SpotlightReel reel;
  final ReelFeedRepository repository;
  final ValueChanged<int> onCommentCountChanged;

  @override
  State<_ReelCommentsSheet> createState() => _ReelCommentsSheetState();
}

class _ReelCommentsSheetState extends State<_ReelCommentsSheet> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final List<ReelComment> _comments = [];
  String? _nextCursor;
  bool _hasMore = true;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _isSending = false;
  String? _replyToCommentId;
  String? _replyToHandle;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadFirstPage();
    _scrollController.addListener(_maybeLoadMore);
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadFirstPage() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _nextCursor = null;
      _hasMore = true;
    });

    try {
      final page = await widget.repository.fetchComments(
        reelId: widget.reel.id,
      );
      if (!mounted) return;
      setState(() {
        _comments
          ..clear()
          ..addAll(page.comments);
        _nextCursor = page.nextCursor;
        _hasMore = page.hasMore;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _reelErrorMessage(error));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasMore || _nextCursor == null) return;
    setState(() => _isLoadingMore = true);

    try {
      final page = await widget.repository.fetchComments(
        reelId: widget.reel.id,
        cursor: _nextCursor,
      );
      if (!mounted) return;
      setState(() {
        _comments.addAll(page.comments);
        _nextCursor = page.nextCursor;
        _hasMore = page.hasMore;
      });
    } catch (_) {
      if (!mounted) return;
      _showMessage('Could not load more comments.');
    } finally {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  void _maybeLoadMore() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 160) {
      _loadMore();
    }
  }

  Future<void> _sendComment() async {
    final body = _controller.text.trim();
    if (body.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    try {
      final created = await widget.repository.createComment(
        reelId: widget.reel.id,
        body: body,
        parentId: _replyToCommentId,
      );
      if (!mounted) return;
      setState(() {
        if (_replyToCommentId == null) {
          _comments.insert(0, created);
          widget.onCommentCountChanged(1);
        } else {
          _comments
            ..clear()
            ..add(created);
          _replyToCommentId = null;
          _replyToHandle = null;
          widget.onCommentCountChanged(1);
          _loadFirstPage();
        }
        _controller.clear();
      });
    } catch (_) {
      if (!mounted) return;
      _showMessage('Comment failed. Please try again.');
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _toggleCommentLike(ReelComment comment) async {
    final previousLiked = comment.viewerHasLiked;
    final previousCount = comment.likeCount;
    final nextLiked = !previousLiked;
    _replaceComment(
      comment.copyWith(
        viewerHasLiked: nextLiked,
        likeCount: (previousCount + (nextLiked ? 1 : -1)).clamp(0, 1 << 31),
      ),
    );

    try {
      final state = await widget.repository.toggleCommentLike(comment.id);
      if (!mounted) return;
      _replaceComment(
        comment.copyWith(
          viewerHasLiked: state.liked,
          likeCount: state.likeCount,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      _replaceComment(
        comment.copyWith(
          viewerHasLiked: previousLiked,
          likeCount: previousCount,
        ),
      );
      _showMessage('Could not update comment like.');
    }
  }

  Future<void> _deleteComment(ReelComment comment) async {
    try {
      await widget.repository.deleteComment(comment.id);
      if (!mounted) return;
      setState(() => _comments.removeWhere((item) => item.id == comment.id));
      widget.onCommentCountChanged(-1);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Could not delete comment.');
    }
  }

  void _replaceComment(ReelComment updated) {
    setState(() {
      for (var index = 0; index < _comments.length; index += 1) {
        if (_comments[index].id == updated.id) {
          _comments[index] = updated;
          return;
        }
        final replies = _comments[index].replies;
        final replyIndex = replies.indexWhere(
          (reply) => reply.id == updated.id,
        );
        if (replyIndex >= 0) {
          final nextReplies = [...replies]..[replyIndex] = updated;
          _comments[index] = _comments[index].copyWith(replies: nextReplies);
          return;
        }
      }
    });
  }

  void _replyTo(ReelComment comment) {
    setState(() {
      _replyToCommentId = comment.id;
      _replyToHandle = comment.authorHandle;
    });
    _controller.text = '';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = DiscoverColors.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final sheetHeight = MediaQuery.sizeOf(context).height * 0.76;

    return Container(
      height: sheetHeight,
      margin: EdgeInsets.only(
        left: 10,
        right: 10,
        bottom: bottomInset > 0 ? bottomInset : 10,
      ),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 8, 8),
            child: Row(
              children: [
                Text(
                  'Comments',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: colors.textPrimary,
                    letterSpacing: 0,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: colors.textSecondary),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                : _error != null
                ? _CommentSheetMessage(
                    message: _error!,
                    onRetry: _loadFirstPage,
                  )
                : _comments.isEmpty
                ? _CommentSheetMessage(
                    message: 'No comments yet. Start the conversation.',
                    onRetry: _loadFirstPage,
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    itemCount: _comments.length + (_isLoadingMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= _comments.length) {
                        return const Padding(
                          padding: EdgeInsets.all(18),
                          child: Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        );
                      }
                      final comment = _comments[index];
                      return _ReelCommentTile(
                        comment: comment,
                        onLike: () => _toggleCommentLike(comment),
                        onReply: () => _replyTo(comment),
                        onDelete: comment.authorId == authSessionStore.user?.id
                            ? () => _deleteComment(comment)
                            : null,
                      );
                    },
                  ),
          ),
          if (_replyToHandle != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Replying to $_replyToHandle',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: colors.textMuted,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _replyToCommentId = null;
                        _replyToHandle = null;
                      });
                    },
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendComment(),
                    decoration: InputDecoration(
                      hintText: _replyToCommentId == null
                          ? 'Add a comment'
                          : 'Write a reply',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _isSending ? null : _sendComment,
                  icon: _isSending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.arrow_upward_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReelCommentTile extends StatelessWidget {
  const _ReelCommentTile({
    required this.comment,
    required this.onLike,
    required this.onReply,
    this.onDelete,
  });

  final ReelComment comment;
  final VoidCallback onLike;
  final VoidCallback onReply;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = DiscoverColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DiscoverAvatar(
                name: comment.authorName,
                imageUrl: comment.authorAvatarUrl,
                size: 34,
                colors: colors,
                tone: DiscoverTone.cyan,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      [
                        comment.authorName,
                        comment.authorHandle,
                      ].where((item) => item.isNotEmpty).join(' '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelLarge.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      comment.isDeleted ? 'Comment deleted' : comment.body,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: comment.isDeleted
                            ? colors.textMuted
                            : colors.textPrimary,
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        InkWell(
                          onTap: onLike,
                          child: Text(
                            '${comment.viewerHasLiked ? 'Liked' : 'Like'} · ${formatCount(comment.likeCount)}',
                            style: AppTextStyles.labelMedium.copyWith(
                              color: comment.viewerHasLiked
                                  ? const Color(0xFFFF3B6B)
                                  : colors.textMuted,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        InkWell(
                          onTap: onReply,
                          child: Text(
                            'Reply',
                            style: AppTextStyles.labelMedium.copyWith(
                              color: colors.textMuted,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (comment.replies.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      for (final reply in comment.replies)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: _ReelCommentTile(
                            comment: reply,
                            onLike: onLike,
                            onReply: onReply,
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              if (onDelete != null)
                IconButton(
                  onPressed: onDelete,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: colors.textMuted,
                    size: 20,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CommentSheetMessage extends StatelessWidget {
  const _CommentSheetMessage({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = DiscoverColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: colors.textSecondary,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Refresh')),
          ],
        ),
      ),
    );
  }
}

class _SpotlightTopBar extends StatelessWidget {
  const _SpotlightTopBar({
    required this.categories,
    required this.selectedCategory,
    required this.onCreate,
    required this.onCategoryChanged,
  });

  final List<String> categories;
  final String selectedCategory;
  final VoidCallback? onCreate;
  final ValueChanged<String> onCategoryChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: onCreate,
          tooltip: 'Create',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.add_rounded, color: Colors.white, size: 34),
        ),
        const SizedBox(width: 10),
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
      ],
    );
  }
}

class _SpotlightVideoPage extends StatelessWidget {
  const _SpotlightVideoPage({
    required this.reel,
    required this.isActive,
    required this.isMuted,
    this.preloadedController,
    this.preloadFuture,
    required this.likeCount,
    required this.commentCount,
    required this.viewCount,
    required this.shareCount,
    required this.saveCount,
    required this.isLiked,
    required this.isSaved,
    required this.isFollowing,
    required this.canFollow,
    required this.isFollowPending,
    required this.showBrandTools,
    required this.onLike,
    required this.onComments,
    required this.onShare,
    required this.onSave,
    required this.onProfile,
    required this.onPreview,
    required this.onFollow,
    required this.onToggleAudio,
    required this.onCollab,
    required this.onShortlist,
    required this.onContact,
  });

  final SpotlightReel reel;
  final bool isActive;
  final bool isMuted;
  final VideoPlayerController? preloadedController;
  final Future<void>? preloadFuture;
  final int likeCount;
  final int commentCount;
  final int viewCount;
  final int shareCount;
  final int saveCount;
  final bool isLiked;
  final bool isSaved;
  final bool isFollowing;
  final bool canFollow;
  final bool isFollowPending;
  final bool showBrandTools;
  final VoidCallback onLike;
  final VoidCallback onComments;
  final VoidCallback onShare;
  final VoidCallback onSave;
  final VoidCallback onProfile;
  final VoidCallback onPreview;
  final VoidCallback onFollow;
  final VoidCallback onToggleAudio;
  final VoidCallback onCollab;
  final VoidCallback onShortlist;
  final VoidCallback onContact;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Stack(
      fit: StackFit.expand,
      children: [
        _SpotlightVideoSurface(
          reel: reel,
          isActive: isActive,
          isMuted: isMuted,
          preloadedController: preloadedController,
          preloadFuture: preloadFuture,
          onToggleAudio: onToggleAudio,
        ),
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black54, Colors.transparent, Colors.black87],
                stops: [0, 0.42, 1],
              ),
            ),
          ),
        ),
        Positioned(
          right: 12,
          bottom: bottomInset + 104,
          child: _SpotlightActions(
            reel: reel,
            likeCount: likeCount,
            commentCount: commentCount,
            viewCount: viewCount,
            shareCount: shareCount,
            saveCount: saveCount,
            isLiked: isLiked,
            isSaved: isSaved,
            onLike: onLike,
            onComments: onComments,
            onShare: onShare,
            onSave: onSave,
            onProfile: onProfile,
          ),
        ),
        Positioned(
          left: 16,
          right: 76,
          bottom: bottomInset + 16,
          child: _SpotlightCreatorInfo(
            reel: reel,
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

class _SpotlightVideoSurface extends StatefulWidget {
  const _SpotlightVideoSurface({
    required this.reel,
    required this.isActive,
    required this.isMuted,
    required this.onToggleAudio,
    this.preloadedController,
    this.preloadFuture,
  });

  final SpotlightReel reel;
  final bool isActive;
  final bool isMuted;
  final VoidCallback onToggleAudio;
  // When provided by the pool, we use this controller and don't own its lifecycle.
  final VideoPlayerController? preloadedController;
  final Future<void>? preloadFuture;

  @override
  State<_SpotlightVideoSurface> createState() => _SpotlightVideoSurfaceState();
}

class _SpotlightVideoSurfaceState extends State<_SpotlightVideoSurface> {
  // Self-managed controller, used only when the pool hasn't provided one.
  VideoPlayerController? _ownedController;
  Future<void>? _ownedInitFuture;
  String? _ownedUrl;

  bool _isPausedByUser = false;
  bool _loadFailed = false;
  Future<void>? _observedInitFuture;

  VideoPlayerController? get _ctrl =>
      widget.preloadedController ?? _ownedController;

  Future<void>? get _initFuture => widget.preloadedController != null
      ? widget.preloadFuture
      : _ownedInitFuture;

  @override
  void initState() {
    super.initState();
    if (widget.preloadedController == null) _initOwned();
    _observeInitFuture();
    _syncPlayback();
  }

  @override
  void didUpdateWidget(_SpotlightVideoSurface old) {
    super.didUpdateWidget(old);

    if (widget.preloadedController != null) {
      // Pool is managing this controller.
      if (old.preloadedController == null) {
        // Switched from self-managed to pool; release our owned controller.
        _disposeOwned();
      } else if (old.preloadedController != widget.preloadedController) {
        // Pool swapped to a different controller (URL change); reset user-state.
        _isPausedByUser = false;
        _loadFailed = false;
      }
      if (old.isActive != widget.isActive ||
          old.preloadedController != widget.preloadedController) {
        _syncPlayback();
      }
      if (old.isMuted != widget.isMuted) _syncVolume();
      _observeInitFuture();
    } else {
      // Self-managed fallback.
      if (old.reel.mediaUrl != widget.reel.mediaUrl) {
        _initOwned();
        _observeInitFuture();
        return;
      }
      if (old.isActive != widget.isActive) _syncPlayback();
      if (old.isMuted != widget.isMuted) _syncVolume();
      _observeInitFuture();
    }
  }

  @override
  void dispose() {
    _disposeOwned();
    // Preloaded controller is owned by the pool — do not dispose it here.
    super.dispose();
  }

  void _initOwned() {
    if (widget.reel.isImageSpotlight) {
      _disposeOwned();
      return;
    }
    final url = widget.reel.mediaUrl.trim();
    if (url.isEmpty || Uri.tryParse(url) == null) {
      _disposeOwned();
      return;
    }
    if (_ownedUrl == url && _ownedController != null) return;
    _disposeOwned();
    _ownedUrl = url;
    _isPausedByUser = false;
    _loadFailed = false;

    final ctrl = VideoPlayerController.networkUrl(
      Uri.parse(url),
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _ownedController = ctrl;
    _ownedInitFuture = ctrl
        .initialize()
        .then((_) async {
          await ctrl.setLooping(true);
          await ctrl.setVolume(widget.isMuted ? 0 : 1);
          if (widget.isActive && !_isPausedByUser) await ctrl.play();
          if (mounted) setState(() {});
        })
        .catchError((_) {
          if (mounted) setState(() => _loadFailed = true);
        });
  }

  void _observeInitFuture() {
    final ctrl = _ctrl;
    final future = _initFuture;
    if (ctrl == null ||
        future == null ||
        identical(future, _observedInitFuture)) {
      return;
    }
    _observedInitFuture = future;
    unawaited(
      future.then((_) {
        if (!mounted || _ctrl != ctrl) return;
        _syncVolume();
        _syncPlayback();
        setState(() {});
      }),
    );
  }

  void _disposeOwned() {
    _ownedUrl = null;
    _ownedInitFuture = null;
    _isPausedByUser = false;
    _loadFailed = false;
    final ctrl = _ownedController;
    _ownedController = null;
    unawaited(ctrl?.dispose());
  }

  void _syncPlayback() {
    final ctrl = _ctrl;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    if (widget.isActive && !_isPausedByUser) {
      unawaited(ctrl.play());
    } else {
      unawaited(ctrl.pause());
    }
  }

  void _syncVolume() {
    final ctrl = _ctrl;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    unawaited(ctrl.setVolume(widget.isMuted ? 0 : 1));
  }

  void _togglePlayback() {
    if (widget.reel.isImageSpotlight || !widget.isActive) return;
    final ctrl = _ctrl;
    if (ctrl == null || !ctrl.value.isInitialized) return;

    if (ctrl.value.isPlaying) {
      setState(() => _isPausedByUser = true);
      unawaited(ctrl.pause());
      return;
    }

    setState(() => _isPausedByUser = false);
    unawaited(ctrl.play());
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = widget.reel.previewImageUrl;
    final ctrl = _ctrl;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _togglePlayback,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (ctrl != null)
            FutureBuilder<void>(
              future: _initFuture,
              builder: (context, snapshot) {
                if (ctrl.value.isInitialized) {
                  return _SpotlightMediaStage(
                    child: AspectRatio(
                      aspectRatio: ctrl.value.aspectRatio,
                      child: VideoPlayer(ctrl),
                    ),
                  );
                }
                // Show error poster when init finished but controller is still
                // not initialized (means it failed).
                if (_loadFailed ||
                    (snapshot.connectionState == ConnectionState.done &&
                        !ctrl.value.isInitialized)) {
                  return _SpotlightPoster(
                    imageUrl: imageUrl,
                    reel: widget.reel,
                    showPlay: false,
                  );
                }
                return _SpotlightVideoLoader(thumbnailUrl: imageUrl);
              },
            )
          else
            _SpotlightPoster(
              imageUrl: imageUrl,
              reel: widget.reel,
              showPlay: !widget.reel.isImageSpotlight,
            ),
          if (!widget.reel.isImageSpotlight &&
              ctrl != null &&
              ctrl.value.isInitialized &&
              _isPausedByUser)
            const Center(child: _SpotlightPausedIndicator()),
          if (!widget.reel.isImageSpotlight)
            Positioned(
              left: 16,
              bottom: MediaQuery.paddingOf(context).bottom + 106,
              child: _AudioToggleButton(
                isMuted: widget.isMuted,
                onTap: widget.onToggleAudio,
              ),
            ),
        ],
      ),
    );
  }
}

class _SpotlightVideoLoader extends StatelessWidget {
  const _SpotlightVideoLoader({this.thumbnailUrl});

  final String? thumbnailUrl;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (thumbnailUrl != null && thumbnailUrl!.isNotEmpty)
          CachedNetworkImage(
            imageUrl: thumbnailUrl!,
            fit: BoxFit.cover,
            fadeInDuration: Duration.zero,
            errorWidget: (_, _, _) => const ColoredBox(color: Colors.black),
          )
        else
          const ColoredBox(color: Colors.black),
        Shimmer.fromColors(
          baseColor: Colors.white.withValues(alpha: 0.04),
          highlightColor: Colors.white.withValues(alpha: 0.13),
          child: Container(color: Colors.white),
        ),
        const Center(
          child: SizedBox(
            width: 34,
            height: 34,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

class _SpotlightPausedIndicator extends StatelessWidget {
  const _SpotlightPausedIndicator();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.34),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.42)),
      ),
      child: const Icon(
        Icons.play_arrow_rounded,
        color: Colors.white,
        size: 42,
      ),
    );
  }
}

class _SpotlightPoster extends StatelessWidget {
  const _SpotlightPoster({
    required this.imageUrl,
    required this.reel,
    required this.showPlay,
  });

  final String? imageUrl;
  final SpotlightReel reel;
  final bool showPlay;

  @override
  Widget build(BuildContext context) {
    return _SpotlightMediaStage(
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (imageUrl != null)
            CachedNetworkImage(
              imageUrl: imageUrl!,
              fit: BoxFit.contain,
              errorWidget: (_, _, _) => _SpotlightFallbackArt(reel: reel),
              placeholder: (_, _) => const ColoredBox(color: Colors.black),
            )
          else
            _SpotlightFallbackArt(reel: reel),
          if (showPlay)
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.34),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.42),
                  ),
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 42,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SpotlightMediaStage extends StatelessWidget {
  const _SpotlightMediaStage({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AspectRatio(
        aspectRatio: 9 / 16,
        child: ColoredBox(
          color: Colors.black,
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _AudioToggleButton extends StatelessWidget {
  const _AudioToggleButton({required this.isMuted, required this.onTap});

  final bool isMuted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: isMuted ? 'Unmute reel audio' : 'Mute reel audio',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.36),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
          ),
          child: Icon(
            isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
            color: Colors.white,
            size: 22,
          ),
        ),
      ),
    );
  }
}

class _SpotlightFallbackArt extends StatelessWidget {
  const _SpotlightFallbackArt({this.reel});

  final SpotlightReel? reel;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF111827), Color(0xFF0F766E), Color(0xFFEC4899)],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(36),
          child: Text(
            reel?.actorName.isNotEmpty == true
                ? '${reel!.actorName} reel'
                : 'Tierloom Reel',
            textAlign: TextAlign.center,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.headlineMedium.copyWith(
              color: Colors.white.withValues(alpha: 0.9),
              fontWeight: FontWeight.w800,
              letterSpacing: 0,
            ),
          ),
        ),
      ),
    );
  }
}

class _SpotlightActions extends StatelessWidget {
  const _SpotlightActions({
    required this.reel,
    required this.likeCount,
    required this.commentCount,
    required this.viewCount,
    required this.shareCount,
    required this.saveCount,
    required this.isLiked,
    required this.isSaved,
    required this.onLike,
    required this.onComments,
    required this.onShare,
    required this.onSave,
    required this.onProfile,
  });

  final SpotlightReel reel;
  final int likeCount;
  final int commentCount;
  final int viewCount;
  final int shareCount;
  final int saveCount;
  final bool isLiked;
  final bool isSaved;
  final VoidCallback onLike;
  final VoidCallback onComments;
  final VoidCallback onShare;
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
          icon: Icons.visibility_outlined,
          label: formatCount(viewCount),
          onTap: onProfile,
        ),
        _SpotlightActionButton(
          icon: Icons.send_outlined,
          label: formatCount(shareCount),
          onTap: onShare,
        ),
        _SpotlightActionButton(
          icon: isSaved
              ? Icons.bookmark_rounded
              : Icons.bookmark_border_rounded,
          label: formatCount(saveCount),
          active: isSaved,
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
    required this.reel,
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

  final SpotlightReel reel;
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
    final caption = reel.body.trim().isEmpty ? reel.title : reel.body.trim();
    final metadata = [
      ...reel.hashtags.map((tag) => '#$tag'),
      ...reel.brandMentions.map((mention) => '@$mention'),
      ...reel.campaignTags.map((tag) => '#$tag'),
    ].join(' ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            GestureDetector(
              onTap: onPreview,
              child: DiscoverAvatar(
                name: reel.actorName,
                imageUrl: reel.actorAvatarUrl,
                size: 38,
                colors: DiscoverColors.of(context),
                tone: DiscoverTone.cyan,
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
                              reel.actorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.titleMedium.copyWith(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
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
                        reel.mediaMeta.isEmpty
                            ? reel.actorRoleLabel
                            : reel.mediaMeta,
                        formatDuration(reel.durationMs),
                      ].where((item) => item.isNotEmpty).join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: Colors.white.withValues(alpha: 0.86),
                        fontSize: 12,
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
            fontSize: 14,
            height: 1.28,
            letterSpacing: 0,
            shadows: const [Shadow(color: Colors.black54, blurRadius: 7)],
          ),
        ),
        const SizedBox(height: 7),
        if (metadata.isNotEmpty) ...[
          Text(
            metadata,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelMedium.copyWith(
              color: Colors.white.withValues(alpha: 0.9),
              fontWeight: FontWeight.w800,
              letterSpacing: 0,
              shadows: const [Shadow(color: Colors.black54, blurRadius: 6)],
            ),
          ),
          const SizedBox(height: 7),
        ],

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
    return SizedBox(
      height: 26,
      child: OutlinedButton(
        onPressed: isPending ? null : onFollow,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white60,
          side: const BorderSide(color: Colors.white, width: 1.0),
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          textStyle: AppTextStyles.labelLarge.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
          ),
        ),
        child: Text(isFollowing ? 'Following' : 'Follow'),
      ),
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
  const _AudioTile({required this.reel});

  final SpotlightReel reel;

  @override
  Widget build(BuildContext context) {
    final imageUrl = reel.previewImageUrl ?? reel.actorAvatarUrl;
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
    required this.reel,
    required this.isFollowing,
    required this.canFollow,
    required this.onFollow,
    required this.onOpenProfile,
  });

  final SpotlightReel reel;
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
                name: reel.actorName,
                imageUrl: reel.actorAvatarUrl,
                size: 58,
                colors: colors,
                tone: DiscoverTone.cyan,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reel.actorName,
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
                        reel.actorRoleLabel,
                        reel.mediaMeta,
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
                value: formatCount(reel.counts.likes),
              ),
              _PreviewMetric(
                label: 'Comments',
                value: formatCount(reel.counts.comments),
              ),
              _PreviewMetric(
                label: 'Shares',
                value: formatCount(reel.counts.shares),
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
