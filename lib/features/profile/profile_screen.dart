import 'package:flutter/material.dart';

import '../auth/data/auth_session_store.dart';
import '../discover/data/discover_models.dart';
import '../discover/utils/discover_colors.dart';
import '../discover/widgets/discover_header.dart';
import 'data/profile_api_service.dart';
import 'data/profile_models.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    ProfileRepository? repository,
    ProfileActivityRepository? activityRepository,
    ProfileToolkitRepository? toolkitRepository,
    ProfileServicesRepository? servicesRepository,
    ProfileProofRepository? proofRepository,
  }) : _repository = repository,
       _activityRepository = activityRepository,
       _toolkitRepository = toolkitRepository,
       _servicesRepository = servicesRepository,
       _proofRepository = proofRepository;

  final ProfileRepository? _repository;
  final ProfileActivityRepository? _activityRepository;
  final ProfileToolkitRepository? _toolkitRepository;
  final ProfileServicesRepository? _servicesRepository;
  final ProfileProofRepository? _proofRepository;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late ProfileRepository _repository;
  late ProfileActivityRepository _activityRepository;
  late ProfileToolkitRepository _toolkitRepository;
  late ProfileServicesRepository _servicesRepository;
  late ProfileProofRepository _proofRepository;
  late Future<CreatorProfileDetails> _profileFuture;
  late Future<ProfileHeroData> _heroFuture;
  late Future<DiscoverFeedPage> _activityFuture;
  late Future<List<String>> _toolkitFuture;
  late Future<List<CreatorServicePackage>> _servicesFuture;
  late Future<List<CreatorWorkHighlight>> _proofFuture;
  late bool _ownsRepository;
  late bool _ownsActivityRepository;
  late bool _ownsToolkitRepository;
  late bool _ownsServicesRepository;
  late bool _ownsProofRepository;
  List<CreatorServicePackage> _servicePackages = const [];
  List<CreatorWorkHighlight> _proofItems = const [];

  @override
  void initState() {
    super.initState();
    _configureRepository();
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget._repository != widget._repository ||
        oldWidget._activityRepository != widget._activityRepository ||
        oldWidget._toolkitRepository != widget._toolkitRepository ||
        oldWidget._servicesRepository != widget._servicesRepository ||
        oldWidget._proofRepository != widget._proofRepository) {
      if (_ownsRepository) _repository.close();
      if (_ownsActivityRepository) _activityRepository.close();
      if (_ownsToolkitRepository) _toolkitRepository.close();
      if (_ownsServicesRepository) _servicesRepository.close();
      if (_ownsProofRepository) _proofRepository.close();
      _configureRepository();
    }
  }

  @override
  void dispose() {
    if (_ownsRepository) _repository.close();
    if (_ownsActivityRepository) _activityRepository.close();
    if (_ownsToolkitRepository) _toolkitRepository.close();
    if (_ownsServicesRepository) _servicesRepository.close();
    if (_ownsProofRepository) _proofRepository.close();
    super.dispose();
  }

  void _configureRepository() {
    _repository = widget._repository ?? ProfileApiService();
    _activityRepository =
        widget._activityRepository ?? ProfileActivityApiService();
    _toolkitRepository =
        widget._toolkitRepository ?? ProfileToolkitApiService();
    _servicesRepository =
        widget._servicesRepository ?? ProfileServicesApiService();
    _proofRepository = widget._proofRepository ?? ProfileProofApiService();
    _ownsRepository = widget._repository == null;
    _ownsActivityRepository = widget._activityRepository == null;
    _ownsToolkitRepository = widget._toolkitRepository == null;
    _ownsServicesRepository = widget._servicesRepository == null;
    _ownsProofRepository = widget._proofRepository == null;
    _profileFuture = _loadProfile();
    _heroFuture = _profileFuture.then(
      (profile) => ProfileHeroData.fromProfile(
        profile: profile,
        user: authSessionStore.user,
      ),
    );
    _activityFuture = _loadActivity();
    _toolkitFuture = _loadToolkit();
    _servicesFuture = _loadServices();
    _proofFuture = _loadProof();
  }

  Future<CreatorProfileDetails> _loadProfile() =>
      _repository.fetchCurrentCreatorProfile();

  Future<DiscoverFeedPage> _loadActivity() {
    final username = authSessionStore.user?.username;
    if (username == null || username.trim().isEmpty) {
      return Future.value(
        const DiscoverFeedPage(posts: [], nextCursor: null, hasMore: false),
      );
    }

    return _activityRepository.fetchRecentActivity(
      username: username,
      limit: 4,
    );
  }

  Future<List<String>> _loadToolkit() =>
      _toolkitRepository.fetchToolkitSkills();

  Future<List<CreatorServicePackage>> _loadServices() async {
    final services = await _servicesRepository.fetchServicePackages();
    _servicePackages = services;
    return services;
  }

  Future<void> _saveServices(List<CreatorServicePackage> next) async {
    await _servicesRepository.saveServicePackages(
      previous: _servicePackages,
      next: next,
    );
    if (!mounted) return;
    setState(() {
      _servicesFuture = _loadServices();
    });
  }

  Future<List<CreatorWorkHighlight>> _loadProof() async {
    final items = await _proofRepository.fetchWorkHighlights();
    _proofItems = items;
    return items;
  }

  Future<void> _saveProof(List<CreatorWorkHighlight> next) async {
    await _proofRepository.saveWorkHighlights(
      previous: _proofItems,
      next: next,
    );
    if (!mounted) return;
    setState(() {
      _proofFuture = _loadProof();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);
    final fallbackHero = ProfileHeroData.fallback(
      user: authSessionStore.user,
      includeImages: widget._repository == null,
    );

    return Material(
      color: colors.page,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DiscoverHeader(colors: DiscoverColors.of(context)),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(0, 16, 0, 28),
                child: Column(
                  children: [
                    FutureBuilder<ProfileHeroData>(
                      future: _heroFuture,
                      builder: (context, snapshot) {
                        return _HeroProfileCard(
                          data: snapshot.data ?? fallbackHero,
                          isLoading:
                              snapshot.connectionState ==
                              ConnectionState.waiting,
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    FutureBuilder<ProfileHeroData>(
                      future: _heroFuture,
                      builder: (context, heroSnapshot) {
                        final displayName =
                            heroSnapshot.data?.fullName ??
                            fallbackHero.fullName;
                        return _ActivityCard(
                          displayName: displayName,
                          activityFuture: _activityFuture,
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    _ToolkitCard(toolkitFuture: _toolkitFuture),
                    const SizedBox(height: 16),
                    _QuickFitCard(profileFuture: _profileFuture),
                    const SizedBox(height: 16),
                    _ServicesCard(
                      servicesFuture: _servicesFuture,
                      onSave: _saveServices,
                    ),
                    const SizedBox(height: 16),
                    _ProofCard(proofFuture: _proofFuture, onSave: _saveProof),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileColors {
  const _ProfileColors({
    required this.page,
    required this.card,
    required this.cardDeep,
    required this.statsBg,
    required this.border,
    required this.strongDivider,
    required this.text,
    required this.muted,
    required this.faint,
    required this.blue,
    required this.purple,
    required this.chip,
    required this.chipBorder,
    required this.emptyBg,
    required this.dashed,
    required this.overlayButton,
    required this.overlayBorder,
    required this.lightButtonBg,
    required this.lightButtonText,
    required this.avatarRing,
  });

  final Color page;
  final Color card;
  final Color cardDeep;
  final Color statsBg;
  final Color border;
  final Color strongDivider;
  final Color text;
  final Color muted;
  final Color faint;
  final Color blue;
  final Color purple;
  final Color chip;
  final Color chipBorder;
  final Color emptyBg;
  final Color dashed;
  final Color overlayButton;
  final Color overlayBorder;
  final Color lightButtonBg;
  final Color lightButtonText;
  final Color avatarRing;

  bool get isDark => page.computeLuminance() < 0.2;

  static _ProfileColors of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return const _ProfileColors(
        page: Color(0xFF071119),
        card: Color(0xFF0A1720),
        cardDeep: Color(0xFF101725),
        statsBg: Color(0xFF101725),
        border: Color(0xFF223044),
        strongDivider: Color(0xFFD7DCE5),
        text: Color(0xFFF8FAFC),
        muted: Color(0xFF91A0B4),
        faint: Color(0xFF687993),
        blue: Color(0xFF06A8D5),
        purple: Color(0xFF8B5CF6),
        chip: Color(0xFF1A2638),
        chipBorder: Color(0xFF344862),
        emptyBg: Color(0x8C101927),
        dashed: Color(0xFF315071),
        overlayButton: Color(0x22FFFFFF),
        overlayBorder: Color(0x29FFFFFF),
        lightButtonBg: Colors.white,
        lightButtonText: Color(0xFF0F172A),
        avatarRing: Color(0xFF071119),
      );
    }

    return const _ProfileColors(
      page: Color(0xFFF5F8FC),
      card: Color(0xFFFFFFFF),
      cardDeep: Color(0xFFF8FAFF),
      statsBg: Color(0xFFFFFFFF),
      border: Color(0xFFD9E2EE),
      strongDivider: Color(0xFFCBD5E1),
      text: Color(0xFF0F172A),
      muted: Color(0xFF475569),
      faint: Color(0xFF718096),
      blue: Color(0xFF0284C7),
      purple: Color(0xFF7C3AED),
      chip: Color(0xFFEAF0F8),
      chipBorder: Color(0xFFD3DDEA),
      emptyBg: Color(0xFFF7FAFE),
      dashed: Color(0xFFB7C7DA),
      overlayButton: Color(0xDDF8FAFC),
      overlayBorder: Color(0xFFE2E8F0),
      lightButtonBg: Color(0xFF0F172A),
      lightButtonText: Color(0xFFFFFFFF),
      avatarRing: Color(0xFFFFFFFF),
    );
  }
}

class _HeroProfileCard extends StatelessWidget {
  const _HeroProfileCard({required this.data, this.isLoading = false});

  final ProfileHeroData data;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

    return _SurfaceCard(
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
                      ? const _CoverFallback()
                      : Image.network(
                          data.coverUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const _CoverFallback(),
                        ),
                ),
              ),
              const Positioned(
                right: 14,
                top: 14,
                child: _PillButton(
                  icon: Icons.image_outlined,
                  label: 'Edit Cover',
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
                        ? const _AvatarFallback()
                        : Image.network(
                            data.avatarUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const _AvatarFallback(),
                          ),
                  ),
                ),
              ),
              Positioned(
                right: 32,
                bottom: -22,
                child: _TierBadge(tier: data.tier),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 74, 32, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _HeroIdentityText(data: data)),
                Column(
                  children: const [
                    _PillButton(icon: Icons.ios_share_outlined, label: 'Share'),
                    SizedBox(height: 14),
                    _CircleIconButton(icon: Icons.edit_outlined),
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
          _StatsStrip(metrics: data.metrics),
        ],
      ),
    );
  }
}

class _HeroIdentityText extends StatelessWidget {
  const _HeroIdentityText({required this.data});

  final ProfileHeroData data;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);
    final showHeadline =
        data.headline.isNotEmpty &&
        data.headline.toLowerCase() != data.fullName.toLowerCase();
    final metaItems = <Widget>[
      if (data.location.isNotEmpty)
        _InlineMeta(icon: Icons.location_on_outlined, text: data.location),
      if (data.location.isNotEmpty && data.languages.isNotEmpty) const _Dot(),
      if (data.languages.isNotEmpty)
        _InlineMeta(
          icon: Icons.language_outlined,
          text: data.languages.join(', '),
        ),
      if ((data.location.isNotEmpty || data.languages.isNotEmpty) &&
          data.availability != ProfileAvailability.unavailable)
        const _Dot(),
      if (data.availability != ProfileAvailability.unavailable)
        _OpenToWorkLabel(availability: data.availability),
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

class _StatsStrip extends StatelessWidget {
  const _StatsStrip({required this.metrics});

  final List<ProfileMetricData> metrics;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);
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

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.displayName,
    required this.activityFuture,
  });

  final String displayName;
  final Future<DiscoverFeedPage> activityFuture;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _SectionTitle(
                  title: 'Activity',
                  subtitle: 'Recent Discover posts from $displayName.',
                ),
              ),
              const _LightButton(label: 'Post update'),
            ],
          ),
          const SizedBox(height: 24),
          FutureBuilder<DiscoverFeedPage>(
            future: activityFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const _ActivitySkeletonGrid();
              }

              if (snapshot.hasError) {
                return const _ActivityStateMessage(
                  icon: Icons.wifi_off_rounded,
                  title: 'Activity could not load right now.',
                  body: 'Pull recent Discover posts again in a moment.',
                );
              }

              final posts = (snapshot.data?.posts ?? const []).take(1).toList();
              if (posts.isEmpty) {
                return const _ActivityStateMessage(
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
                            child: _ActivityPostCard(post: post),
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

class _ToolkitCard extends StatelessWidget {
  const _ToolkitCard({required this.toolkitFuture});

  final Future<List<String>> toolkitFuture;

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      child: FutureBuilder<List<String>>(
        future: toolkitFuture,
        builder: (context, snapshot) {
          final skills = snapshot.data ?? const <String>[];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _ProfileIconHeading(
                icon: Icons.construction_rounded,
                title: 'Toolkit',
              ),
              const SizedBox(height: 24),
              if (snapshot.connectionState == ConnectionState.waiting)
                const _ProfileChipSkeleton()
              else if (snapshot.hasError)
                const _ProfileSmallState(
                  message: 'Toolkit could not load right now.',
                )
              else if (skills.isEmpty)
                const _ProfileSmallState(
                  message: 'Add the capabilities brands should remember first.',
                )
              else
                _ToolkitChipWrap(skills: skills),
            ],
          );
        },
      ),
    );
  }
}

class _QuickFitCard extends StatelessWidget {
  const _QuickFitCard({required this.profileFuture});

  final Future<CreatorProfileDetails> profileFuture;

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      child: FutureBuilder<CreatorProfileDetails>(
        future: profileFuture,
        builder: (context, snapshot) {
          final quickFit = snapshot.hasData
              ? ProfileQuickFitData.fromProfile(snapshot.data!)
              : const ProfileQuickFitData(
                  niches: [],
                  formats: [],
                  workStyle: '',
                );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _ProfileIconHeading(
                icon: Icons.track_changes_rounded,
                title: 'Quick Fit',
              ),
              const SizedBox(height: 26),
              if (snapshot.connectionState == ConnectionState.waiting)
                const _ProfileChipSkeleton(lines: 2)
              else if (snapshot.hasError)
                const _ProfileSmallState(
                  message: 'Quick Fit could not load right now.',
                )
              else if (quickFit.isEmpty)
                const _ProfileSmallState(
                  message:
                      'A quick-glance summary of your niches and content formats.',
                )
              else
                _QuickFitContent(data: quickFit),
            ],
          );
        },
      ),
    );
  }
}

class _ProfileIconHeading extends StatelessWidget {
  const _ProfileIconHeading({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

    return Row(
      children: [
        Icon(icon, color: colors.blue, size: 31),
        const SizedBox(width: 14),
        Text(
          title,
          style: TextStyle(
            color: colors.text,
            fontSize: 27,
            height: 1.08,
            fontWeight: FontWeight.w900,
            fontFamily: 'serif',
          ),
        ),
      ],
    );
  }
}

class _ToolkitChipWrap extends StatelessWidget {
  const _ToolkitChipWrap({required this.skills});

  final List<String> skills;

  static const _chipColors = [
    Color(0xFF0EA5E9),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF7C3AED),
    Color(0xFFF43F5E),
    Color(0xFF06B6D4),
    Color(0xFF84CC16),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (var i = 0; i < skills.length; i++)
          _ProfileFilledChip(
            label: skills[i],
            markerColor: _chipColors[i % _chipColors.length],
          ),
      ],
    );
  }
}

class _QuickFitContent extends StatelessWidget {
  const _QuickFitContent({required this.data});

  final ProfileQuickFitData data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (data.niches.isNotEmpty) ...[
          const _QuickFitLabel('NICHES'),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: data.niches
                .map((item) => _ProfileFilledChip(label: item))
                .toList(),
          ),
        ],
        if (data.formats.isNotEmpty) ...[
          if (data.niches.isNotEmpty) const SizedBox(height: 26),
          const _QuickFitLabel('FORMATS'),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: data.formats
                .map((item) => _ProfileOutlinedChip(label: item))
                .toList(),
          ),
        ],
        if (data.workStyle.trim().isNotEmpty) ...[
          if (data.niches.isNotEmpty || data.formats.isNotEmpty)
            const SizedBox(height: 26),
          const _QuickFitLabel('WORK STYLE'),
          const SizedBox(height: 8),
          Text(
            data.workStyle,
            style: TextStyle(
              color: _ProfileColors.of(context).muted,
              fontSize: 14,
              height: 1.45,
            ),
          ),
        ],
      ],
    );
  }
}

class _QuickFitLabel extends StatelessWidget {
  const _QuickFitLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

    return Text(
      label,
      style: TextStyle(
        color: colors.faint,
        fontSize: 14,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.2,
      ),
    );
  }
}

class _ProfileFilledChip extends StatelessWidget {
  const _ProfileFilledChip({required this.label, this.markerColor});

  final String label;
  final Color? markerColor;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: colors.chip.withValues(alpha: colors.isDark ? 1 : 0.66),
        borderRadius: BorderRadius.circular(999),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (markerColor != null) ...[
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: markerColor,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Text(
            label,
            style: TextStyle(
              color: colors.isDark ? colors.muted : const Color(0xFF334155),
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileOutlinedChip extends StatelessWidget {
  const _ProfileOutlinedChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: colors.card.withValues(alpha: colors.isDark ? 0 : 0.2),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.chipBorder),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      child: Text(
        label,
        style: TextStyle(
          color: colors.isDark ? colors.muted : const Color(0xFF334155),
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ProfileSmallState extends StatelessWidget {
  const _ProfileSmallState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

    return Text(
      message,
      style: TextStyle(color: colors.faint, fontSize: 14, height: 1.45),
    );
  }
}

class _ProfileChipSkeleton extends StatelessWidget {
  const _ProfileChipSkeleton({this.lines = 1});

  final int lines;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(
        lines,
        (line) => Padding(
          padding: EdgeInsets.only(bottom: line == lines - 1 ? 0 : 16),
          child: Wrap(
            spacing: 10,
            children: List.generate(
              line == 0 ? 3 : 4,
              (index) => Container(
                width: index.isEven ? 92 : 118,
                height: 34,
                decoration: BoxDecoration(
                  color: colors.cardDeep,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: colors.chipBorder),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ServicesCard extends StatefulWidget {
  const _ServicesCard({required this.servicesFuture, required this.onSave});

  final Future<List<CreatorServicePackage>> servicesFuture;
  final Future<void> Function(List<CreatorServicePackage> services) onSave;

  @override
  State<_ServicesCard> createState() => _ServicesCardState();
}

class _ServicesCardState extends State<_ServicesCard> {
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      child: FutureBuilder<List<CreatorServicePackage>>(
        future: widget.servicesFuture,
        builder: (context, snapshot) {
          final services = snapshot.data ?? const <CreatorServicePackage>[];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(
                    child: _SectionTitle(
                      title: 'Services & rates',
                      subtitle:
                          'Starting prices for the most-requested packages. Custom scopes welcome.',
                    ),
                  ),
                  GestureDetector(
                    onTap: _isSaving ? null : () => _openAddEditor(services),
                    child: _DarkButton(
                      icon: _isSaving
                          ? Icons.hourglass_empty_rounded
                          : Icons.add_rounded,
                      label: _isSaving ? 'Saving' : 'Add',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              if (snapshot.connectionState == ConnectionState.waiting)
                const _ServicesLoading()
              else if (snapshot.hasError)
                const _ActivityStateMessage(
                  icon: Icons.wifi_off_rounded,
                  title: 'Service packages could not load right now.',
                  body: 'Try again in a moment.',
                )
              else if (services.isEmpty)
                const _ServiceEmptyState()
              else
                _ServicesGrid(
                  services: services,
                  onEdit: (service) => _openEditEditor(services, service),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openAddEditor(List<CreatorServicePackage> services) async {
    final service = await showModalBottomSheet<CreatorServicePackage>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ServiceEditorSheet(
        title: 'Add service package',
        service: CreatorServicePackage.blank(),
      ),
    );
    if (service == null || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await widget.onSave([...services, service]);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _openEditEditor(
    List<CreatorServicePackage> services,
    CreatorServicePackage target,
  ) async {
    final service = await showModalBottomSheet<CreatorServicePackage>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          _ServiceEditorSheet(title: 'Edit service package', service: target),
    );
    if (service == null || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await widget.onSave(
        services
            .map((item) => item.id == target.id ? service : item)
            .toList(growable: false),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}

class _ServicesLoading extends StatelessWidget {
  const _ServicesLoading();

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);
    return Column(
      children: List.generate(
        2,
        (index) => Container(
          height: 88,
          margin: EdgeInsets.only(bottom: index == 0 ? 12 : 0),
          decoration: BoxDecoration(
            color: colors.cardDeep,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.chipBorder),
          ),
        ),
      ),
    );
  }
}

class _ServiceEmptyState extends StatelessWidget {
  const _ServiceEmptyState();

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

    return CustomPaint(
      painter: _DashedBorderPainter(color: colors.dashed),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 42),
        child: Column(
          children: [
            Icon(Icons.business_center_outlined, color: colors.faint, size: 32),
            const SizedBox(height: 14),
            Text(
              'No service packages yet',
              style: TextStyle(color: colors.faint, fontSize: 14),
            ),
            const SizedBox(height: 8),
            Text(
              'Add the services you offer and starting rates.',
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.faint, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServicesGrid extends StatelessWidget {
  const _ServicesGrid({required this.services, required this.onEdit});

  final List<CreatorServicePackage> services;
  final ValueChanged<CreatorServicePackage> onEdit;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth < 620
            ? constraints.maxWidth
            : (constraints.maxWidth - 14) / 2;
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: services
              .map(
                (service) => SizedBox(
                  width: cardWidth,
                  child: _ServicePackageCard(
                    service: service,
                    onEdit: () => onEdit(service),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _ServicePackageCard extends StatelessWidget {
  const _ServicePackageCard({required this.service, required this.onEdit});

  final CreatorServicePackage service;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: colors.cardDeep,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.chipBorder),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.business_center_outlined,
                color: colors.muted,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  service.name,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'serif',
                  ),
                ),
              ),
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
                color: colors.muted,
                tooltip: 'Edit service',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _durationLabel(service.duration),
            style: TextStyle(color: colors.muted, fontSize: 13.5),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  _priceLabel(service.price),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'serif',
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  'starting',
                  style: TextStyle(color: colors.faint, fontSize: 13),
                ),
              ),
            ],
          ),
          if (service.features.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final feature in service.features.take(4)) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_rounded,
                    color: Color(0xFF10B981),
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      feature,
                      style: TextStyle(color: colors.muted, fontSize: 13.5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
            ],
          ],
        ],
      ),
    );
  }
}

class _ServiceEditorSheet extends StatefulWidget {
  const _ServiceEditorSheet({required this.title, required this.service});

  final String title;
  final CreatorServicePackage service;

  @override
  State<_ServiceEditorSheet> createState() => _ServiceEditorSheetState();
}

class _ServiceEditorSheetState extends State<_ServiceEditorSheet> {
  late CreatorServicePackage _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.service.copyWith();
  }

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);
    final viewInsets = MediaQuery.viewInsetsOf(context);

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'serif',
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded, color: colors.muted),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                children: [
                  _ServiceTextField(
                    label: 'Name',
                    initialValue: _draft.name,
                    onChanged: (value) =>
                        setState(() => _draft = _draft.copyWith(name: value)),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _ServiceTextField(
                          label: 'Duration',
                          initialValue: _draft.duration,
                          keyboardType: TextInputType.number,
                          onChanged: (value) => setState(
                            () => _draft = _draft.copyWith(duration: value),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ServiceTextField(
                          label: 'Price',
                          initialValue: _draft.price,
                          keyboardType: TextInputType.number,
                          onChanged: (value) => setState(
                            () => _draft = _draft.copyWith(price: value),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'FEATURES',
                    style: TextStyle(
                      color: colors.faint,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (var i = 0; i < _draft.features.length; i++) ...[
                    Row(
                      children: [
                        Expanded(
                          child: _ServiceTextField(
                            label: 'Feature ${i + 1}',
                            initialValue: _draft.features[i],
                            onChanged: (value) {
                              final features = [..._draft.features];
                              features[i] = value;
                              setState(
                                () => _draft = _draft.copyWith(
                                  features: features,
                                ),
                              );
                            },
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            final features = [..._draft.features]..removeAt(i);
                            setState(
                              () =>
                                  _draft = _draft.copyWith(features: features),
                            );
                          },
                          icon: const Icon(Icons.close_rounded),
                          color: colors.muted,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  TextButton.icon(
                    onPressed: () => setState(
                      () => _draft = _draft.copyWith(
                        features: [..._draft.features, ''],
                      ),
                    ),
                    icon: const Icon(Icons.add, size: 17),
                    label: const Text('Feature'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () {
                      final normalized = _normalizedService(_draft);
                      if (normalized != null) {
                        Navigator.pop(context, normalized);
                      }
                    },
                    icon: const Icon(Icons.save_outlined, size: 17),
                    label: const Text('Save'),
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

class _ServiceTextField extends StatelessWidget {
  const _ServiceTextField({
    required this.label,
    required this.initialValue,
    required this.onChanged,
    this.keyboardType,
    this.maxLines = 1,
  });

  final String label;
  final String initialValue;
  final ValueChanged<String> onChanged;
  final TextInputType? keyboardType;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

    return TextFormField(
      initialValue: initialValue,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: TextStyle(color: colors.text, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: colors.faint, fontSize: 12),
        filled: true,
        fillColor: colors.card,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colors.blue, width: 1.4),
        ),
      ),
      onChanged: onChanged,
    );
  }
}

CreatorServicePackage? _normalizedService(CreatorServicePackage service) {
  final normalized = service.copyWith(
    name: service.name.trim(),
    duration: service.duration.trim(),
    price: service.price.trim(),
    features: service.features
        .map((feature) => feature.trim())
        .where((feature) => feature.isNotEmpty)
        .toSet()
        .toList(),
  );

  if (normalized.name.isEmpty ||
      normalized.duration.isEmpty ||
      normalized.price.isEmpty) {
    return null;
  }

  return normalized;
}

String _durationLabel(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return 'Duration on request';
  return RegExp(r'^\d+$').hasMatch(trimmed) ? '$trimmed Days' : trimmed;
}

String _priceLabel(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return 'Rate on request';
  return RegExp(r'^\d+$').hasMatch(trimmed) ? '\$$trimmed' : trimmed;
}

class _ProofCard extends StatelessWidget {
  const _ProofCard({required this.proofFuture, required this.onSave});

  final Future<List<CreatorWorkHighlight>> proofFuture;
  final Future<void> Function(List<CreatorWorkHighlight> items) onSave;

  @override
  Widget build(BuildContext context) {
    return _ProofCardBody(proofFuture: proofFuture, onSave: onSave);
  }
}

class _ProofCardBody extends StatefulWidget {
  const _ProofCardBody({required this.proofFuture, required this.onSave});

  final Future<List<CreatorWorkHighlight>> proofFuture;
  final Future<void> Function(List<CreatorWorkHighlight> items) onSave;

  @override
  State<_ProofCardBody> createState() => _ProofCardBodyState();
}

class _ProofCardBodyState extends State<_ProofCardBody> {
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      child: FutureBuilder<List<CreatorWorkHighlight>>(
        future: widget.proofFuture,
        builder: (context, snapshot) {
          final items = snapshot.data ?? const <CreatorWorkHighlight>[];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(
                    child: _SectionTitle(
                      title: 'Proven Work Highlights',
                      subtitle:
                          'Curated proof cases from past campaigns — the brand, the outcome, and why the work mattered.\nAdd your strongest collaborations here to show buyers what you actually deliver.',
                    ),
                  ),
                  GestureDetector(
                    onTap: _isSaving ? null : () => _openAddEditor(items),
                    child: _DarkButton(
                      icon: _isSaving
                          ? Icons.hourglass_empty_rounded
                          : Icons.add_rounded,
                      label: _isSaving ? 'Saving' : 'Add proof',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              if (snapshot.connectionState == ConnectionState.waiting)
                const _ServicesLoading()
              else if (snapshot.hasError)
                const _ActivityStateMessage(
                  icon: Icons.wifi_off_rounded,
                  title: 'Proof cases could not load right now.',
                  body: 'Try again in a moment.',
                )
              else if (items.isEmpty)
                GestureDetector(
                  onTap: _isSaving ? null : () => _openAddEditor(items),
                  child: const _DashedEmptyBox(
                    icon: Icons.check_circle_outline,
                    title: 'No proof cases yet',
                    body:
                        'Add your best campaign outcomes to show brands what you can deliver.',
                    action: '+ Add your first proof case',
                  ),
                )
              else
                _ProofGrid(
                  items: items,
                  onEdit: (item) => _openEditEditor(items, item),
                  onDelete: (item) => _deleteProof(items, item),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openAddEditor(List<CreatorWorkHighlight> items) async {
    final proof = await showModalBottomSheet<CreatorWorkHighlight>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ProofEditorSheet(
        title: 'Add proof case',
        proof: CreatorWorkHighlight.blank(),
      ),
    );
    if (proof == null || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await widget.onSave([proof, ...items]);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _openEditEditor(
    List<CreatorWorkHighlight> items,
    CreatorWorkHighlight target,
  ) async {
    final proof = await showModalBottomSheet<CreatorWorkHighlight>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          _ProofEditorSheet(title: 'Edit proof case', proof: target),
    );
    if (proof == null || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await widget.onSave(
        items
            .map((item) => item.id == target.id ? proof : item)
            .toList(growable: false),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteProof(
    List<CreatorWorkHighlight> items,
    CreatorWorkHighlight target,
  ) async {
    setState(() => _isSaving = true);
    try {
      await widget.onSave(
        items.where((item) => item.id != target.id).toList(growable: false),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}

class _ProofGrid extends StatelessWidget {
  const _ProofGrid({
    required this.items,
    required this.onEdit,
    required this.onDelete,
  });

  final List<CreatorWorkHighlight> items;
  final ValueChanged<CreatorWorkHighlight> onEdit;
  final ValueChanged<CreatorWorkHighlight> onDelete;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth < 620
            ? constraints.maxWidth
            : (constraints.maxWidth - 14) / 2;
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: items
              .map(
                (item) => SizedBox(
                  width: cardWidth,
                  child: _ProofCaseCard(
                    item: item,
                    onEdit: () => onEdit(item),
                    onDelete: () => onDelete(item),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _ProofCaseCard extends StatelessWidget {
  const _ProofCaseCard({
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  final CreatorWorkHighlight item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);
    final summary = _plainProofText(item.summary);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.cardDeep,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.chipBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 170,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (item.coverUrl.isEmpty)
                  const _ProofCoverFallback()
                else
                  Image.network(
                    item.coverUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const _ProofCoverFallback(),
                  ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.06),
                        Colors.black.withValues(alpha: 0.45),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  top: 12,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    child: Text(
                      item.client.isEmpty ? 'Client' : item.client,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                if (item.platform.isNotEmpty)
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.54),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.trending_up_rounded,
                            color: Color(0xFF06B6D4),
                            size: 14,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            item.platform,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Positioned(
                  right: 10,
                  top: 10,
                  child: Row(
                    children: [
                      _ProofIconButton(
                        icon: Icons.edit_outlined,
                        tooltip: 'Edit proof',
                        onTap: onEdit,
                      ),
                      const SizedBox(width: 8),
                      _ProofIconButton(
                        icon: Icons.delete_outline_rounded,
                        tooltip: 'Delete proof',
                        onTap: onDelete,
                        isDanger: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'serif',
                  ),
                ),
                if (summary.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    summary,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.muted,
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                ],
                if (item.result.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFF10B981).withValues(alpha: 0.22),
                      ),
                    ),
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          color: Color(0xFF10B981),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.result,
                            style: TextStyle(
                              color: colors.text,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (item.tags.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: item.tags
                        .take(8)
                        .map(
                          (tag) => Container(
                            decoration: BoxDecoration(
                              color: colors.chip,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: colors.chipBorder),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            child: Text(
                              tag,
                              style: TextStyle(
                                color: colors.muted,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProofCoverFallback extends StatelessWidget {
  const _ProofCoverFallback();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF334155), Color(0xFF020617)],
        ),
      ),
      child: Center(
        child: Icon(Icons.image_outlined, color: Colors.white70, size: 34),
      ),
    );
  }
}

class _ProofIconButton extends StatelessWidget {
  const _ProofIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.isDanger = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 12,
              ),
            ],
          ),
          child: Icon(
            icon,
            color: isDanger ? const Color(0xFFE11D48) : const Color(0xFF334155),
            size: 17,
          ),
        ),
      ),
    );
  }
}

class _ProofEditorSheet extends StatefulWidget {
  const _ProofEditorSheet({required this.title, required this.proof});

  final String title;
  final CreatorWorkHighlight proof;

  @override
  State<_ProofEditorSheet> createState() => _ProofEditorSheetState();
}

class _ProofEditorSheetState extends State<_ProofEditorSheet> {
  late CreatorWorkHighlight _draft;
  String? _error;

  @override
  void initState() {
    super.initState();
    _draft = widget.proof.copyWith();
  }

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);
    final viewInsets = MediaQuery.viewInsetsOf(context);

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'serif',
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded, color: colors.muted),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                children: [
                  _ServiceTextField(
                    label: 'Title',
                    initialValue: _draft.title,
                    onChanged: (value) =>
                        setState(() => _draft = _draft.copyWith(title: value)),
                  ),
                  const SizedBox(height: 10),
                  _ServiceTextField(
                    label: 'Client',
                    initialValue: _draft.client,
                    onChanged: (value) =>
                        setState(() => _draft = _draft.copyWith(client: value)),
                  ),
                  const SizedBox(height: 10),
                  _ServiceTextField(
                    label: 'Platform',
                    initialValue: _draft.platform,
                    onChanged: (value) => setState(
                      () => _draft = _draft.copyWith(platform: value),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _ServiceTextField(
                    label: 'Summary',
                    initialValue: _plainProofText(_draft.summary),
                    maxLines: 4,
                    onChanged: (value) => setState(
                      () => _draft = _draft.copyWith(summary: value),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _ServiceTextField(
                    label: 'Verified result',
                    initialValue: _draft.result,
                    onChanged: (value) =>
                        setState(() => _draft = _draft.copyWith(result: value)),
                  ),
                  const SizedBox(height: 10),
                  _ServiceTextField(
                    label: 'Cover image URL',
                    initialValue: _draft.coverUrl,
                    keyboardType: TextInputType.url,
                    onChanged: (value) => setState(
                      () => _draft = _draft.copyWith(coverUrl: value),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _ServiceTextField(
                    label: 'Tags',
                    initialValue: _draft.tags.join(', '),
                    onChanged: (value) => setState(
                      () => _draft = _draft.copyWith(tags: _splitTags(value)),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: const TextStyle(
                        color: Color(0xFFE11D48),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.save_outlined, size: 17),
                    label: const Text('Save proof'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _save() {
    final normalized = _normalizedProof(_draft);
    if (normalized == null) {
      setState(() {
        _error =
            'Add a title, client, summary, and verified result before saving.';
      });
      return;
    }
    Navigator.pop(context, normalized);
  }
}

CreatorWorkHighlight? _normalizedProof(CreatorWorkHighlight item) {
  final normalized = item.copyWith(
    title: item.title.trim(),
    client: item.client.trim(),
    platform: item.platform.trim(),
    summary: _plainProofText(item.summary),
    result: item.result.trim(),
    coverUrl: item.coverUrl.trim(),
    tags: item.tags
        .map((tag) => tag.trim())
        .where((tag) => tag.length >= 2)
        .toSet()
        .take(12)
        .toList(),
  );

  if (normalized.title.length < 4 ||
      normalized.client.length < 2 ||
      normalized.summary.isEmpty ||
      normalized.result.length < 2) {
    return null;
  }

  return normalized;
}

List<String> _splitTags(String value) {
  return value
      .split(',')
      .map((tag) => tag.trim())
      .where((tag) => tag.isNotEmpty)
      .toSet()
      .take(12)
      .toList();
}

String _plainProofText(String value) {
  return value
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'</p>', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

class _ActivitySkeletonGrid extends StatelessWidget {
  const _ActivitySkeletonGrid();

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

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

class _ActivityStateMessage extends StatelessWidget {
  const _ActivityStateMessage({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.emptyBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.dashed),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: [
          Icon(icon, color: colors.faint, size: 30),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.text,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.muted, fontSize: 13.5),
          ),
        ],
      ),
    );
  }
}

class _ActivityPostCard extends StatelessWidget {
  const _ActivityPostCard({required this.post});

  final DiscoverPost post;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);
    final body = _activityBody(post);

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
            child: _ActivityPostMedia(post: post),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_compactFormatLabel(post.formatLabel)}  •  ${post.timestampLabel.toUpperCase()}',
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
                      value: _formatActivityCount(post.engagement.likes),
                    ),
                    const SizedBox(width: 10),
                    _PostMetric(
                      icon: Icons.chat_bubble_outline,
                      value: _formatActivityCount(post.engagement.comments),
                    ),
                    const SizedBox(width: 10),
                    _PostMetric(
                      icon: Icons.repeat,
                      value: _formatActivityCount(post.engagement.reposts),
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

class _ActivityPostMedia extends StatelessWidget {
  const _ActivityPostMedia({required this.post});

  final DiscoverPost post;

  @override
  Widget build(BuildContext context) {
    final previewUrl = post.previewImageUrl ?? post.mediaUrl;
    if (previewUrl != null && previewUrl.isNotEmpty) {
      return Image.network(
        previewUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const _PostArtwork(),
      );
    }

    return const _PostArtwork();
  }
}

String _activityBody(DiscoverPost post) {
  final raw = post.body.trim().isNotEmpty
      ? post.body
      : post.mediaTitle.trim().isNotEmpty
      ? post.mediaTitle
      : 'Shared a new update.';
  return raw
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

String _compactFormatLabel(String value) {
  final trimmed = value.trim();
  if (trimmed.length <= 8) return trimmed.toUpperCase();
  return '${trimmed.substring(0, 5).toUpperCase()}...';
}

String _formatActivityCount(int value) {
  if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
  if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}K';
  return '$value';
}

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.border),
      ),
      padding: padding ?? const EdgeInsets.all(24),
      child: child,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: colors.text,
            fontSize: 25,
            height: 1.1,
            fontWeight: FontWeight.w800,
            fontFamily: 'serif',
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: TextStyle(color: colors.faint, fontSize: 14, height: 1.45),
        ),
      ],
    );
  }
}

class _DashedEmptyBox extends StatelessWidget {
  const _DashedEmptyBox({
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? action;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

    return CustomPaint(
      painter: _DashedBorderPainter(color: colors.dashed),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 162),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 32),
        decoration: BoxDecoration(
          color: colors.emptyBg,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: colors.muted, size: 32),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.text,
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.faint, fontSize: 14, height: 1.45),
            ),
            if (action != null) ...[
              const SizedBox(height: 22),
              Text(
                action!,
                style: TextStyle(
                  color: colors.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const radius = Radius.circular(24);
    final rect = RRect.fromRectAndRadius(Offset.zero & size, radius);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()..addRRect(rect);
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final dash = metric.extractPath(distance, distance + 4);
        canvas.drawPath(dash, paint);
        distance += 8;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      color != oldDelegate.color;
}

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
    final colors = _ProfileColors.of(context);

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

class _PillButton extends StatelessWidget {
  const _PillButton({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: colors.overlayButton,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.overlayBorder),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: colors.text, size: 16),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: colors.text,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _DarkButton extends StatelessWidget {
  const _DarkButton({required this.icon, this.label});

  final IconData icon;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: colors.chip,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.chipBorder),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: label == null ? 10 : 14,
        vertical: 8,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: colors.muted, size: 16),
          if (label != null) ...[
            const SizedBox(width: 7),
            Text(
              label!,
              style: TextStyle(
                color: colors.muted,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LightButton extends StatelessWidget {
  const _LightButton({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: colors.lightButtonBg,
        borderRadius: BorderRadius.circular(999),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        label,
        style: TextStyle(
          color: colors.lightButtonText,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.overlayButton.withValues(alpha: colors.isDark ? 0.42 : 1),
        border: Border.all(color: colors.overlayBorder),
      ),
      child: Icon(icon, color: colors.muted, size: 18),
    );
  }
}

class _TierBadge extends StatelessWidget {
  const _TierBadge({required this.tier});

  final ProfileCreatorTier tier;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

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

class _InlineMeta extends StatelessWidget {
  const _InlineMeta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: colors.muted, size: 16),
        const SizedBox(width: 5),
        Text(text, style: TextStyle(color: colors.muted, fontSize: 13.5)),
      ],
    );
  }
}

class _OpenToWorkLabel extends StatelessWidget {
  const _OpenToWorkLabel({required this.availability});

  final ProfileAvailability availability;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);
    final color = availability == ProfileAvailability.open
        ? colors.blue
        : const Color(0xFFF59E0B);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(radius: 4, backgroundColor: color),
        const SizedBox(width: 5),
        Text(availability.label, style: TextStyle(color: color, fontSize: 14)),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);
    return Text('•', style: TextStyle(color: colors.muted));
  }
}

class _PostMetric extends StatelessWidget {
  const _PostMetric({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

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

class _PostArtwork extends StatelessWidget {
  const _PostArtwork();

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

class _CoverFallback extends StatelessWidget {
  const _CoverFallback();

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

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback();

  @override
  Widget build(BuildContext context) {
    final colors = _ProfileColors.of(context);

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
