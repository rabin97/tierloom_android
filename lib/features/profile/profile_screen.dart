import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../auth/data/auth_session_store.dart';
import '../auth/data/auth_models.dart';
import '../discover/data/discover_models.dart';
import '../discover/utils/discover_colors.dart';
import '../discover/widgets/discover_header.dart';
import 'brand_profile_view.dart';
import 'data/profile_api_service.dart';
import 'data/profile_models.dart';
import 'utils/profile_colors.dart';
import 'widgets/profile_activity_card.dart';
import 'widgets/profile_hero_card.dart';
import 'widgets/profile_proof_card.dart';
import 'widgets/profile_quick_fit_card.dart';
import 'widgets/profile_services_card.dart';
import 'widgets/profile_shared_widgets.dart';
import 'widgets/profile_toolkit_card.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    this.profileId,
    this.username,
    this.profileType,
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

  final String? profileId;
  final String? username;
  final String? profileType;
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
  String? _accountKey;
  CreatorProfileDetails? _loadedProfile;
  List<CreatorServicePackage> _servicePackages = const [];
  List<CreatorWorkHighlight> _proofItems = const [];

  @override
  void initState() {
    super.initState();
    _accountKey = authSessionStore.accountKey;
    authSessionStore.addListener(_handleAuthSessionChanged);
    _configureRepository();
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget._repository != widget._repository ||
        oldWidget._activityRepository != widget._activityRepository ||
        oldWidget._toolkitRepository != widget._toolkitRepository ||
        oldWidget._servicesRepository != widget._servicesRepository ||
        oldWidget._proofRepository != widget._proofRepository ||
        oldWidget.profileId != widget.profileId ||
        oldWidget.username != widget.username ||
        oldWidget.profileType != widget.profileType) {
      _disposeOwnedRepositories();
      _configureRepository();
    }
  }

  @override
  void dispose() {
    authSessionStore.removeListener(_handleAuthSessionChanged);
    _disposeOwnedRepositories();
    super.dispose();
  }

  void _handleAuthSessionChanged() {
    final nextAccountKey = authSessionStore.accountKey;
    if (nextAccountKey == _accountKey) return;
    _accountKey = nextAccountKey;
    _disposeOwnedRepositories();
    setState(() {
      _loadedProfile = null;
      _servicePackages = const [];
      _proofItems = const [];
      _configureRepository();
    });
  }

  void _disposeOwnedRepositories() {
    if (_ownsRepository) _repository.close();
    if (_ownsActivityRepository) _activityRepository.close();
    if (_ownsToolkitRepository) _toolkitRepository.close();
    if (_ownsServicesRepository) _servicesRepository.close();
    if (_ownsProofRepository) _proofRepository.close();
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
        user: _isOwnerForProfile(profile) ? authSessionStore.user : null,
      ),
    );
    _activityFuture = _loadActivity();
    _toolkitFuture = _profileFuture.then((profile) {
      if (_isCreatorOwnerForProfile(profile)) return _loadToolkit();
      return profile.skills;
    });
    _servicesFuture = _profileFuture.then((profile) {
      if (_isCreatorOwnerForProfile(profile)) return _loadServices();
      _servicePackages = profile.servicePackages;
      return profile.servicePackages;
    });
    _proofFuture = _profileFuture.then((profile) {
      if (_isCreatorOwnerForProfile(profile)) return _loadProof();
      _proofItems = profile.workHighlights;
      return profile.workHighlights;
    });
  }

  bool get _isPublicRequest =>
      _cleanProfileKey(widget.profileId) != null ||
      _cleanProfileKey(widget.username) != null;

  bool get _isRouteOwner {
    if (!_isPublicRequest) return true;
    final user = authSessionStore.user;
    if (user == null) return false;

    final profileId = _cleanProfileKey(widget.profileId);
    return _matchesOwnerIdentity(
      profileType: _normalizedProfileType(widget.profileType),
      profileId: profileId,
      userId: profileId,
      username: _cleanProfileKey(widget.username),
      user: user,
    );
  }

  bool _isOwnerForProfile(CreatorProfileDetails? profile) {
    if (!_isPublicRequest && profile == null) return true;
    final user = authSessionStore.user;
    if (user == null) return false;
    if (profile == null) return _isRouteOwner;
    if (profile.isOwnProfile != null) return profile.isOwnProfile!;

    final profileId = _cleanProfileKey(profile.profileId);
    final userId = _cleanProfileKey(profile.userId);
    final username = _cleanProfileKey(profile.username);
    final hasLoadedIdentity =
        profileId != null || userId != null || username != null;

    if (!hasLoadedIdentity) return _isRouteOwner;

    return _matchesOwnerIdentity(
      profileType: _normalizedProfileType(
        profile.profileType ?? widget.profileType,
      ),
      profileId: profileId,
      userId: userId,
      username: username,
      user: user,
    );
  }

  bool _isCreatorOwnerForProfile(CreatorProfileDetails? profile) =>
      _isOwnerForProfile(profile) &&
      authSessionStore.user?.systemRole == SystemRole.creator;

  bool _isWorkspaceOwnerForProfile(CreatorProfileDetails? profile) {
    final role = authSessionStore.user?.systemRole;
    return _isOwnerForProfile(profile) &&
        (role == SystemRole.brand || role == SystemRole.agency);
  }

  bool _matchesOwnerIdentity({
    required String profileType,
    required String? profileId,
    required String? userId,
    required String? username,
    required AuthUser user,
  }) {
    final userProfileIds = <String?>[];
    final userHandles = <String?>[];

    switch (profileType) {
      case 'BRAND':
        userProfileIds.add(user.brandProfile?.id);
        userHandles.add(user.username);
        break;
      case 'AGENCY':
        userProfileIds.add(user.agencyProfile?.id);
        userHandles.add(user.username);
        break;
      case 'CREATOR':
        userProfileIds.add(user.creatorProfile?.id);
        userHandles.add(user.creatorProfile?.profileSlug ?? user.username);
        break;
      default:
        userProfileIds.addAll([
          user.creatorProfile?.id,
          user.brandProfile?.id,
          user.agencyProfile?.id,
        ]);
        userHandles.addAll([user.username, user.creatorProfile?.profileSlug]);
        break;
    }

    return _matchesAny(userId, [user.id]) ||
        _matchesAny(profileId, userProfileIds) ||
        _matchesAny(username, userHandles);
  }

  bool _matchesAny(String? value, Iterable<String?> candidates) {
    if (value == null) return false;
    return candidates
        .map(_cleanProfileKey)
        .whereType<String>()
        .any((candidate) => candidate == value);
  }

  bool _usesBrandProfile(CreatorProfileDetails? profile) {
    final type = _normalizedProfileType(
      profile?.profileType ?? widget.profileType,
    );
    return _isWorkspaceOwnerForProfile(profile) ||
        type == 'BRAND' ||
        type == 'AGENCY';
  }

  Future<CreatorProfileDetails> _loadProfile() async {
    final profile = _isRouteOwner
        ? await _repository.fetchCurrentCreatorProfile()
        : await _repository.fetchPublicProfile(
            profileId: widget.profileId,
            username: widget.username,
            profileType: widget.profileType,
          );
    _loadedProfile = profile;
    return profile;
  }

  Future<DiscoverFeedPage> _loadActivity() async {
    var username = _isRouteOwner
        ? authSessionStore.user?.username
        : _cleanProfileKey(widget.username);
    if (!_isRouteOwner && (username == null || username.trim().isEmpty)) {
      final profile = await _profileFuture;
      username = profile.username;
    }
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
    if (!_isCreatorOwnerForProfile(_loadedProfile)) return;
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
    if (!_isCreatorOwnerForProfile(_loadedProfile)) return;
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
    final colors = ProfileColors.of(context);
    final discoverColors = DiscoverColors.of(context);
    final fallbackHero = ProfileHeroData.fallback(
      user: _isRouteOwner ? authSessionStore.user : null,
      includeImages: _isRouteOwner && widget._repository == null,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: discoverColors.systemOverlayStyle(
        context,
        navigationBarColor: colors.page,
      ),
      child: Material(
        color: discoverColors.chrome,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              DiscoverHeader(colors: discoverColors),
              Expanded(
                child: ColoredBox(
                  color: colors.page,
                  child: FutureBuilder<CreatorProfileDetails>(
                    future: _profileFuture,
                    builder: (context, profileSnapshot) {
                      final isOwner = _isOwnerForProfile(profileSnapshot.data);

                      if (!isOwner && profileSnapshot.hasError) {
                        return const _PublicProfileUnavailableState();
                      }

                      if (_usesBrandProfile(profileSnapshot.data)) {
                        return BrandProfileView(
                          profileFuture: _profileFuture,
                          activityFuture: _activityFuture,
                          isOwner: isOwner,
                        );
                      }

                      return SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(0, 16, 0, 28),
                        child: Column(
                          children: [
                            FutureBuilder<ProfileHeroData>(
                              future: _heroFuture,
                              builder: (context, snapshot) {
                                return ProfileHeroCard(
                                  data: snapshot.data ?? fallbackHero,
                                  isLoading:
                                      snapshot.connectionState ==
                                      ConnectionState.waiting,
                                  isOwner: isOwner,
                                  onEditProfile: () =>
                                      _showProfileEditorUnavailable(context),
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
                                return ProfileActivityCard(
                                  displayName: displayName,
                                  activityFuture: _activityFuture,
                                  isOwner: isOwner,
                                );
                              },
                            ),
                            const SizedBox(height: 16),
                            ProfileToolkitCard(toolkitFuture: _toolkitFuture),
                            const SizedBox(height: 16),
                            ProfileQuickFitCard(profileFuture: _profileFuture),
                            const SizedBox(height: 16),
                            ProfileServicesCard(
                              servicesFuture: _servicesFuture,
                              onSave: _saveServices,
                              isOwner: isOwner,
                            ),
                            const SizedBox(height: 16),
                            ProfileProofCard(
                              proofFuture: _proofFuture,
                              onSave: _saveProof,
                              isOwner: isOwner,
                            ),
                          ],
                        ),
                      );
                    },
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

class _PublicProfileUnavailableState extends StatelessWidget {
  const _PublicProfileUnavailableState();

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(0, 16, 0, 28),
      child: ProfileSurfaceCard(
        child: ProfileActivityStateMessage(
          icon: Icons.person_off_outlined,
          title: 'Profile unavailable',
          body: 'This profile could not be found or is not public right now.',
        ),
      ),
    );
  }
}

String? _cleanProfileKey(String? value) {
  final normalized = value
      ?.trim()
      .replaceFirst(RegExp(r'^@'), '')
      .toLowerCase();
  return normalized == null || normalized.isEmpty ? null : normalized;
}

String _normalizedProfileType(String? value) =>
    value?.trim().toUpperCase() ?? '';

void _showProfileEditorUnavailable(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Profile editor'),
      content: const Text(
        'Profile hero editing is not available in the mobile app yet.',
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
