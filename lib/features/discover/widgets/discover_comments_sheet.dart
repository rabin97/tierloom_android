import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../../auth/data/auth_session_store.dart';
import '../data/discover_api_service.dart';
import '../data/discover_models.dart';
import '../utils/discover_colors.dart';
import '../utils/discover_helpers.dart';
import 'discover_avatar.dart';

class DiscoverCommentsSheet extends StatefulWidget {
  const DiscoverCommentsSheet({
    super.key,
    required this.post,
    required this.repository,
    required this.onCommentCountChanged,
  });

  final DiscoverPost post;
  final DiscoverFeedRepository repository;
  final ValueChanged<int> onCommentCountChanged;

  @override
  State<DiscoverCommentsSheet> createState() => _DiscoverCommentsSheetState();
}

class _DiscoverCommentsSheetState extends State<DiscoverCommentsSheet> {
  static const _pageSize = 20;
  static const _replyPreviewCount = 2;

  final _composerController = TextEditingController();
  final _composerFocusNode = FocusNode();
  final Set<String> _pendingLikeIds = {};
  final Set<String> _loadingReplyIds = {};
  final Map<String, String?> _replyNextCursor = {};
  final Map<String, bool> _replyHasMore = {};

  List<DiscoverComment> _comments = const [];
  DiscoverCommentSort _sort = DiscoverCommentSort.top;
  String? _nextCursor;
  bool _hasMore = false;
  bool _isInitialLoading = true;
  bool _isLoadingMore = false;
  bool _isSending = false;
  String? _error;
  DiscoverComment? _replyTarget;

  @override
  void initState() {
    super.initState();
    _loadFirstPage();
  }

  @override
  void dispose() {
    _composerController.dispose();
    _composerFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadFirstPage() async {
    setState(() {
      _isInitialLoading = true;
      _error = null;
      _nextCursor = null;
      _hasMore = false;
      _replyNextCursor.clear();
      _replyHasMore.clear();
    });

    try {
      final page = await widget.repository.fetchComments(
        postId: widget.post.repostTargetId,
        limit: _pageSize,
        sort: _sort,
        replyPreview: _replyPreviewCount,
      );
      if (!mounted) return;
      setState(() {
        _comments = page.items;
        _nextCursor = page.nextCursor;
        _hasMore = page.hasMore;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = discoverErrorMessage(error));
    } finally {
      if (mounted) setState(() => _isInitialLoading = false);
    }
  }

  Future<void> _loadMoreComments() async {
    if (_isLoadingMore || !_hasMore || _nextCursor == null) return;

    setState(() => _isLoadingMore = true);
    try {
      final page = await widget.repository.fetchComments(
        postId: widget.post.repostTargetId,
        cursor: _nextCursor,
        limit: _pageSize,
        sort: _sort,
        replyPreview: _replyPreviewCount,
      );
      if (!mounted) return;
      setState(() {
        final seen = _comments.map((comment) => comment.id).toSet();
        _comments = [
          ..._comments,
          ...page.items.where((comment) => !seen.contains(comment.id)),
        ];
        _nextCursor = page.nextCursor;
        _hasMore = page.hasMore;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(discoverErrorMessage(error))));
    } finally {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _loadReplies(DiscoverComment parent) async {
    if (_loadingReplyIds.contains(parent.id)) return;

    setState(() => _loadingReplyIds.add(parent.id));
    try {
      final page = await widget.repository.fetchCommentReplies(
        parentId: parent.id,
        cursor: _replyNextCursor[parent.id],
      );
      if (!mounted) return;
      setState(() {
        _comments = _mergeReplies(_comments, parent.id, page.items);
        _replyNextCursor[parent.id] = page.nextCursor;
        _replyHasMore[parent.id] = page.hasMore;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(discoverErrorMessage(error))));
    } finally {
      if (mounted) {
        setState(() => _loadingReplyIds.remove(parent.id));
      }
    }
  }

  Future<void> _toggleLike(DiscoverComment comment) async {
    if (_pendingLikeIds.contains(comment.id) || comment.isDeleted) return;

    final previousLiked = comment.viewerHasLiked;
    final previousCount = comment.likeCount;
    final nextLiked = !previousLiked;
    final nextCount = (previousCount + (nextLiked ? 1 : -1)).clamp(0, 1 << 31);

    setState(() {
      _pendingLikeIds.add(comment.id);
      _comments = _updateComment(
        _comments,
        comment.id,
        (row) => row.copyWith(viewerHasLiked: nextLiked, likeCount: nextCount),
      );
    });

    try {
      final result = await widget.repository.toggleCommentLike(comment.id);
      if (!mounted) return;
      setState(() {
        _comments = _updateComment(
          _comments,
          comment.id,
          (row) => row.copyWith(
            viewerHasLiked: result.liked,
            likeCount: result.likeCount,
          ),
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _comments = _updateComment(
          _comments,
          comment.id,
          (row) => row.copyWith(
            viewerHasLiked: previousLiked,
            likeCount: previousCount,
          ),
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Comment like failed. Please try again.')),
      );
    } finally {
      if (mounted) {
        setState(() => _pendingLikeIds.remove(comment.id));
      }
    }
  }

  Future<void> _sendComment() async {
    final body = _composerController.text.trim();
    if (body.isEmpty || _isSending) return;

    final parentId = _replyTarget?.id;
    setState(() => _isSending = true);

    try {
      final created = await widget.repository.createComment(
        postId: widget.post.repostTargetId,
        body: body,
        parentId: parentId,
      );
      if (!mounted) return;
      setState(() {
        _composerController.clear();
        _replyTarget = null;
        _comments = parentId == null
            ? _prependTopLevel(_comments, created)
            : _appendReply(_comments, parentId, created);
      });
      widget.onCommentCountChanged(1);
      _composerFocusNode.unfocus();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(discoverErrorMessage(error))));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _changeSort(DiscoverCommentSort sort) {
    if (_sort == sort) return;
    setState(() {
      _sort = sort;
      _comments = const [];
    });
    _loadFirstPage();
  }

  @override
  Widget build(BuildContext context) {
    final colors = DiscoverColors.of(context);
    final viewInsets = MediaQuery.viewInsetsOf(context);

    return AnimatedPadding(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: Container(
        height: MediaQuery.sizeOf(context).height * 0.9,
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: Column(
          children: [
            _SheetHeader(
              colors: colors,
              sort: _sort,
              onSortChanged: _changeSort,
            ),
            Expanded(child: _buildBody(colors)),
            _CommentComposer(
              colors: colors,
              controller: _composerController,
              focusNode: _composerFocusNode,
              replyTarget: _replyTarget,
              isSending: _isSending,
              onCancelReply: () => setState(() => _replyTarget = null),
              onSend: _sendComment,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(DiscoverColors colors) {
    if (_isInitialLoading) {
      return Center(
        child: CircularProgressIndicator(strokeWidth: 2, color: colors.accent),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: colors.textSecondary,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _loadFirstPage,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    if (_comments.isEmpty) {
      return Center(
        child: Text(
          'No comments yet',
          style: AppTextStyles.titleMedium.copyWith(
            color: colors.textSecondary,
            letterSpacing: 0,
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
      itemCount: _comments.length + 1,
      itemBuilder: (context, index) {
        if (index == _comments.length) {
          if (!_hasMore) return const SizedBox(height: 8);
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: TextButton(
                onPressed: _isLoadingMore ? null : _loadMoreComments,
                child: Text(_isLoadingMore ? 'Loading...' : 'Load more'),
              ),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _CommentNode(
            comment: _comments[index],
            depth: 0,
            colors: colors,
            pendingLikeIds: _pendingLikeIds,
            loadingReplyIds: _loadingReplyIds,
            replyHasMore: _replyHasMore,
            onReply: (comment) {
              setState(() => _replyTarget = comment);
              _composerFocusNode.requestFocus();
            },
            onLike: _toggleLike,
            onLoadReplies: _loadReplies,
          ),
        );
      },
    );
  }

  List<DiscoverComment> _prependTopLevel(
    List<DiscoverComment> comments,
    DiscoverComment created,
  ) {
    final normalized = created.copyWith(replies: const []);
    return [
      normalized,
      ...comments.where((comment) => comment.id != normalized.id),
    ];
  }

  List<DiscoverComment> _appendReply(
    List<DiscoverComment> comments,
    String parentId,
    DiscoverComment created,
  ) {
    return _updateComment(comments, parentId, (parent) {
      final alreadyExists = parent.replies.any(
        (reply) => reply.id == created.id,
      );
      return parent.copyWith(
        replyCount: alreadyExists ? parent.replyCount : parent.replyCount + 1,
        replies: alreadyExists ? parent.replies : [...parent.replies, created],
      );
    });
  }

  List<DiscoverComment> _mergeReplies(
    List<DiscoverComment> comments,
    String parentId,
    List<DiscoverComment> replies,
  ) {
    return _updateComment(comments, parentId, (parent) {
      final seen = parent.replies.map((reply) => reply.id).toSet();
      return parent.copyWith(
        replies: [
          ...parent.replies,
          ...replies.where((reply) => !seen.contains(reply.id)),
        ],
      );
    });
  }

  List<DiscoverComment> _updateComment(
    List<DiscoverComment> comments,
    String id,
    DiscoverComment Function(DiscoverComment comment) update,
  ) {
    return comments
        .map((comment) {
          if (comment.id == id) return update(comment);
          final updatedReplies = _updateComment(comment.replies, id, update);
          if (identical(updatedReplies, comment.replies)) return comment;
          return comment.copyWith(replies: updatedReplies);
        })
        .toList(growable: false);
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({
    required this.colors,
    required this.sort,
    required this.onSortChanged,
  });

  final DiscoverColors colors;
  final DiscoverCommentSort sort;
  final ValueChanged<DiscoverCommentSort> onSortChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 12),
      child: Column(
        children: [
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: colors.border,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                'Comments',
                style: AppTextStyles.titleLarge.copyWith(
                  color: colors.textPrimary,
                  letterSpacing: 0,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                tooltip: 'Close comments',
                icon: Icon(Icons.close_rounded, color: colors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              children: [
                for (final option in DiscoverCommentSort.values)
                  ChoiceChip(
                    label: Text(option.label),
                    selected: sort == option,
                    onSelected: (_) => onSortChanged(option),
                    showCheckmark: false,
                    selectedColor: colors.accent.withValues(alpha: 0.14),
                    backgroundColor: colors.searchFill,
                    side: BorderSide(
                      color: sort == option ? colors.accent : colors.border,
                    ),
                    labelStyle: AppTextStyles.labelMedium.copyWith(
                      color: sort == option
                          ? colors.accent
                          : colors.textSecondary,
                      letterSpacing: 0,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentNode extends StatelessWidget {
  const _CommentNode({
    required this.comment,
    required this.depth,
    required this.colors,
    required this.pendingLikeIds,
    required this.loadingReplyIds,
    required this.replyHasMore,
    required this.onReply,
    required this.onLike,
    required this.onLoadReplies,
  });

  static const _displayDepthCap = 3;

  final DiscoverComment comment;
  final int depth;
  final DiscoverColors colors;
  final Set<String> pendingLikeIds;
  final Set<String> loadingReplyIds;
  final Map<String, bool> replyHasMore;
  final ValueChanged<DiscoverComment> onReply;
  final ValueChanged<DiscoverComment> onLike;
  final ValueChanged<DiscoverComment> onLoadReplies;

  @override
  Widget build(BuildContext context) {
    final canNestReplies = depth < _displayDepthCap;
    final renderedReplies = canNestReplies
        ? comment.replies
        : const <DiscoverComment>[];
    final hasMoreReplies =
        comment.replyCount > comment.replies.length ||
        (replyHasMore[comment.id] ?? false);
    final hasChildren = renderedReplies.isNotEmpty || hasMoreReplies;
    final isLikePending = pendingLikeIds.contains(comment.id);
    final isLoadingReplies = loadingReplyIds.contains(comment.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 36,
              child: Column(
                children: [
                  DiscoverAvatar(
                    name: comment.authorName,
                    imageUrl: comment.authorAvatarUrl,
                    size: 32,
                    colors: colors,
                    tone: DiscoverTone.cyan,
                  ),
                  if (hasChildren)
                    Container(
                      width: 1,
                      height: 24,
                      margin: const EdgeInsets.only(top: 4),
                      color: colors.border,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _CommentBody(
                comment: comment,
                colors: colors,
                isLikePending: isLikePending,
                onLike: () => onLike(comment),
                onReply: depth < _displayDepthCap
                    ? () => onReply(comment)
                    : null,
              ),
            ),
          ],
        ),
        for (var i = 0; i < renderedReplies.length; i++)
          _ReplyConnectorRow(
            colors: colors,
            continueBelow: i < renderedReplies.length - 1 || hasMoreReplies,
            child: _CommentNode(
              comment: renderedReplies[i],
              depth: depth + 1,
              colors: colors,
              pendingLikeIds: pendingLikeIds,
              loadingReplyIds: loadingReplyIds,
              replyHasMore: replyHasMore,
              onReply: onReply,
              onLike: onLike,
              onLoadReplies: onLoadReplies,
            ),
          ),
        if (hasMoreReplies)
          _ReplyConnectorRow(
            colors: colors,
            continueBelow: false,
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: isLoadingReplies || !canNestReplies
                    ? null
                    : () => onLoadReplies(comment),
                icon: isLoadingReplies
                    ? SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.accent,
                        ),
                      )
                    : const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                label: Text(
                  canNestReplies
                      ? _moreRepliesLabel(comment)
                      : 'Continue this thread',
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 0),
                  foregroundColor: colors.textSecondary,
                  textStyle: AppTextStyles.labelMedium.copyWith(
                    letterSpacing: 0,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  String _moreRepliesLabel(DiscoverComment comment) {
    final hidden = (comment.replyCount - comment.replies.length).clamp(0, 9999);
    if (hidden == 0) return 'Show more replies';
    return 'View $hidden more ${hidden == 1 ? 'reply' : 'replies'}';
  }
}

class _CommentBody extends StatelessWidget {
  const _CommentBody({
    required this.comment,
    required this.colors,
    required this.isLikePending,
    required this.onLike,
    required this.onReply,
  });

  final DiscoverComment comment;
  final DiscoverColors colors;
  final bool isLikePending;
  final VoidCallback onLike;
  final VoidCallback? onReply;

  @override
  Widget build(BuildContext context) {
    final likedColor = comment.viewerHasLiked
        ? colors.accent
        : colors.textSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 7,
                runSpacing: 3,
                children: [
                  Text(
                    comment.authorName,
                    style: AppTextStyles.titleSmall.copyWith(
                      color: colors.textPrimary,
                      letterSpacing: 0,
                    ),
                  ),
                  if (comment.authorRoleLabel.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.searchFill,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: colors.border),
                      ),
                      child: Text(
                        comment.authorRoleLabel,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: colors.textMuted,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Text(
              comment.createdAtLabel,
              style: AppTextStyles.bodySmall.copyWith(
                color: colors.textMuted,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          comment.isDeleted ? '[deleted]' : comment.body,
          style: AppTextStyles.bodyMedium.copyWith(
            color: comment.isDeleted ? colors.textMuted : colors.textSecondary,
            height: 1.45,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            InkWell(
              onTap: isLikePending ? null : onLike,
              borderRadius: BorderRadius.circular(999),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      comment.viewerHasLiked
                          ? Icons.thumb_up_alt_rounded
                          : Icons.thumb_up_alt_outlined,
                      color: likedColor,
                      size: 15,
                    ),
                    if (comment.likeCount > 0) ...[
                      const SizedBox(width: 4),
                      Text(
                        formatCount(comment.likeCount),
                        style: AppTextStyles.labelSmall.copyWith(
                          color: likedColor,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (onReply != null && !comment.isDeleted) ...[
              const SizedBox(width: 12),
              InkWell(
                onTap: onReply,
                borderRadius: BorderRadius.circular(999),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.reply_rounded,
                        color: colors.textSecondary,
                        size: 15,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Reply',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (comment.isEdited) ...[
              const SizedBox(width: 12),
              Text(
                'Edited',
                style: AppTextStyles.labelSmall.copyWith(
                  color: colors.textMuted,
                  letterSpacing: 0,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _ReplyConnectorRow extends StatelessWidget {
  const _ReplyConnectorRow({
    required this.colors,
    required this.continueBelow,
    required this.child,
  });

  final DiscoverColors colors;
  final bool continueBelow;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 46,
          child: CustomPaint(
            painter: _ReplyConnectorPainter(
              color: colors.border,
              continueBelow: continueBelow,
            ),
            child: const SizedBox(height: 42),
          ),
        ),
        Expanded(
          child: Padding(padding: const EdgeInsets.only(top: 4), child: child),
        ),
      ],
    );
  }
}

class _ReplyConnectorPainter extends CustomPainter {
  const _ReplyConnectorPainter({
    required this.color,
    required this.continueBelow,
  });

  final Color color;
  final bool continueBelow;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    const left = 18.0;
    final midY = size.height * 0.45;
    final path = Path()
      ..moveTo(left, 0)
      ..lineTo(left, midY - 8)
      ..quadraticBezierTo(left, midY, left + 8, midY)
      ..lineTo(size.width, midY);
    canvas.drawPath(path, paint);
    if (continueBelow) {
      canvas.drawLine(Offset(left, midY), Offset(left, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ReplyConnectorPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.continueBelow != continueBelow;
  }
}

class _CommentComposer extends StatelessWidget {
  const _CommentComposer({
    required this.colors,
    required this.controller,
    required this.focusNode,
    required this.replyTarget,
    required this.isSending,
    required this.onCancelReply,
    required this.onSend,
  });

  final DiscoverColors colors;
  final TextEditingController controller;
  final FocusNode focusNode;
  final DiscoverComment? replyTarget;
  final bool isSending;
  final VoidCallback onCancelReply;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final user = authSessionStore.user;
    final userName = user?.displayName.isNotEmpty == true
        ? user!.displayName
        : user?.username ?? 'You';

    return SafeArea(
      top: false,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.card,
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (replyTarget != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Replying to ${replyTarget!.authorName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.labelMedium.copyWith(
                            color: colors.textMuted,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: onCancelReply,
                        style: TextButton.styleFrom(
                          minimumSize: Size.zero,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: DiscoverAvatar(
                      name: userName,
                      imageUrl: user?.avatarUrl,
                      size: 34,
                      colors: colors,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      focusNode: focusNode,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 2000,
                      textInputAction: TextInputAction.newline,
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: replyTarget == null
                            ? 'Write a comment...'
                            : 'Write a reply...',
                        filled: true,
                        fillColor: colors.searchFill,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide(color: colors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide(color: colors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide(color: colors.accent),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: isSending ? null : onSend,
                    style: IconButton.styleFrom(
                      backgroundColor: colors.accent,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: colors.border,
                    ),
                    icon: isSending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_rounded, size: 18),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
