import 'package:flutter/material.dart';

import '../../discover/data/discover_models.dart';
import '../utils/profile_colors.dart';
import '../utils/profile_helpers.dart';
import 'profile_shared_widgets.dart';

// ── Activity card ─────────────────────────────────────────────────────────────

class ProfileActivityCard extends StatelessWidget {
  const ProfileActivityCard({
    super.key,
    required this.displayName,
    required this.activityFuture,
    this.isOwner = true,
  });

  final String displayName;
  final Future<DiscoverFeedPage> activityFuture;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return ProfileSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ProfileSectionTitle(
                  title: 'Activity',
                  subtitle: 'Recent Discover posts from $displayName.',
                ),
              ),
              if (isOwner) const ProfileLightButton(label: 'Post update'),
            ],
          ),
          const SizedBox(height: 24),
          FutureBuilder<DiscoverFeedPage>(
            future: activityFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const ProfileActivitySkeletonGrid();
              }

              if (snapshot.hasError) {
                return const ProfileActivityStateMessage(
                  icon: Icons.wifi_off_rounded,
                  title: 'Activity could not load right now.',
                  body: 'Pull recent Discover posts again in a moment.',
                );
              }

              final posts = (snapshot.data?.posts ?? const []).take(1).toList();
              if (posts.isEmpty) {
                return const ProfileActivityStateMessage(
                  icon: Icons.rss_feed_rounded,
                  title: 'No recent activity yet',
                  body: 'New Discover posts will appear here.',
                );
              }

              return LayoutBuilder(
                builder: (context, constraints) {
                  final cardWidth = constraints.maxWidth < 680
                      ? constraints.maxWidth
                      : (constraints.maxWidth - 36) / 3;
                  return Wrap(
                    spacing: 18,
                    runSpacing: 18,
                    children: posts
                        .map(
                          (post) => SizedBox(
                            width: cardWidth,
                            child: ProfileActivityPostCard(post: post),
                          ),
                        )
                        .toList(),
                  );
                },
              );
            },
          ),
          const SizedBox(height: 26),
          Divider(color: colors.border),
          const SizedBox(height: 18),
          Center(
            child: Text(
              'View all posts  ↗',
              style: TextStyle(color: colors.text, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Skeleton grid ─────────────────────────────────────────────────────────────

class ProfileActivitySkeletonGrid extends StatelessWidget {
  const ProfileActivitySkeletonGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth < 680
            ? constraints.maxWidth
            : (constraints.maxWidth - 36) / 3;
        return Wrap(
          spacing: 18,
          runSpacing: 18,
          children: List.generate(
            3,
            (_) => SizedBox(
              width: cardWidth,
              height: 298,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.cardDeep,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: colors.chipBorder),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ── Post card ─────────────────────────────────────────────────────────────────

class ProfileActivityPostCard extends StatelessWidget {
  const ProfileActivityPostCard({super.key, required this.post});

  final DiscoverPost post;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    final body = profileActivityBody(post);

    return Container(
      decoration: BoxDecoration(
        color: colors.cardDeep,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.chipBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 178,
            width: double.infinity,
            child: ProfileActivityPostMedia(post: post),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${profileCompactFormatLabel(post.formatLabel)}  •  ${post.timestampLabel.toUpperCase()}',
                  style: TextStyle(
                    color: colors.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2.2,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  post.title.isEmpty ? 'Creator post' : post.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.muted,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _PostMetric(
                      icon: Icons.favorite_border,
                      value: profileFormatActivityCount(post.engagement.likes),
                    ),
                    const SizedBox(width: 10),
                    _PostMetric(
                      icon: Icons.chat_bubble_outline,
                      value: profileFormatActivityCount(
                        post.engagement.comments,
                      ),
                    ),
                    const SizedBox(width: 10),
                    _PostMetric(
                      icon: Icons.repeat,
                      value: profileFormatActivityCount(
                        post.engagement.reposts,
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.north_east, color: colors.muted, size: 16),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Post media ────────────────────────────────────────────────────────────────

class ProfileActivityPostMedia extends StatelessWidget {
  const ProfileActivityPostMedia({super.key, required this.post});

  final DiscoverPost post;

  @override
  Widget build(BuildContext context) {
    final previewUrl = post.previewImageUrl ?? post.mediaUrl;
    if (previewUrl != null && previewUrl.isNotEmpty) {
      return Image.network(
        previewUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const ProfilePostArtwork(),
      );
    }
    return const ProfilePostArtwork();
  }
}

// ── Post artwork fallback ─────────────────────────────────────────────────────

class ProfilePostArtwork extends StatelessWidget {
  const ProfilePostArtwork({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF22105B), Color(0xFF0D1630), Color(0xFF061827)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: 20,
            top: 24,
            child: Container(
              width: 80,
              height: 132,
              decoration: BoxDecoration(
                color: const Color(0xFF0E1224),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF5242CF)),
              ),
            ),
          ),
          Positioned(
            left: 16,
            bottom: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _artLine(130, 8),
                const SizedBox(height: 8),
                _artLine(96, 8),
                const SizedBox(height: 8),
                _artLine(70, 8),
              ],
            ),
          ),
          const Positioned(
            right: 24,
            bottom: 24,
            child: Icon(Icons.chat_bubble, color: Color(0xFF7C5CFF), size: 30),
          ),
        ],
      ),
    );
  }

  static Widget _artLine(double width, double height) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.24),
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}

// ── Post metric (private) ─────────────────────────────────────────────────────

class _PostMetric extends StatelessWidget {
  const _PostMetric({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: colors.muted, size: 15),
        const SizedBox(width: 3),
        Text(value, style: TextStyle(color: colors.muted)),
      ],
    );
  }
}
