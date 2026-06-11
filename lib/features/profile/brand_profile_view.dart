import 'package:flutter/material.dart';

import '../discover/data/discover_models.dart';
import 'data/profile_models.dart';
import 'utils/profile_colors.dart';
import 'utils/profile_helpers.dart';
import 'widgets/profile_activity_card.dart';
import 'widgets/profile_shared_widgets.dart';

class BrandProfileView extends StatelessWidget {
  const BrandProfileView({
    super.key,
    required this.profileFuture,
    required this.activityFuture,
    required this.isOwner,
  });

  final Future<CreatorProfileDetails> profileFuture;
  final Future<DiscoverFeedPage> activityFuture;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CreatorProfileDetails>(
      future: profileFuture,
      builder: (context, snapshot) {
        final profile = snapshot.data;
        final isLoading = snapshot.connectionState == ConnectionState.waiting;

        if (snapshot.hasError && profile == null) {
          return const SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(0, 16, 0, 28),
            child: ProfileSurfaceCard(
              child: ProfileActivityStateMessage(
                icon: Icons.business_outlined,
                title: 'Brand profile unavailable',
                body: 'This brand profile could not be loaded right now.',
              ),
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(0, 16, 0, 28),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final useTwoColumns = constraints.maxWidth >= 840;
              final leftColumn = _BrandProfileSidebar(
                profile: profile,
                isLoading: isLoading,
                isOwner: isOwner,
              );
              final rightColumn = _BrandProfileFeedColumn(
                profile: profile,
                activityFuture: activityFuture,
                isOwner: isOwner,
              );

              return Column(
                children: [
                  _BrandProfileHero(profile: profile, isOwner: isOwner),
                  const SizedBox(height: 16),
                  if (useTwoColumns)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 360, child: leftColumn),
                        const SizedBox(width: 18),
                        Expanded(child: rightColumn),
                      ],
                    )
                  else ...[
                    leftColumn,
                    const SizedBox(height: 16),
                    rightColumn,
                  ],
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _BrandProfileHero extends StatelessWidget {
  const _BrandProfileHero({required this.profile, required this.isOwner});

  final CreatorProfileDetails? profile;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    final name = _brandName(profile);
    final tagline = _brandTagline(profile);
    final coverUrl = profile?.coverImageUrl?.trim() ?? '';
    final logoUrl = profile?.avatarUrl?.trim() ?? '';

    return ProfileSurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
                child: SizedBox(
                  height: 180,
                  width: double.infinity,
                  child: coverUrl.isEmpty
                      ? const _BrandCoverFallback()
                      : Image.network(
                          coverUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              const _BrandCoverFallback(),
                        ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(8),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.18),
                        Colors.black.withValues(alpha: 0.54),
                      ],
                    ),
                  ),
                ),
              ),
              if (isOwner)
                Positioned(
                  right: 14,
                  top: 14,
                  child: ProfilePillButton(
                    icon: Icons.image_outlined,
                    label: 'Edit Cover',
                    onTap: () => _showBrandEditorUnavailable(context),
                  ),
                ),
              Positioned(
                left: 24,
                bottom: -42,
                child: _BrandLogo(
                  imageUrl: logoUrl,
                  name: name,
                  size: 94,
                  borderColor: colors.avatarRing,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 56, 24, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: colors.text,
                                fontSize: 28,
                                height: 1.1,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          if (isOwner) ...[
                            const SizedBox(width: 8),
                            ProfileCircleIconButton(
                              icon: Icons.edit_outlined,
                              tooltip: 'Edit brand profile',
                              onTap: () => _showBrandEditorUnavailable(context),
                            ),
                          ],
                        ],
                      ),
                      if (tagline.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          tagline,
                          style: TextStyle(
                            color: colors.muted,
                            fontSize: 16,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const ProfilePillButton(
                  icon: Icons.ios_share_outlined,
                  label: 'Share',
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Divider(height: 1, color: colors.border),
          _BrandProfileTabs(colors: colors),
        ],
      ),
    );
  }
}

class _BrandProfileTabs extends StatelessWidget {
  const _BrandProfileTabs({required this.colors});

  final ProfileColors colors;

  @override
  Widget build(BuildContext context) {
    final tabs = const [
      _BrandTab(Icons.verified_outlined, 'Profile', true),
      _BrandTab(Icons.favorite_border_rounded, 'Followers', false),
      _BrandTab(Icons.business_center_outlined, 'Campaigns', false),
      _BrandTab(Icons.view_carousel_outlined, 'Gallery', false),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          for (final tab in tabs) ...[
            Icon(
              tab.icon,
              color: tab.active ? colors.text : colors.muted,
              size: 18,
            ),
            const SizedBox(width: 7),
            Text(
              tab.label,
              style: TextStyle(
                color: tab.active ? colors.text : colors.muted,
                fontSize: 14,
                fontWeight: tab.active ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
            const SizedBox(width: 22),
          ],
        ],
      ),
    );
  }
}

class _BrandTab {
  const _BrandTab(this.icon, this.label, this.active);

  final IconData icon;
  final String label;
  final bool active;
}

class _BrandProfileSidebar extends StatelessWidget {
  const _BrandProfileSidebar({
    required this.profile,
    required this.isLoading,
    required this.isOwner,
  });

  final CreatorProfileDetails? profile;
  final bool isLoading;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _BrandStatsCard(profile: profile, isLoading: isLoading),
        const SizedBox(height: 16),
        _BrandAboutCard(profile: profile, isOwner: isOwner),
        const SizedBox(height: 16),
        _BrandSignalsCard(profile: profile, isOwner: isOwner),
        const SizedBox(height: 16),
        _BrandSocialCard(profile: profile, isOwner: isOwner),
      ],
    );
  }
}

class _BrandStatsCard extends StatelessWidget {
  const _BrandStatsCard({required this.profile, required this.isLoading});

  final CreatorProfileDetails? profile;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    final followers = _formatCompact(profile?.totalFollowers ?? 0);
    final campaigns = _formatCompact(profile?.completedCampaigns ?? 0);

    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: _BrandStatTile(
              icon: Icons.group_outlined,
              value: isLoading ? '--' : followers,
              label: 'Followers',
            ),
          ),
          Container(width: 1, height: 82, color: colors.border),
          Expanded(
            child: _BrandStatTile(
              icon: Icons.business_center_outlined,
              value: isLoading ? '--' : campaigns,
              label: 'Campaigns',
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandStatTile extends StatelessWidget {
  const _BrandStatTile({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: colors.chip,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: colors.muted, size: 20),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: colors.text,
                  fontSize: 24,
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              Text(label, style: TextStyle(color: colors.muted, fontSize: 14)),
            ],
          ),
        ],
      ),
    );
  }
}

class _BrandAboutCard extends StatelessWidget {
  const _BrandAboutCard({required this.profile, required this.isOwner});

  final CreatorProfileDetails? profile;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    final about = _brandAbout(profile);
    final location = _brandLocation(profile);
    final employees = profile?.employeeCountLabel?.trim() ?? '';
    final founded = profile?.foundedYear?.trim() ?? '';
    final website = profile?.websiteUrl?.trim() ?? '';

    return ProfileSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BrandSectionHeader(title: 'About', showEdit: isOwner),
          const SizedBox(height: 18),
          Text(
            about.isEmpty
                ? 'Add a clear brand story, audience, and collaboration focus.'
                : about,
            style: TextStyle(color: colors.muted, fontSize: 15, height: 1.62),
          ),
          const SizedBox(height: 22),
          if (location.isNotEmpty)
            _BrandMetaRow(icon: Icons.location_on_outlined, text: location),
          if (employees.isNotEmpty)
            _BrandMetaRow(icon: Icons.storefront_outlined, text: employees),
          if (founded.isNotEmpty)
            _BrandMetaRow(
              icon: Icons.calendar_month_outlined,
              text: 'Founded in $founded',
            ),
          if (website.isNotEmpty)
            _BrandMetaRow(icon: Icons.public_outlined, text: website),
        ],
      ),
    );
  }
}

class _BrandSignalsCard extends StatelessWidget {
  const _BrandSignalsCard({required this.profile, required this.isOwner});

  final CreatorProfileDetails? profile;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    final signals = _brandSignals(profile);

    return ProfileSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BrandSectionHeader(title: 'Match signals', showEdit: isOwner),
          const SizedBox(height: 20),
          Row(
            children: [
              Icon(Icons.adjust_rounded, color: colors.muted, size: 16),
              const SizedBox(width: 8),
              Text(
                'NICHE',
                style: TextStyle(
                  color: colors.muted,
                  fontSize: 13,
                  letterSpacing: 2.2,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (signals.isEmpty)
            ProfileSmallState(
              message: 'No creator match signals published yet.',
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: signals
                  .map((signal) => ProfileOutlinedChip(label: signal))
                  .toList(),
            ),
        ],
      ),
    );
  }
}

class _BrandSocialCard extends StatelessWidget {
  const _BrandSocialCard({required this.profile, required this.isOwner});

  final CreatorProfileDetails? profile;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    return ProfileSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BrandSectionHeader(title: 'Social', showEdit: isOwner),
          const SizedBox(height: 18),
          const ProfileSmallState(message: 'No social links published yet.'),
        ],
      ),
    );
  }
}

class _BrandSectionHeader extends StatelessWidget {
  const _BrandSectionHeader({required this.title, this.showEdit = false});

  final String title;
  final bool showEdit;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: colors.text,
              fontSize: 21,
              height: 1.15,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        if (showEdit)
          ProfileCircleIconButton(
            icon: Icons.edit_outlined,
            tooltip: 'Edit $title',
            onTap: () => _showBrandEditorUnavailable(context),
          ),
      ],
    );
  }
}

class _BrandMetaRow extends StatelessWidget {
  const _BrandMetaRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: colors.muted, size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: colors.muted,
                fontSize: 14,
                height: 1.35,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandProfileFeedColumn extends StatelessWidget {
  const _BrandProfileFeedColumn({
    required this.profile,
    required this.activityFuture,
    required this.isOwner,
  });

  final CreatorProfileDetails? profile;
  final Future<DiscoverFeedPage> activityFuture;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (isOwner) ...[
          _BrandComposerCard(profile: profile),
          const SizedBox(height: 16),
        ],
        _BrandActivityFeed(profile: profile, activityFuture: activityFuture),
      ],
    );
  }
}

class _BrandComposerCard extends StatelessWidget {
  const _BrandComposerCard({required this.profile});

  final CreatorProfileDetails? profile;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    final name = _brandName(profile);
    final logoUrl = profile?.avatarUrl?.trim() ?? '';

    return ProfileSurfaceCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      child: Column(
        children: [
          Row(
            children: [
              _BrandLogo(
                imageUrl: logoUrl,
                name: name,
                size: 42,
                borderColor: colors.border,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  height: 44,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: colors.chip,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: colors.chipBorder),
                  ),
                  child: Text(
                    'Start a post...',
                    style: TextStyle(color: colors.faint, fontSize: 15),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: 15),
                decoration: BoxDecoration(
                  color: colors.blue,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.add_rounded, color: Colors.white, size: 18),
                    SizedBox(width: 5),
                    Text(
                      'Post',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: colors.border, height: 1),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              _BrandComposerChip(icon: Icons.image_outlined, label: 'Photo'),
              _BrandComposerChip(icon: Icons.videocam_outlined, label: 'Video'),
              _BrandComposerChip(
                icon: Icons.attach_file_rounded,
                label: 'Document',
              ),
              _BrandComposerChip(
                icon: Icons.campaign_outlined,
                label: 'Announcement',
              ),
              _BrandComposerChip(icon: Icons.auto_awesome, label: 'UGC'),
            ],
          ),
        ],
      ),
    );
  }
}

class _BrandComposerChip extends StatelessWidget {
  const _BrandComposerChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colors.chip.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.chipBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: colors.muted, size: 16),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: colors.muted,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandActivityFeed extends StatelessWidget {
  const _BrandActivityFeed({
    required this.profile,
    required this.activityFuture,
  });

  final CreatorProfileDetails? profile;
  final Future<DiscoverFeedPage> activityFuture;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DiscoverFeedPage>(
      future: activityFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const ProfileActivitySkeletonGrid();
        }

        if (snapshot.hasError) {
          return const ProfileSurfaceCard(
            child: ProfileActivityStateMessage(
              icon: Icons.wifi_off_rounded,
              title: 'Brand activity could not load',
              body: 'Try loading recent brand posts again in a moment.',
            ),
          );
        }

        final posts = snapshot.data?.posts ?? const <DiscoverPost>[];
        if (posts.isEmpty) {
          return const ProfileSurfaceCard(
            child: ProfileActivityStateMessage(
              icon: Icons.campaign_outlined,
              title: 'No brand posts yet',
              body:
                  'Announcements, launch updates, and campaign posts will appear here.',
            ),
          );
        }

        return Column(
          children: posts
              .take(4)
              .map(
                (post) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _BrandPostCard(profile: profile, post: post),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _BrandPostCard extends StatelessWidget {
  const _BrandPostCard({required this.profile, required this.post});

  final CreatorProfileDetails? profile;
  final DiscoverPost post;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    final name = _brandName(profile).isEmpty
        ? post.actorName
        : _brandName(profile);
    final logoUrl = profile?.avatarUrl?.trim().isNotEmpty == true
        ? profile!.avatarUrl!.trim()
        : post.actorAvatarUrl;
    final body = profileActivityBody(post);

    return ProfileSurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _BrandLogo(
                  imageUrl: logoUrl ?? '',
                  name: name,
                  size: 46,
                  borderColor: colors.border,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.text,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.business_center_outlined,
                            color: colors.muted,
                            size: 14,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Brand',
                            style: TextStyle(
                              color: colors.muted,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(Icons.more_horiz_rounded, color: colors.muted),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  post.title,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 17,
                    height: 1.28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (body.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    body,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.muted,
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(
            height: 260,
            width: double.infinity,
            child: ProfileActivityPostMedia(post: post),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
            child: ProfileOutlinedChip(label: post.formatLabel),
          ),
          Divider(color: colors.border, height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: const [
                _BrandPostAction(icon: Icons.thumb_up_outlined, label: 'Like'),
                _BrandPostAction(
                  icon: Icons.chat_bubble_outline,
                  label: 'Comment',
                ),
                _BrandPostAction(icon: Icons.repeat, label: 'Repost'),
                _BrandPostAction(icon: Icons.send_outlined, label: 'Share'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandPostAction extends StatelessWidget {
  const _BrandPostAction({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: colors.muted, size: 18),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: colors.muted,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _BrandLogo extends StatelessWidget {
  const _BrandLogo({
    required this.imageUrl,
    required this.name,
    required this.size,
    required this.borderColor,
  });

  final String imageUrl;
  final String name;
  final double size;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final initials = _initials(name);
    final cleanImageUrl = imageUrl.trim();
    final hasImage = cleanImageUrl.isNotEmpty;

    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: borderColor, width: size > 60 ? 4 : 1),
        ),
        child: Padding(
          padding: EdgeInsets.all(size > 60 ? 4 : 1),
          child: ClipOval(
            child: hasImage
                ? Image.network(
                    cleanImageUrl,
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        _BrandLogoFallback(initials: initials, size: size),
                  )
                : _BrandLogoFallback(initials: initials, size: size),
          ),
        ),
      ),
    );
  }
}

class _BrandLogoFallback extends StatelessWidget {
  const _BrandLogoFallback({required this.initials, required this.size});

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return ColoredBox(
      color: colors.card,
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            color: colors.text,
            fontSize: size * 0.24,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _BrandCoverFallback extends StatelessWidget {
  const _BrandCoverFallback();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF182235), Color(0xFF0B1724), Color(0xFF152D38)],
        ),
      ),
      child: Align(
        alignment: Alignment.center,
        child: Icon(
          Icons.storefront_outlined,
          color: Color(0x99FFFFFF),
          size: 54,
        ),
      ),
    );
  }
}

String _brandName(CreatorProfileDetails? profile) {
  final name = profile?.displayName?.trim() ?? '';
  if (name.isNotEmpty) return name;
  final username = profile?.username?.trim() ?? '';
  if (username.isNotEmpty) return username;
  return 'Brand profile';
}

String _brandTagline(CreatorProfileDetails? profile) {
  final headline = profile?.headline?.trim() ?? '';
  if (headline.isNotEmpty) return headline;
  final tagline = profile?.tagline?.trim() ?? '';
  if (tagline.isNotEmpty) return tagline;
  return '';
}

String _brandAbout(CreatorProfileDetails? profile) {
  final bio = profile?.bio?.trim() ?? '';
  if (bio.isNotEmpty) return bio;
  return '';
}

String _brandLocation(CreatorProfileDetails? profile) {
  return [
    profile?.city,
    profile?.state,
    profile?.country,
  ].whereType<String>().where((item) => item.trim().isNotEmpty).join(', ');
}

void _showBrandEditorUnavailable(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Brand editor'),
      content: const Text(
        'Brand profile editing is not available in the mobile app yet.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

List<String> _brandSignals(CreatorProfileDetails? profile) {
  final values = [
    ...?profile?.niches,
    ...?profile?.contentTypes,
    ...?profile?.skills,
  ];
  final seen = <String>{};
  return values
      .map(profileCompactFormatLabel)
      .where((item) => item.isNotEmpty)
      .where((item) => seen.add(item.toLowerCase()))
      .take(10)
      .toList(growable: false);
}

String _formatCompact(num value) {
  final number = value.abs();
  if (number >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
  if (number >= 1000) return '${(value / 1000).toStringAsFixed(1)}K';
  return value.truncate().toString();
}

String _initials(String value) {
  final parts = value
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'B';
  if (parts.length == 1) {
    final word = parts.first;
    return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}
