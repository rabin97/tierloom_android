import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter/services.dart';
import 'core/platform/app_link_service.dart';
import 'core/network/api_exception.dart';
import 'core/providers/theme_provider.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_spacing.dart';
import 'core/theme/app_text_styles.dart';
import 'core/theme/app_theme.dart';
import 'core/ui/app_text_scale_boundary.dart';
import 'features/auth/data/auth_models.dart';
import 'features/auth/data/auth_api_service.dart';
import 'features/auth/data/auth_session_store.dart';
import 'features/auth/data/token_refresher.dart';
import 'features/auth/login_screen.dart';
import 'features/campaigns/campaigns_screen.dart';
import 'features/create/instagram_post_creator_screen.dart';
import 'features/discover/data/discover_api_service.dart';
import 'features/discover/data/discover_models.dart';
import 'features/discover/utils/discover_colors.dart';
import 'features/discover/utils/discover_share_links.dart';
import 'features/discover/discover_screen.dart';
import 'features/discover/widgets/discover_header.dart';
import 'features/messaging/messaging_screen.dart';
import 'features/notifications/notifications_screen.dart';
import 'features/premium/screens/premium_upgrade_screen.dart';
import 'features/profile/data/profile_api_service.dart';
import 'features/profile/data/profile_models.dart';
import 'features/profile/profile_screen.dart';
import 'features/settings/screens/settings_screen.dart';
import 'features/spotlight/data/reel_models.dart';
import 'features/spotlight/screens/spotlight_screen.dart';
import 'features/spotlight/utils/reel_share_links.dart';
import 'features/wallet/screens/wallet_screen.dart';
import 'features/workspace/utils/workspace_helpers.dart';
import 'features/workspace/workspace_screen.dart';

// ── App-level ThemeProvider ─────────────────────────────────────────────────
// In a production app this is typically injected via a DI framework
// (get_it, riverpod, etc.). Top-level singleton keeps bootstrap minimal.
final ThemeProvider themeProvider = ThemeProvider();
final RouteObserver<PageRoute<dynamic>> tierloomRouteObserver =
    RouteObserver<PageRoute<dynamic>>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TierloomApp());
}

// ─────────────────────────────────────────────────────────────────────────────
// App Root
// ─────────────────────────────────────────────────────────────────────────────

class TierloomApp extends StatefulWidget {
  const TierloomApp({super.key});

  @override
  State<TierloomApp> createState() => _TierloomAppState();
}

class _TierloomAppState extends State<TierloomApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _appLinks = const AppLinkService();
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    tokenRefresher.onSessionExpired = _handleSessionExpired;
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleInitialLink());
    _linkSubscription = _appLinks.uriStream.listen(_handleLink);
  }

  @override
  void dispose() {
    if (tokenRefresher.onSessionExpired == _handleSessionExpired) {
      tokenRefresher.onSessionExpired = null;
    }
    _linkSubscription?.cancel();
    super.dispose();
  }

  void _handleSessionExpired() {
    _navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _handleInitialLink() async {
    final uri = await _appLinks.initialUri();
    if (uri != null) _handleLink(uri);
  }

  void _handleLink(Uri uri) {
    final reelId = reelIdFromShareUri(uri);
    if (reelId != null) {
      final navigator = _navigatorKey.currentState;
      if (navigator == null) return;

      navigator.pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => TierloomShell(initialSpotlightReelId: reelId),
        ),
        (_) => false,
      );
      return;
    }

    final postId = discoverPostIdFromShareUri(uri);
    if (postId == null) return;

    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;

    navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => TierloomShell(initialDiscoverPostId: postId),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeProvider,
      builder: (context, _) {
        return MaterialApp(
          navigatorKey: _navigatorKey,
          navigatorObservers: [tierloomRouteObserver],
          title: 'Tierloom',
          debugShowCheckedModeBanner: false,

          // Light / Dark ThemeData built from Tierloom brand tokens.
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,

          // ThemeMode.system by default — follows device appearance setting.
          // Call themeProvider.setThemeMode() anywhere to override at runtime.
          themeMode: themeProvider.themeMode,
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            FlutterQuillLocalizations.delegate,
          ],
          supportedLocales: FlutterQuillLocalizations.supportedLocales,
          builder: (context, child) {
            return AppTextScaleBoundary(
              child: child ?? const SizedBox.shrink(),
            );
          },

          home: const _AuthBootstrapScreen(),
          routes: {'/home': (_) => const TierloomShell()},
        );
      },
    );
  }
}

class _AuthBootstrapScreen extends StatefulWidget {
  const _AuthBootstrapScreen();

  @override
  State<_AuthBootstrapScreen> createState() => _AuthBootstrapScreenState();
}

class _AuthBootstrapScreenState extends State<_AuthBootstrapScreen> {
  late final AuthApiService _authApi = AuthApiService();

  @override
  void initState() {
    super.initState();
    _restore();
  }

  @override
  void dispose() {
    _authApi.close();
    super.dispose();
  }

  Future<void> _restore() async {
    final storedSession = await authSessionStore.readStoredSession();
    if (!mounted) return;

    if (storedSession == null) {
      _openLogin();
      return;
    }

    try {
      final session = await _authApi.restoreSession(storedSession);
      if (!mounted) return;
      authSessionStore.setSession(session);
      _openHome();
    } catch (error) {
      if (!mounted) return;
      if (error is ApiException && error.isUnauthorized) {
        await authSessionStore.clear();
        if (!mounted) return;
        _openLogin();
        return;
      }

      authSessionStore.setSession(storedSession, persist: false);
      _openHome();
    }
  }

  void _openLogin() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    );
  }

  void _openHome() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const TierloomShell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator(strokeWidth: 2)),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Navigation Shell
// ─────────────────────────────────────────────────────────────────────────────

class TierloomShell extends StatefulWidget {
  const TierloomShell({
    super.key,
    this.initialDiscoverPostId,
    this.initialSpotlightReelId,
  });

  final String? initialDiscoverPostId;
  final String? initialSpotlightReelId;

  @override
  State<TierloomShell> createState() => _TierloomShellState();
}

class _TierloomShellState extends State<TierloomShell> with RouteAware {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _discoverActionController = DiscoverActionController();
  int _selectedIndex = 0;
  _ProfileMenuDestination? _menuDestination;
  String? _discoverPostId;
  String? _spotlightReelId;
  bool _isInboxOpen = false;
  bool _isDiscoverChromeVisible = true;
  bool _isRouteVisible = true;
  String? _accountKey;

  @override
  void initState() {
    super.initState();
    _accountKey = authSessionStore.accountKey;
    authSessionStore.addListener(_handleAuthSessionChanged);
    _discoverPostId = widget.initialDiscoverPostId;
    _spotlightReelId = widget.initialSpotlightReelId;
    if (_spotlightReelId != null) _selectedIndex = 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      tierloomRouteObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    authSessionStore.removeListener(_handleAuthSessionChanged);
    tierloomRouteObserver.unsubscribe(this);
    _discoverActionController.dispose();
    super.dispose();
  }

  void _handleAuthSessionChanged() {
    final nextAccountKey = authSessionStore.accountKey;
    if (nextAccountKey == _accountKey) return;
    setState(() {
      _accountKey = nextAccountKey;
      _selectedIndex = 0;
      _menuDestination = null;
      _discoverPostId = null;
      _spotlightReelId = null;
      _isInboxOpen = false;
      _isDiscoverChromeVisible = true;
    });
  }

  @override
  void didPushNext() {
    setState(() => _isRouteVisible = false);
  }

  @override
  void didPopNext() {
    setState(() => _isRouteVisible = true);
  }

  @override
  Widget build(BuildContext context) {
    final destinations = _destinationsFor(authSessionStore.user);
    final isSpotlightActive = _selectedIndex == 1 && _menuDestination == null;

    return PopScope<void>(
      canPop: !_hasShellBackTarget,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleShellBack();
      },
      child: Scaffold(
        key: _scaffoldKey,
        appBar: null,
        drawer: _ProfileMenuDrawer(
          key: ValueKey('profile-menu-${_accountKey ?? 'signed-out'}'),
          activeDestination: _activeProfileDestination,
          onDestinationSelected: _handleProfileMenuSelection,
        ),
        body: KeyedSubtree(
          key: ValueKey('shell-body-${_accountKey ?? 'signed-out'}'),
          child: _body,
        ),
        floatingActionButton: null,
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        bottomNavigationBar: ClipRect(
          child: AnimatedAlign(
            alignment: Alignment.topCenter,
            heightFactor: _shouldShowBottomNavigation ? 1 : 0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: NavigationBarTheme(
              data: isSpotlightActive
                  ? NavigationBarThemeData(
                      backgroundColor: Colors.black,
                      indicatorColor: Colors.transparent,
                      iconTheme: WidgetStateProperty.resolveWith(
                        (states) => IconThemeData(
                          color: states.contains(WidgetState.selected)
                              ? Colors.white
                              : Colors.white70,
                          size: states.contains(WidgetState.selected) ? 32 : 30,
                        ),
                      ),
                      labelTextStyle: WidgetStateProperty.resolveWith(
                        (states) => AppTextStyles.labelSmall.copyWith(
                          color: states.contains(WidgetState.selected)
                              ? Colors.white
                              : Colors.white70,
                          letterSpacing: 0,
                        ),
                      ),
                    )
                  : NavigationBarThemeData(
                      indicatorColor: Colors.transparent,
                      iconTheme: WidgetStateProperty.resolveWith(
                        (states) => IconThemeData(
                          color: states.contains(WidgetState.selected)
                              ? AppColors.secondary
                              : AppColors.textSecondaryDark,
                          size: states.contains(WidgetState.selected) ? 32 : 30,
                        ),
                      ),
                      labelTextStyle: WidgetStateProperty.resolveWith(
                        (states) => AppTextStyles.labelSmall.copyWith(
                          color: states.contains(WidgetState.selected)
                              ? AppColors.secondary
                              : AppColors.textSecondaryDark,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
              child: NavigationBar(
                height: 56,
                selectedIndex: _selectedIndex,
                onDestinationSelected: _handleBottomDestinationSelected,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
                destinations: destinations,
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool get _hasShellBackTarget =>
      _menuDestination != null ||
      _isInboxOpen ||
      _discoverPostId != null ||
      _spotlightReelId != null ||
      _selectedIndex != 0;

  void _handleShellBack() {
    if (_isInboxOpen) {
      setState(() => _isInboxOpen = false);
      return;
    }

    if (_menuDestination != null) {
      setState(() => _menuDestination = null);
      return;
    }

    if (_discoverPostId != null) {
      setState(() => _discoverPostId = null);
      return;
    }

    if (_spotlightReelId != null) {
      setState(() => _spotlightReelId = null);
      return;
    }

    if (_selectedIndex != 0) {
      setState(() {
        _selectedIndex = 0;
        _isDiscoverChromeVisible = true;
      });
    }
  }

  bool get _shouldShowBottomNavigation =>
      _menuDestination == _ProfileMenuDestination.wallet ||
          _menuDestination == _ProfileMenuDestination.premium ||
          _menuDestination == _ProfileMenuDestination.settings
      ? false
      : _selectedIndex != 0 ||
            _menuDestination != null ||
            _isDiscoverChromeVisible;

  _ProfileMenuDestination get _activeProfileDestination {
    if (_menuDestination != null) {
      return _menuDestination!;
    }
    return _ProfileMenuDestination.none;
  }

  void _handleBottomDestinationSelected(int index) {
    setState(() {
      _selectedIndex = index;
      _menuDestination = null;
      _isInboxOpen = false;
      _isDiscoverChromeVisible = true;
      if (index == 0) _discoverPostId = null;
      if (index != 1) _spotlightReelId = null;
    });
  }

  void _handleProfileMenuSelection(_ProfileMenuDestination destination) {
    Navigator.of(context).pop();
    setState(() {
      _menuDestination = destination;
      _isInboxOpen = false;
      _isDiscoverChromeVisible = true;
    });
  }

  Widget _pageForIndex(int index) {
    switch (index) {
      case 0:
        return DiscoverScreen(
          singlePostId: _discoverPostId,
          onChromeVisibilityChanged: _handleDiscoverChromeVisibilityChanged,
          actionController: _discoverActionController,
          onOpenInbox: _openInbox,
          onCreate: _openDiscoverComposer,
        );
      case 1:
        return SpotlightScreen(
          initialReelId: _spotlightReelId,
          isVisible: _isRouteVisible,
          onCreate: _openInstagramPostCreator,
        );
      case 2:
        return isWorkspaceRole(authSessionStore.user?.systemRole)
            ? const WorkspaceScreen()
            : const CampaignsScreen();
      case 3:
        return const NotificationsScreen();
    }
    return DiscoverScreen(
      singlePostId: _discoverPostId,
      onChromeVisibilityChanged: _handleDiscoverChromeVisibilityChanged,
      actionController: _discoverActionController,
      onOpenInbox: _openInbox,
      onCreate: _openDiscoverComposer,
    );
  }

  List<NavigationDestination> _destinationsFor(AuthUser? user) {
    final hasWorkspace = isWorkspaceRole(user?.systemRole);
    return [
      const NavigationDestination(
        icon: Icon(Icons.explore_outlined),
        selectedIcon: Icon(Icons.explore),
        label: 'Discover',
      ),
      const NavigationDestination(
        icon: Icon(Icons.play_circle_outline_rounded),
        selectedIcon: Icon(Icons.play_circle_fill_rounded),
        label: 'Spotlight',
      ),
      NavigationDestination(
        icon: Icon(
          hasWorkspace
              ? Icons.business_center_outlined
              : Icons.campaign_outlined,
        ),
        selectedIcon: Icon(
          hasWorkspace ? Icons.business_center : Icons.campaign,
        ),
        label: hasWorkspace ? 'Workspace' : 'Campaigns',
      ),
      const NavigationDestination(
        icon: Icon(Icons.notifications_none_rounded),
        selectedIcon: Icon(Icons.notifications_rounded),
        label: 'Notifications',
      ),
    ];
  }

  void _handleDiscoverChromeVisibilityChanged(bool visible) {
    if (_isDiscoverChromeVisible == visible) return;
    setState(() => _isDiscoverChromeVisible = visible);
  }

  void _openInbox() {
    setState(() {
      _isInboxOpen = true;
      _menuDestination = null;
      _isDiscoverChromeVisible = true;
    });
  }

  void _openDiscoverComposer() {
    if (_selectedIndex == 0 && _menuDestination == null && !_isInboxOpen) {
      _discoverActionController.openPostComposer();
      return;
    }

    setState(() {
      _selectedIndex = 0;
      _menuDestination = null;
      _isInboxOpen = false;
      _isDiscoverChromeVisible = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _discoverActionController.openPostComposer();
    });
  }

  Future<void> _openInstagramPostCreator() async {
    final repository = DiscoverApiService();
    try {
      final result = await Navigator.of(context).push<Object>(
        MaterialPageRoute<Object>(
          builder: (_) => InstagramPostCreatorScreen(
            repository: repository,
            publishTarget: CreatorPublishTarget.spotlightReel,
          ),
        ),
      );
      if (!mounted || result == null) return;
      if (result is SpotlightReel) {
        setState(() {
          _selectedIndex = 1;
          _menuDestination = null;
          _isInboxOpen = false;
          _isDiscoverChromeVisible = true;
          _spotlightReelId = result.id;
          _discoverPostId = null;
        });
        return;
      }
      if (result is DiscoverPost) {
        setState(() {
          _selectedIndex = 0;
          _menuDestination = null;
          _isInboxOpen = false;
          _isDiscoverChromeVisible = true;
          _spotlightReelId = null;
          _discoverPostId = result.id;
        });
      }
    } finally {
      repository.close();
    }
  }

  Widget get _body {
    if (_isInboxOpen) {
      return InboxScreen(onBack: () => setState(() => _isInboxOpen = false));
    }

    final destination = _menuDestination;
    if (destination == null) return _pageForIndex(_selectedIndex);
    if (destination == _ProfileMenuDestination.profile) {
      return const ProfileScreen();
    }
    if (destination == _ProfileMenuDestination.wallet) {
      return WalletScreen(
        onBack: () => setState(() => _menuDestination = null),
      );
    }
    if (destination == _ProfileMenuDestination.premium) {
      return PremiumUpgradeScreen(
        onBack: () => setState(() => _menuDestination = null),
      );
    }
    if (destination == _ProfileMenuDestination.settings) {
      return SettingsScreen(
        themeController: themeProvider,
        onBack: () => setState(() => _menuDestination = null),
        onOpenProfile: () =>
            setState(() => _menuDestination = _ProfileMenuDestination.profile),
        onOpenWallet: () =>
            setState(() => _menuDestination = _ProfileMenuDestination.wallet),
        onOpenPremium: () =>
            setState(() => _menuDestination = _ProfileMenuDestination.premium),
        onSignedOut: _openLoginAfterSessionEnd,
      );
    }
    return _ProfileMenuPage(destination: destination);
  }

  void _openLoginAfterSessionEnd() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }
}

enum _ProfileMenuDestination { none, profile, wallet, premium, settings }

class _ProfileMenuDrawer extends StatefulWidget {
  const _ProfileMenuDrawer({
    super.key,
    required this.activeDestination,
    required this.onDestinationSelected,
  });

  final _ProfileMenuDestination activeDestination;
  final ValueChanged<_ProfileMenuDestination> onDestinationSelected;

  @override
  State<_ProfileMenuDrawer> createState() => _ProfileMenuDrawerState();
}

class _ProfileMenuDrawerState extends State<_ProfileMenuDrawer> {
  late final ProfileRepository _profileRepository;
  late final ProfileAccountMetricsRepository _metricsRepository;
  late Future<_AccountMenuData> _accountFuture;
  String? _accountKey;

  @override
  void initState() {
    super.initState();
    _accountKey = authSessionStore.accountKey;
    authSessionStore.addListener(_handleAuthSessionChanged);
    _profileRepository = ProfileApiService();
    _metricsRepository = ProfileAccountMetricsApiService();
    _accountFuture = _loadAccountData();
  }

  @override
  void dispose() {
    authSessionStore.removeListener(_handleAuthSessionChanged);
    _profileRepository.close();
    _metricsRepository.close();
    super.dispose();
  }

  void _handleAuthSessionChanged() {
    final nextAccountKey = authSessionStore.accountKey;
    if (nextAccountKey == _accountKey) return;
    setState(() {
      _accountKey = nextAccountKey;
      _accountFuture = _loadAccountData();
    });
  }

  Future<_AccountMenuData> _loadAccountData() async {
    final results = await Future.wait<Object?>([
      _loadProfile(),
      _loadProfileViewState(),
    ]);

    return _AccountMenuData(
      profile: results[0] as CreatorProfileDetails?,
      viewState: results[1] as ProfileViewState?,
    );
  }

  Future<CreatorProfileDetails?> _loadProfile() async {
    try {
      return await _profileRepository.fetchCurrentCreatorProfile();
    } catch (_) {
      return null;
    }
  }

  Future<ProfileViewState?> _loadProfileViewState() async {
    try {
      return await _metricsRepository.fetchCurrentProfileViewState();
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = authSessionStore.user;
    final width = math.min(MediaQuery.sizeOf(context).width * 0.86, 430.0);
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final surface = isDark ? AppColors.backgroundDark : const Color(0xFFF8FAFC);
    final chrome = isDark ? const Color(0xFF0A1220) : AppColors.white;
    final border = isDark ? const Color(0x1FFFFFFF) : const Color(0xFFE2E8F0);
    final text = isDark ? AppColors.textPrimaryDark : const Color(0xFF0F172A);
    final muted = isDark ? AppColors.textTertiaryDark : const Color(0xFF64748B);

    return FutureBuilder<_AccountMenuData>(
      future: _accountFuture,
      builder: (context, snapshot) {
        final account = snapshot.data;
        final profile = account?.profile;
        final metrics = ProfileAccountMetrics.from(
          profile: profile,
          viewState: account?.viewState,
        );
        final isLoading = snapshot.connectionState == ConnectionState.waiting;
        final name = _displayNameFor(user, profile: profile);
        final username = _drawerUsernameFor(user, profile);
        final bio = _drawerBioFor(user, profile);
        final avatar = _avatarImageFor(user, profile);

        return Drawer(
          width: width,
          backgroundColor: chrome,
          elevation: 0,
          shape: const RoundedRectangleBorder(),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(22, 10, 12, 10),
                  decoration: BoxDecoration(
                    color: chrome,
                    border: Border(bottom: BorderSide(color: border)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Account',
                          style: AppTextStyles.titleLarge.copyWith(
                            color: text,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        tooltip: 'Close menu',
                        icon: Icon(Icons.close_rounded, color: muted, size: 28),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ColoredBox(
                    color: surface,
                    child: Column(
                      children: [
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
                            children: [
                              _ProfileSummaryCard(
                                name: name.isEmpty ? 'Tierloom account' : name,
                                username: username,
                                bio: bio,
                                avatar: avatar,
                                initials: _initialsFor(user, profile: profile),
                                border: border,
                                surface: chrome,
                                text: text,
                                muted: muted,
                                isLoading: isLoading,
                                onTap: () => widget.onDestinationSelected(
                                  _ProfileMenuDestination.profile,
                                ),
                              ),
                              const SizedBox(height: 14),
                              _ProfileStatsCard(
                                border: border,
                                surface: chrome,
                                muted: muted,
                                text: text,
                                metrics: metrics,
                                isLoading: isLoading,
                              ),
                              const SizedBox(height: 18),
                              _ProfileActionTile(
                                title: 'Wallet',
                                subtitle: 'View balance and transactions',
                                icon: Icons.account_balance_wallet_outlined,
                                active:
                                    widget.activeDestination ==
                                    _ProfileMenuDestination.wallet,
                                border: border,
                                surface: chrome,
                                text: text,
                                muted: muted,
                                accent: AppColors.secondary,
                                onTap: () => widget.onDestinationSelected(
                                  _ProfileMenuDestination.wallet,
                                ),
                              ),
                              const SizedBox(height: 12),
                              _ProfileActionTile(
                                title: 'Premium',
                                subtitle:
                                    'Upgrade discovery, outreach, and media kit access',
                                icon: Icons.workspace_premium_outlined,
                                active:
                                    widget.activeDestination ==
                                    _ProfileMenuDestination.premium,
                                border: border,
                                surface: chrome,
                                text: text,
                                muted: muted,
                                accent: AppColors.secondary,
                                onTap: () => widget.onDestinationSelected(
                                  _ProfileMenuDestination.premium,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _BottomSettingsOption(
                          border: border,
                          active:
                              widget.activeDestination ==
                              _ProfileMenuDestination.settings,
                          text: text,
                          muted: muted,
                          onTap: () => widget.onDestinationSelected(
                            _ProfileMenuDestination.settings,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AccountMenuData {
  const _AccountMenuData({required this.profile, required this.viewState});

  final CreatorProfileDetails? profile;
  final ProfileViewState? viewState;
}

class _ProfileSummaryCard extends StatelessWidget {
  const _ProfileSummaryCard({
    required this.name,
    required this.username,
    required this.bio,
    required this.avatar,
    required this.initials,
    required this.border,
    required this.surface,
    required this.text,
    required this.muted,
    required this.isLoading,
    required this.onTap,
  });

  final String name;
  final String username;
  final String bio;
  final ImageProvider? avatar;
  final String initials;
  final Color border;
  final Color surface;
  final Color text;
  final Color muted;
  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 31,
                backgroundColor: AppColors.secondary,
                backgroundImage: avatar,
                child: avatar == null
                    ? Text(
                        initials,
                        style: AppTextStyles.titleMedium.copyWith(
                          color: const Color(0xFF08111C),
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleLarge.copyWith(
                        color: text,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0,
                        height: 1.15,
                      ),
                    ),
                    if (username.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: muted,
                          letterSpacing: 0,
                          height: 1.2,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      bio.isNotEmpty
                          ? bio
                          : isLoading
                          ? 'Loading profile bio...'
                          : 'Add a bio to introduce your profile.',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: muted.withValues(alpha: 0.9),
                        letterSpacing: 0,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: muted, size: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileStatsCard extends StatelessWidget {
  const _ProfileStatsCard({
    required this.border,
    required this.surface,
    required this.muted,
    required this.text,
    required this.metrics,
    required this.isLoading,
  });

  final Color border;
  final Color surface;
  final Color muted;
  final Color text;
  final ProfileAccountMetrics metrics;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final items = [
      _ProfileStatData(
        label: 'Profile Views',
        value: _formatMetric(metrics.profileViews),
        color: text,
      ),
      _ProfileStatData(
        label: 'Creator Reach',
        value: _formatMetric(metrics.reach),
        color: text,
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var index = 0; index < items.length; index++) ...[
              Expanded(
                child: _ProfileStat(
                  label: items[index].label,
                  value: isLoading ? '--' : items[index].value,
                  valueColor: items[index].color,
                  muted: muted,
                ),
              ),
              if (index != items.length - 1)
                VerticalDivider(width: 1, color: border),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProfileStatData {
  const _ProfileStatData({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.muted,
  });

  final String label;
  final String value;
  final Color valueColor;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: muted,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            textAlign: TextAlign.center,
            style: AppTextStyles.titleMedium.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w900,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileActionTile extends StatelessWidget {
  const _ProfileActionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.active,
    required this.border,
    required this.surface,
    required this.text,
    required this.muted,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool active;
  final Color border;
  final Color surface;
  final Color text;
  final Color muted;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeBg = accent.withValues(alpha: 0.1);

    return Material(
      color: active ? activeBg : surface,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: active ? accent : border),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: activeBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 23, color: active ? accent : muted),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleMedium.copyWith(
                        color: text,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: muted,
                        letterSpacing: 0,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: active ? accent : muted,
                size: 26,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomSettingsOption extends StatelessWidget {
  const _BottomSettingsOption({
    required this.border,
    required this.active,
    required this.text,
    required this.muted,
    required this.onTap,
  });

  final Color border;
  final bool active;
  final Color text;
  final Color muted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary;
    final bottomPadding = math.max(
      16.0,
      MediaQuery.paddingOf(context).bottom + 10,
    );

    return Material(
      color: AppColors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.fromLTRB(24, 14, 18, bottomPadding),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: border)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.settings_outlined,
                color: active ? accent : muted,
                size: 23,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  'Settings',
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: active ? accent : text,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: active ? accent : muted,
                size: 26,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileMenuPage extends StatelessWidget {
  const _ProfileMenuPage({required this.destination});

  final _ProfileMenuDestination destination;

  @override
  Widget build(BuildContext context) {
    final meta = _ProfileMenuPageMeta.from(destination);
    final colors = DiscoverColors.of(context);
    final theme = Theme.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: colors.systemOverlayStyle(
        context,
        navigationBarColor: theme.scaffoldBackgroundColor,
      ),
      child: Material(
        color: colors.chrome,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              DiscoverHeader(colors: colors),
              Expanded(
                child: ColoredBox(
                  color: theme.scaffoldBackgroundColor,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.pagePadding),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                meta.icon,
                                size: 44,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                meta.title,
                                style: theme.textTheme.titleLarge,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                meta.body,
                                style: theme.textTheme.bodyMedium,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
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

class _ProfileMenuPageMeta {
  const _ProfileMenuPageMeta({
    required this.title,
    required this.body,
    required this.icon,
  });

  final String title;
  final String body;
  final IconData icon;

  factory _ProfileMenuPageMeta.from(_ProfileMenuDestination destination) {
    switch (destination) {
      case _ProfileMenuDestination.wallet:
        return const _ProfileMenuPageMeta(
          title: 'Wallet',
          body:
              'Track available earnings, pending payouts, and transaction history from here.',
          icon: Icons.account_balance_wallet_outlined,
        );
      case _ProfileMenuDestination.settings:
        return const _ProfileMenuPageMeta(
          title: 'Settings',
          body:
              'Manage account preferences, sign-in security, notifications, and privacy controls.',
          icon: Icons.settings_outlined,
        );
      case _ProfileMenuDestination.premium:
        return const _ProfileMenuPageMeta(
          title: 'Premium',
          body:
              'Upgrade your creator profile with discovery boosts, outreach tools, and brand-building features.',
          icon: Icons.workspace_premium_outlined,
        );
      case _ProfileMenuDestination.profile:
      case _ProfileMenuDestination.none:
        return const _ProfileMenuPageMeta(
          title: 'Profile',
          body: 'View your creator profile and collaboration proof.',
          icon: Icons.person_outline_rounded,
        );
    }
  }
}

String _displayNameFor(AuthUser? user, {CreatorProfileDetails? profile}) {
  final profileName = profile?.displayName?.trim() ?? '';
  if (profileName.isNotEmpty) return profileName;
  final brandName = user?.brandProfile?.companyName?.trim() ?? '';
  if (brandName.isNotEmpty) return brandName;
  final agencyName = user?.agencyProfile?.agencyName?.trim() ?? '';
  if (agencyName.isNotEmpty) return agencyName;
  final displayName = user?.displayName.trim() ?? '';
  if (displayName.isNotEmpty) return displayName;
  final username = user?.username.trim() ?? '';
  if (username.isNotEmpty) return username;
  return '';
}

ImageProvider? _avatarImageFor(AuthUser? user, CreatorProfileDetails? profile) {
  final url = profile?.avatarUrl?.trim().isNotEmpty == true
      ? profile!.avatarUrl!.trim()
      : user?.avatarUrl?.trim();
  if (url == null || url.isEmpty) return null;
  return NetworkImage(url);
}

String _initialsFor(AuthUser? user, {CreatorProfileDetails? profile}) {
  final name = _displayNameFor(user, profile: profile);
  if (name.isNotEmpty) {
    final parts = name.split(RegExp(r'\s+'));
    return parts.take(2).map((part) => part[0].toUpperCase()).join();
  }
  final username = user?.username.trim() ?? '';
  if (username.isNotEmpty) {
    return username.substring(0, math.min(username.length, 2)).toUpperCase();
  }
  return 'TL';
}

String _drawerBioFor(AuthUser? user, CreatorProfileDetails? profile) {
  final bio = _cleanDrawerBio(profile?.bio);
  if (bio.isNotEmpty) return bio;
  final headline = _cleanDrawerBio(profile?.headline);
  if (headline.isNotEmpty) return headline;
  final profileSlug =
      profile?.username?.trim() ??
      user?.creatorProfile?.profileSlug?.trim() ??
      '';
  if (profileSlug.isNotEmpty) return '@$profileSlug';
  final username = user?.username.trim() ?? '';
  if (username.isNotEmpty) return '@$username';
  return '';
}

String _drawerUsernameFor(AuthUser? user, CreatorProfileDetails? profile) {
  final username =
      profile?.username?.trim() ??
      user?.creatorProfile?.profileSlug?.trim() ??
      user?.username.trim() ??
      '';
  if (username.isEmpty) return '';
  return username.startsWith('@') ? username : '@$username';
}

String _cleanDrawerBio(String? value) {
  final clean = value
      ?.replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (clean == null || clean.isEmpty) return '';
  if (clean.startsWith('{') || clean.startsWith('[')) return '';
  return clean;
}

String _formatMetric(num? value) {
  final number = value ?? 0;
  if (number >= 1000000) {
    return '${(number / 1000000).toStringAsFixed(number >= 10000000 ? 0 : 1)}M';
  }
  if (number >= 1000) {
    return '${(number / 1000).toStringAsFixed(number >= 10000 ? 0 : 1)}K';
  }
  return number.truncate().toString();
}

// ─────────────────────────────────────────────────────────────────────────────
// Design System Preview Page
// Demonstrates Tierloom tokens applied end-to-end.
// Replace with your feature screens once the design system is integrated.
// ─────────────────────────────────────────────────────────────────────────────

// ignore: unused_element
class _DesignSystemPreviewPage extends StatelessWidget {
  const _DesignSystemPreviewPage();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isLight = theme.brightness == Brightness.light;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.pagePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Brand Color Palette ──────────────────────────────────────
          Text('Color Tokens', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _ColorSwatch(label: 'Primary', color: cs.primary),
              _ColorSwatch(label: 'Secondary', color: cs.secondary),
              _ColorSwatch(label: 'Tertiary', color: cs.tertiary),
              _ColorSwatch(
                label: 'PrimaryContainer',
                color: cs.primaryContainer,
              ),
              _ColorSwatch(label: 'Surface', color: cs.surface),
              _ColorSwatch(
                label: 'SurfaceHigh',
                color: cs.surfaceContainerHighest,
              ),
              _ColorSwatch(label: 'Error', color: cs.error),
              _ColorSwatch(label: 'Outline', color: cs.outline),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),

          // ── Typography ───────────────────────────────────────────────
          Text('Typography', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          ..._typographyRows(theme),

          const SizedBox(height: AppSpacing.lg),

          // ── Buttons ──────────────────────────────────────────────────
          Text('Buttons', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              ElevatedButton(onPressed: () {}, child: const Text('Elevated')),
              FilledButton(onPressed: () {}, child: const Text('Filled')),
              OutlinedButton(onPressed: () {}, child: const Text('Outlined')),
              TextButton(onPressed: () {}, child: const Text('Text')),
              ElevatedButton(onPressed: null, child: const Text('Disabled')),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),

          // ── Input Fields ─────────────────────────────────────────────
          Text('Input', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          const TextField(
            decoration: InputDecoration(
              labelText: 'Creator name',
              hintText: 'Search creators...',
              prefixIcon: Icon(Icons.search),
              suffixIcon: Icon(Icons.clear),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const TextField(
            decoration: InputDecoration(
              labelText: 'Email address',
              prefixIcon: Icon(Icons.email_outlined),
              errorText: 'Invalid email format',
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // ── Creator Card ─────────────────────────────────────────────
          Text('Card', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: cs.primaryContainer,
                        child: Icon(Icons.person, color: cs.primary),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Emma Rivera',
                              style: theme.textTheme.titleSmall,
                            ),
                            Text(
                              '@emma.creates',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      _StatusBadge(label: 'Active', color: cs.secondary),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Lifestyle & wellness creator with 240K followers. '
                    'Specialises in sustainable living content.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      _MetricChip(label: '240K', sublabel: 'Followers'),
                      const SizedBox(width: AppSpacing.sm),
                      _MetricChip(label: '4.8%', sublabel: 'Engagement'),
                      const SizedBox(width: AppSpacing.sm),
                      _MetricChip(label: '12', sublabel: 'Campaigns'),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // ── Chips ────────────────────────────────────────────────────
          Text('Chips', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              const Chip(label: Text('Fashion')),
              const Chip(label: Text('Wellness')),
              Chip(
                label: const Text('Selected'),
                backgroundColor: cs.primary.withValues(alpha: 0.12),
                side: BorderSide(color: cs.primary),
              ),
              Chip(
                avatar: Icon(Icons.verified, size: 16, color: cs.secondary),
                label: const Text('Verified'),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),

          // ── Semantic Colors ──────────────────────────────────────────
          Text('Semantic Colors', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          _SemanticRow(
            icon: Icons.check_circle_outline,
            color: isLight ? AppColors.successLight : AppColors.successDark,
            label: 'Success · Campaign is live',
          ),
          _SemanticRow(
            icon: Icons.warning_amber_outlined,
            color: isLight ? AppColors.warningLight : AppColors.warningDark,
            label: 'Warning · Deliverable due soon',
          ),
          _SemanticRow(
            icon: Icons.error_outline,
            color: cs.error,
            label: 'Error · Payment failed',
          ),

          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  static List<Widget> _typographyRows(ThemeData theme) => [
    _TypographyRow('Headline L', theme.textTheme.headlineLarge!),
    _TypographyRow('Title L', theme.textTheme.titleLarge!),
    _TypographyRow('Title M', theme.textTheme.titleMedium!),
    _TypographyRow('Body L', theme.textTheme.bodyLarge!),
    _TypographyRow('Body M', theme.textTheme.bodyMedium!),
    _TypographyRow('Body S', theme.textTheme.bodySmall!),
    _TypographyRow('Label L', theme.textTheme.labelLarge!),
    _TypographyRow('Label S', theme.textTheme.labelSmall!),
  ];
}

// ─────────────────────────────────────────────────────────────────────────────
// Sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _ColorSwatch extends StatelessWidget {
  final String label;
  final Color color;

  const _ColorSwatch({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 48,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _TypographyRow extends StatelessWidget {
  final String label;
  final TextStyle style;

  const _TypographyRow(this.label, this.style);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(label, style: Theme.of(context).textTheme.labelSmall),
          ),
          Expanded(child: Text('Tierloom', style: style)),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  final String label;
  final String sublabel;

  const _MetricChip({required this.label, required this.sublabel});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: AppTextStyles.titleSmall.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          Text(sublabel, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _SemanticRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;

  const _SemanticRow({
    required this.icon,
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
