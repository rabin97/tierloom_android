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
import 'widgets/profile_toolkit_card.dart';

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
    final colors = ProfileColors.of(context);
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
                        return ProfileHeroCard(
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
                        return ProfileActivityCard(
                          displayName: displayName,
                          activityFuture: _activityFuture,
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
                    ),
                    const SizedBox(height: 16),
                    ProfileProofCard(
                      proofFuture: _proofFuture,
                      onSave: _saveProof,
                    ),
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
