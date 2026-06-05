import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../data/discover_models.dart';
import '../utils/discover_colors.dart';
import '../utils/discover_helpers.dart';
import '../utils/tiptap_renderer.dart';
import 'discover_avatar.dart';

class DiscoverPostCard extends StatefulWidget {
  const DiscoverPostCard({
    super.key,
    required this.post,
    required this.isFollowing,
    required this.isFollowPending,
    required this.canFollow,
    required this.onToggleFollow,
    required this.isLiked,
    required this.likeCount,
    required this.isLikePending,
    required this.onToggleLike,
    required this.isReposted,
    required this.repostCount,
    required this.commentCount,
    required this.isRepostPending,
    required this.canRepost,
    required this.canManage,
    required this.isDeleting,
    required this.onRepost,
    required this.onOpenComments,
    required this.onOpenProfile,
    required this.onOpenPostOptions,
    required this.onShare,
  });

  final DiscoverPost post;
  final bool isFollowing;
  final bool isFollowPending;
  final bool canFollow;
  final VoidCallback onToggleFollow;
  final bool isLiked;
  final int likeCount;
  final bool isLikePending;
  final VoidCallback onToggleLike;
  final bool isReposted;
  final int repostCount;
  final int commentCount;
  final bool isRepostPending;
  final bool canRepost;
  final bool canManage;
  final bool isDeleting;
  final VoidCallback onRepost;
  final VoidCallback onOpenComments;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenPostOptions;
  final VoidCallback onShare;

  @override
  State<DiscoverPostCard> createState() => _DiscoverPostCardState();
}

class _DiscoverPostCardState extends State<DiscoverPostCard> {
  bool _bodyExpanded = false;

  @override
  Widget build(BuildContext context) {
    final colors = DiscoverColors.of(context);
    final post = widget.post;

    return DecoratedBox(
      decoration: BoxDecoration(color: colors.card),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PostHeader(
              post: post,
              colors: colors,
              isFollowing: widget.isFollowing,
              isFollowPending: widget.isFollowPending,
              canFollow: widget.canFollow,
              onToggleFollow: widget.onToggleFollow,
              canManage: widget.canManage,
              isDeleting: widget.isDeleting,
              onOpenProfile: widget.onOpenProfile,
              onOpenPostOptions: widget.onOpenPostOptions,
              onShare: widget.onShare,
            ),
            const SizedBox(height: 10),
            if (post.title.isNotEmpty) ...[
              Text(
                post.title,
                style: AppTextStyles.titleLarge.copyWith(
                  color: colors.textPrimary,
                  fontSize: 16,
                  height: 1.3,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 8),
            ],
            _TiptapPreview(
              content: post.bodyJson,
              fallbackText: post.body,
              expanded: _bodyExpanded,
              colors: colors,
            ),
            if (!_bodyExpanded && post.shouldClampBody)
              TextButton(
                onPressed: () => setState(() => _bodyExpanded = true),
                style: TextButton.styleFrom(
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.only(top: 2),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: colors.textMuted,
                  textStyle: AppTextStyles.bodyLarge.copyWith(letterSpacing: 0),
                ),
                child: const Text('...more'),
              ),
            const SizedBox(height: 12),
            _PostMedia(post: post, colors: colors),
            const SizedBox(height: 10),
            _FormatChip(label: post.formatLabel, tone: post.tone),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _EngagementPill(
                  icon: Icons.thumb_up_rounded,
                  label: formatCount(widget.likeCount),
                  colors: colors,
                ),
                if (widget.repostCount > 0)
                  _EngagementText(
                    label: '${formatCount(widget.repostCount)} reposts',
                    colors: colors,
                  ),
                if (widget.commentCount > 0)
                  _EngagementText(
                    label: '${formatCount(widget.commentCount)} comments',
                    colors: colors,
                  ),
              ],
            ),
            const SizedBox(height: 7),
            Divider(height: 1, color: colors.border),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(
                children: [
                  _PostAction(
                    label: 'Like',
                    icon: widget.isLiked
                        ? Icons.thumb_up_alt_rounded
                        : Icons.thumb_up_alt_outlined,
                    active: widget.isLiked,
                    disabled: widget.isLikePending,
                    colors: colors,
                    onTap: widget.onToggleLike,
                  ),
                  _PostAction(
                    label: 'Comment',
                    icon: Icons.mode_comment_outlined,
                    colors: colors,
                    onTap: widget.onOpenComments,
                  ),
                  _PostAction(
                    label: 'Repost',
                    icon: Icons.repeat_rounded,
                    active: widget.isReposted,
                    disabled: widget.isRepostPending || !widget.canRepost,
                    colors: colors,
                    onTap: widget.onRepost,
                  ),
                  _PostAction(
                    label: 'Send',
                    icon: Icons.send_outlined,
                    colors: colors,
                    onTap: widget.onShare,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Private sub-widgets (implementation details of DiscoverPostCard)
// ─────────────────────────────────────────────────────────────────────────────

class _PostHeader extends StatelessWidget {
  const _PostHeader({
    required this.post,
    required this.colors,
    required this.isFollowing,
    required this.isFollowPending,
    required this.canFollow,
    required this.onToggleFollow,
    required this.canManage,
    required this.isDeleting,
    required this.onOpenProfile,
    required this.onOpenPostOptions,
    required this.onShare,
  });

  final DiscoverPost post;
  final DiscoverColors colors;
  final bool isFollowing;
  final bool isFollowPending;
  final bool canFollow;
  final VoidCallback onToggleFollow;
  final bool canManage;
  final bool isDeleting;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenPostOptions;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onOpenProfile,
          customBorder: const CircleBorder(),
          child: DiscoverAvatar(
            name: post.actorName,
            imageUrl: post.actorAvatarUrl,
            size: 44,
            colors: colors,
            tone: post.tone,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: InkWell(
            onTap: onOpenProfile,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    post.actorName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: colors.textPrimary,
                      fontSize: 15.5,
                      height: 1.18,
                      letterSpacing: 0,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(
                        roleIcon(post.role),
                        color: colors.textSecondary,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          post.actorRoleLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyLarge.copyWith(
                            color: colors.textSecondary,
                            fontSize: 13.5,
                            height: 1.2,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        post.timestampLabel,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: colors.textMuted,
                          fontSize: 12.5,
                          height: 1.2,
                          letterSpacing: 0,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Text(
                          '•',
                          style: TextStyle(color: colors.textMuted),
                        ),
                      ),
                      Icon(
                        Icons.public_rounded,
                        color: colors.textMuted,
                        size: 13,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        if (canFollow && !isFollowing)
          TextButton.icon(
            onPressed: isFollowPending ? null : onToggleFollow,
            icon: isFollowPending
                ? SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colors.accent,
                    ),
                  )
                : const Icon(Icons.add_rounded, size: 18),
            label: const Text('Follow'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.secondary,
              minimumSize: const Size(0, 34),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: AppTextStyles.titleSmall.copyWith(
                fontSize: 14,
                letterSpacing: 0,
              ),
            ),
          ),
        IconButton(
          onPressed: isDeleting
              ? null
              : canManage
              ? onOpenPostOptions
              : onShare,
          tooltip: canManage ? 'Post options' : 'Share post',
          constraints: const BoxConstraints.tightFor(width: 34, height: 34),
          padding: EdgeInsets.zero,
          icon: isDeleting
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colors.accent,
                  ),
                )
              : Icon(Icons.more_horiz_rounded, color: colors.textSecondary),
        ),
      ],
    );
  }
}

class _TiptapPreview extends StatelessWidget {
  const _TiptapPreview({
    required this.content,
    required this.fallbackText,
    required this.expanded,
    required this.colors,
  });

  final Map<String, Object?>? content;
  final String fallbackText;
  final bool expanded;
  final DiscoverColors colors;

  @override
  Widget build(BuildContext context) {
    final baseStyle = AppTextStyles.bodyLarge.copyWith(
      color: colors.textSecondary,
      fontSize: 15.5,
      height: 1.38,
      letterSpacing: 0,
    );

    return RichText(
      maxLines: expanded ? null : 4,
      overflow: expanded ? TextOverflow.visible : TextOverflow.fade,
      text: TextSpan(
        style: baseStyle,
        children: tiptapSpans(content, fallbackText, baseStyle, colors),
      ),
    );
  }
}

class _PostMedia extends StatelessWidget {
  const _PostMedia({required this.post, required this.colors});

  final DiscoverPost post;
  final DiscoverColors colors;

  @override
  Widget build(BuildContext context) {
    final aspectRatio = parseAspectRatio(post.mediaAspectRatio);

    switch (post.mediaKind) {
      case DiscoverMediaKind.photo:
        if (post.mediaUrl == null) return const SizedBox.shrink();
        return _MediaFrame(
          aspectRatio: aspectRatio ?? 1,
          colors: colors,
          child: Image.network(
            post.mediaUrl!,
            fit: BoxFit.contain,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colors.accent,
                ),
              );
            },
            errorBuilder: (_, _, _) => _MediaError(colors: colors),
          ),
        );
      case DiscoverMediaKind.video:
        return _MediaFrame(
          aspectRatio: aspectRatio ?? 9 / 16,
          colors: colors,
          darkCanvas: true,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (post.previewImageUrl != null)
                Image.network(post.previewImageUrl!, fit: BoxFit.contain),
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.58),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 42,
                  ),
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                bottom: 12,
                child: Text(
                  post.mediaTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelLarge.copyWith(
                    color: Colors.white,
                    letterSpacing: 0,
                  ),
                ),
              ),
            ],
          ),
        );
      case DiscoverMediaKind.document:
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.mediaFill,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 54,
                decoration: BoxDecoration(
                  color: const Color(0xFFE11D48),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.picture_as_pdf_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.mediaTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleSmall.copyWith(
                        color: colors.textPrimary,
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      post.mediaMeta.isEmpty ? 'PDF document' : post.mediaMeta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: colors.textMuted,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      case DiscoverMediaKind.text:
      case DiscoverMediaKind.announcement:
      case DiscoverMediaKind.research:
        return const SizedBox.shrink();
    }
  }
}

class _MediaFrame extends StatelessWidget {
  const _MediaFrame({
    required this.aspectRatio,
    required this.colors,
    required this.child,
    this.darkCanvas = false,
  });

  final double aspectRatio;
  final DiscoverColors colors;
  final Widget child;
  final bool darkCanvas;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: darkCanvas ? const Color(0xFF020617) : colors.mediaFill,
              border: Border.all(color: colors.border),
            ),
            child: AspectRatio(aspectRatio: aspectRatio, child: child),
          ),
        ),
      ),
    );
  }
}

class _MediaError extends StatelessWidget {
  const _MediaError({required this.colors});

  final DiscoverColors colors;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.broken_image_outlined, color: colors.textMuted),
          const SizedBox(height: 8),
          Text(
            'Media unavailable',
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

class _FormatChip extends StatelessWidget {
  const _FormatChip({required this.label, required this.tone});

  final String label;
  final DiscoverTone tone;

  @override
  Widget build(BuildContext context) {
    final style = toneChipStyle(tone);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: style.border),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelLarge.copyWith(
          color: style.foreground,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

class _EngagementPill extends StatelessWidget {
  const _EngagementPill({
    required this.icon,
    required this.label,
    required this.colors,
  });

  final IconData icon;
  final String label;
  final DiscoverColors colors;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: const BoxDecoration(
            color: Color(0xFF0EA5E9),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white, size: 12),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.bodySmall.copyWith(
            color: colors.textMuted,
            letterSpacing: 0,
          ),
        ),
      ],
    );
  }
}

class _EngagementText extends StatelessWidget {
  const _EngagementText({required this.label, required this.colors});

  final String label;
  final DiscoverColors colors;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyles.bodySmall.copyWith(
        color: colors.textMuted,
        letterSpacing: 0,
      ),
    );
  }
}

class _PostAction extends StatelessWidget {
  const _PostAction({
    required this.label,
    required this.icon,
    required this.colors,
    required this.onTap,
    this.active = false,
    this.disabled = false,
  });

  final String label;
  final IconData icon;
  final DiscoverColors colors;
  final VoidCallback onTap;
  final bool active;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final foreground = disabled
        ? colors.textMuted.withValues(alpha: 0.56)
        : active
        ? colors.accent
        : colors.textSecondary;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: disabled ? null : onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: foreground, size: 20),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: foreground,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
