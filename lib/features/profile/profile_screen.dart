import 'package:flutter/material.dart';

import '../auth/data/auth_session_store.dart';
import '../discover/data/discover_models.dart';
import '../discover/utils/discover_colors.dart';
import '../discover/widgets/discover_header.dart';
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
        oldWidget._proofRepository != widget._proofRepository ||
        oldWidget.profileId != widget.profileId ||
        oldWidget.username != widget.username ||
        oldWidget.profileType != widget.profileType) {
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
        user: _isOwner ? authSessionStore.user : null,
      ),
    );
    _activityFuture = _loadActivity();
    _toolkitFuture = _isOwner
        ? _loadToolkit()
        : _profileFuture.then((profile) => profile.skills);
    _servicesFuture = _isOwner
        ? _loadServices()
        : _profileFuture.then((profile) {
            _servicePackages = profile.servicePackages;
            return profile.servicePackages;
          });
    _proofFuture = _isOwner
        ? _loadProof()
        : _profileFuture.then((profile) {
            _proofItems = profile.workHighlights;
            return profile.workHighlights;
          });
  }

  bool get _isPublicRequest =>
      _cleanProfileKey(widget.profileId) != null ||
      _cleanProfileKey(widget.username) != null;

  bool get _isOwner {
    if (!_isPublicRequest) return true;
    final user = authSessionStore.user;
    if (user == null) return false;

    final profileId = _cleanProfileKey(widget.profileId);
    final username = _cleanProfileKey(widget.username);
    final userId = _cleanProfileKey(user.id);
    final userName = _cleanProfileKey(user.username);
    final creatorProfileId = _cleanProfileKey(user.creatorProfile?.id);
    final brandProfileId = _cleanProfileKey(user.brandProfile?.id);
    final agencyProfileId = _cleanProfileKey(user.agencyProfile?.id);

    return (profileId != null &&
            (profileId == userId ||
                profileId == creatorProfileId ||
                profileId == brandProfileId ||
                profileId == agencyProfileId)) ||
        (username != null && username == userName);
  }

  Future<CreatorProfileDetails> _loadProfile() {
    if (_isOwner) return _repository.fetchCurrentCreatorProfile();
    return _repository.fetchPublicProfile(
      profileId: widget.profileId,
      username: widget.username,
      profileType: widget.profileType,
    );
  }

  Future<DiscoverFeedPage> _loadActivity() async {
    var username = _isOwner
        ? authSessionStore.user?.username
        : _cleanProfileKey(widget.username);
    if (!_isOwner && (username == null || username.trim().isEmpty)) {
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
    if (!_isOwner) return;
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
    if (!_isOwner) return;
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
    final fallbackHero = ProfileHeroData.fallback(
      user: _isOwner ? authSessionStore.user : null,
      includeImages: _isOwner && widget._repository == null,
    );

    return Material(
      color: colors.page,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DiscoverHeader(colors: DiscoverColors.of(context)),
            Expanded(
              child: FutureBuilder<CreatorProfileDetails>(
                future: _profileFuture,
                builder: (context, profileSnapshot) {
                  if (!_isOwner && profileSnapshot.hasError) {
                    return const _PublicProfileUnavailableState();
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
                              isOwner: _isOwner,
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
                              isOwner: _isOwner,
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
                          isOwner: _isOwner,
                        ),
                        const SizedBox(height: 16),
                        ProfileProofCard(
                          proofFuture: _proofFuture,
                          onSave: _saveProof,
                          isOwner: _isOwner,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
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
