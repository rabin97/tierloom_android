import 'package:flutter/material.dart';

import '../data/profile_models.dart';
import '../utils/profile_colors.dart';
import 'profile_shared_widgets.dart';

// ── Hero card ─────────────────────────────────────────────────────────────────

class ProfileHeroCard extends StatelessWidget {
  const ProfileHeroCard({
    super.key,
    required this.data,
    this.isLoading = false,
    this.isOwner = true,
    this.onEditProfile,
  });

  final ProfileHeroData data;
  final bool isLoading;
  final bool isOwner;
  final VoidCallback? onEditProfile;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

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
                  height: 192,
                  width: double.infinity,
                  child: data.coverUrl.isEmpty
                      ? const ProfileCoverFallback()
                      : Image.network(
                          data.coverUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              const ProfileCoverFallback(),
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
                    onTap: onEditProfile,
                  ),
                ),
              Positioned(
                left: 32,
                bottom: -56,
                child: Container(
                  width: 118,
                  height: 118,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.avatarRing, width: 4),
                  ),
                  child: ClipOval(
                    child: data.avatarUrl.isEmpty
                        ? const ProfileAvatarFallback()
                        : Image.network(
                            data.avatarUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const ProfileAvatarFallback(),
                          ),
                  ),
                ),
              ),
              Positioned(
                right: 32,
                bottom: -22,
                child: ProfileTierBadge(tier: data.tier),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 74, 32, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: ProfileHeroIdentityText(data: data)),
                Column(
                  children: [
                    const ProfilePillButton(
                      icon: Icons.ios_share_outlined,
                      label: 'Share',
                    ),
                    if (isOwner) ...[
                      const SizedBox(height: 14),
                      ProfileCircleIconButton(
                        icon: Icons.edit_outlined,
                        tooltip: 'Edit profile',
                        onTap: onEditProfile,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Divider(height: 1, color: colors.strongDivider),
          if (isLoading)
            LinearProgressIndicator(
              minHeight: 2,
              color: colors.blue,
              backgroundColor: colors.statsBg,
            ),
          ProfileStatsStrip(metrics: data.metrics),
        ],
      ),
    );
  }
}

// ── Identity text ─────────────────────────────────────────────────────────────

class ProfileHeroIdentityText extends StatelessWidget {
  const ProfileHeroIdentityText({super.key, required this.data});

  final ProfileHeroData data;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    final showHeadline =
        data.headline.isNotEmpty &&
        data.headline.toLowerCase() != data.fullName.toLowerCase();
    final metaItems = <Widget>[
      if (data.location.isNotEmpty)
        ProfileInlineMeta(
          icon: Icons.location_on_outlined,
          text: data.location,
        ),
      if (data.location.isNotEmpty && data.languages.isNotEmpty)
        const ProfileDot(),
      if (data.languages.isNotEmpty)
        ProfileInlineMeta(
          icon: Icons.language_outlined,
          text: data.languages.join(', '),
        ),
      if ((data.location.isNotEmpty || data.languages.isNotEmpty) &&
          data.availability != ProfileAvailability.unavailable)
        const ProfileDot(),
      if (data.availability != ProfileAvailability.unavailable)
        ProfileOpenToWorkLabel(availability: data.availability),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          data.fullName,
          style: TextStyle(
            color: colors.text,
            fontSize: 26,
            height: 1.12,
            fontWeight: FontWeight.w800,
            fontFamily: 'serif',
          ),
        ),
        if (showHeadline) ...[
          const SizedBox(height: 8),
          Text(
            data.headline,
            style: TextStyle(
              color: colors.text,
              fontSize: 16,
              height: 1.35,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
        if (metaItems.isNotEmpty) ...[
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: metaItems,
          ),
        ],
        if (data.bio.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(data.bio, style: TextStyle(color: colors.muted, fontSize: 14.5)),
        ],
      ],
    );
  }
}

// ── Stats strip ───────────────────────────────────────────────────────────────

class ProfileStatsStrip extends StatelessWidget {
  const ProfileStatsStrip({super.key, required this.metrics});

  final List<ProfileMetricData> metrics;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    final stats = metrics.map(_StatData.fromMetric).toList(growable: false);

    return Container(
      width: double.infinity,
      color: colors.statsBg,
      padding: const EdgeInsets.fromLTRB(32, 20, 32, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 620;
              return compact
                  ? Wrap(
                      runSpacing: 22,
                      children: stats
                          .map(
                            (stat) => SizedBox(
                              width: constraints.maxWidth / 2,
                              child: _StatTile(data: stat),
                            ),
                          )
                          .toList(),
                    )
                  : Row(
                      children: [
                        for (var i = 0; i < stats.length; i++) ...[
                          Expanded(child: _StatTile(data: stats[i])),
                          if (i != stats.length - 1)
                            Container(
                              width: 1,
                              height: 72,
                              color: colors.border,
                              margin: const EdgeInsets.symmetric(
                                horizontal: 26,
                              ),
                            ),
                        ],
                      ],
                    );
            },
          ),
          const SizedBox(height: 16),
          Text(
            'Reach, engagement and campaign stats are pulled from connected social accounts and completed deals on Tierloom.',
            style: TextStyle(color: colors.faint, fontSize: 12.5, height: 1.45),
          ),
        ],
      ),
    );
  }
}

// ── Stat data + tile (private to this file) ───────────────────────────────────

class _StatData {
  const _StatData(this.icon, this.label, this.value, this.sub);

  factory _StatData.fromMetric(ProfileMetricData metric) {
    final icon = switch (metric.id) {
      'reach' => Icons.language,
      'engagement' => Icons.bar_chart_rounded,
      'rating' => Icons.star_border_rounded,
      'completed' => Icons.check_circle_outline,
      _ => Icons.auto_graph_rounded,
    };
    return _StatData(icon, metric.label, metric.value, metric.sub);
  }

  final IconData icon;
  final String label;
  final String value;
  final String sub;
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.data});

  final _StatData data;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(data.icon, color: colors.muted, size: 15),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                data.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colors.faint,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          data.value,
          style: TextStyle(
            color: colors.text,
            fontSize: 25,
            fontWeight: FontWeight.w900,
            height: 1,
          ),
        ),
        const SizedBox(height: 10),
        Text(data.sub, style: TextStyle(color: colors.muted, fontSize: 12.5)),
      ],
    );
  }
}

// ── Tier badge ────────────────────────────────────────────────────────────────

class ProfileTierBadge extends StatelessWidget {
  const ProfileTierBadge({super.key, required this.tier});

  final ProfileCreatorTier tier;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _NanoCreatorTierSvg(size: 28),
        const SizedBox(width: 8),
        Text(
          tier.label,
          style: TextStyle(
            color: colors.isDark
                ? const Color(0xFF94A3B8)
                : const Color(0xFF64748B),
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _NanoCreatorTierSvg extends StatelessWidget {
  const _NanoCreatorTierSvg({this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: const _NanoTierPainter()),
    );
  }
}

class _NanoTierPainter extends CustomPainter {
  const _NanoTierPainter();

  static const _from = Color(0xFF94A3B8);
  static const _to = Color(0xFF64748B);
  static const _accent = Color(0xFFCBD5E1);
  static const _textColor = Color(0xFFF8FAFC);

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 32;
    final sy = size.height / 32;

    Path scale(Path path) {
      return path.transform(Matrix4.diagonal3Values(sx, sy, 1).storage);
    }

    final body = scale(
      Path()
        ..moveTo(16, 2)
        ..lineTo(26, 8)
        ..lineTo(26, 20)
        ..lineTo(16, 30)
        ..lineTo(6, 20)
        ..lineTo(6, 8)
        ..close(),
    );

    canvas.drawShadow(body, _from.withValues(alpha: 0.5), 2 * sx, true);
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_from, _to],
        ).createShader(Offset.zero & size),
    );

    final topFacet = scale(
      Path()
        ..moveTo(16, 2)
        ..lineTo(26, 8)
        ..lineTo(16, 12)
        ..lineTo(6, 8)
        ..close(),
    );
    canvas.drawPath(
      topFacet,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: const Alignment(0, 0.12),
          colors: [
            Colors.white.withValues(alpha: 0.28),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(Offset.zero & size),
    );

    final rightFacet = scale(
      Path()
        ..moveTo(26, 8)
        ..lineTo(26, 20)
        ..lineTo(16, 30)
        ..lineTo(16, 12)
        ..close(),
    );
    canvas.drawPath(
      rightFacet,
      Paint()..color = Colors.black.withValues(alpha: 0.12),
    );

    final accentPath = scale(
      Path()
        ..moveTo(6, 8)
        ..lineTo(16, 12)
        ..lineTo(26, 8),
    );
    canvas.drawPath(
      accentPath,
      Paint()
        ..color = _accent.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6 * sx,
    );

    canvas.drawCircle(
      Offset(16 * sx, 22 * sy),
      1.2 * sx,
      Paint()..color = _textColor.withValues(alpha: 0.85),
    );

    final textPainter = TextPainter(
      text: const TextSpan(
        text: 'N',
        style: TextStyle(
          color: _textColor,
          fontSize: 7,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      Offset(16 * sx - textPainter.width / 2, 16 * sy - textPainter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── Cover / avatar fallbacks ──────────────────────────────────────────────────

class ProfileCoverFallback extends StatelessWidget {
  const ProfileCoverFallback({super.key});

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFDDE7EF), Color(0xFF6A7890)],
        ),
      ),
    );
  }
}

class ProfileAvatarFallback extends StatelessWidget {
  const ProfileAvatarFallback({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return ColoredBox(
      color: colors.cardDeep,
      child: Center(
        child: Text(
          'R',
          style: TextStyle(
            color: colors.text,
            fontSize: 42,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}
