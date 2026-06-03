import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'core/platform/app_link_service.dart';
import 'core/network/api_exception.dart';
import 'core/providers/theme_provider.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_spacing.dart';
import 'core/theme/app_text_styles.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/auth_models.dart';
import 'features/auth/data/auth_api_service.dart';
import 'features/auth/data/auth_session_store.dart';
import 'features/auth/login_screen.dart';
import 'features/campaigns/campaigns_screen.dart';
import 'features/discover/utils/discover_colors.dart';
import 'features/discover/utils/discover_share_links.dart';
import 'features/discover/discover_screen.dart';
import 'features/discover/widgets/discover_header.dart';
import 'features/messaging/messaging_screen.dart';
import 'features/notifications/notifications_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/workspace/utils/workspace_helpers.dart';
import 'features/workspace/workspace_screen.dart';

// ── App-level ThemeProvider ─────────────────────────────────────────────────
// In a production app this is typically injected via a DI framework
// (get_it, riverpod, etc.). Top-level singleton keeps bootstrap minimal.
final ThemeProvider themeProvider = ThemeProvider();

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
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleInitialLink());
    _linkSubscription = _appLinks.uriStream.listen(_handleLink);
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  Future<void> _handleInitialLink() async {
    final uri = await _appLinks.initialUri();
    if (uri != null) _handleLink(uri);
  }

  void _handleLink(Uri uri) {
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
        authSessionStore.clear();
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
  const TierloomShell({super.key, this.initialDiscoverPostId});

  final String? initialDiscoverPostId;

  @override
  State<TierloomShell> createState() => _TierloomShellState();
}

class _TierloomShellState extends State<TierloomShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedIndex = 0;
  _ProfileMenuDestination? _menuDestination;
  String? _discoverPostId;
  bool _isDiscoverChromeVisible = true;

  @override
  void initState() {
    super.initState();
    _discoverPostId = widget.initialDiscoverPostId;
  }

  @override
  Widget build(BuildContext context) {
    final destinations = _destinationsFor(authSessionStore.user);

    return Scaffold(
      key: _scaffoldKey,
      appBar: null,
      drawer: _ProfileMenuDrawer(
        activeDestination: _activeProfileDestination,
        onDestinationSelected: _handleProfileMenuSelection,
        onSignOut: _handleSignOut,
      ),
      body: _body,
      bottomNavigationBar: ClipRect(
        child: AnimatedAlign(
          alignment: Alignment.topCenter,
          heightFactor: _shouldShowBottomNavigation ? 1 : 0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: _handleBottomDestinationSelected,
            destinations: destinations,
          ),
        ),
      ),
    );
  }

  bool get _shouldShowBottomNavigation =>
      _selectedIndex != 0 ||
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
      _isDiscoverChromeVisible = true;
      if (index == 0) _discoverPostId = null;
    });
  }

  void _handleProfileMenuSelection(_ProfileMenuDestination destination) {
    Navigator.of(context).pop();
    setState(() {
      _menuDestination = destination;
      _isDiscoverChromeVisible = true;
    });
  }

  void _handleSignOut() {
    Navigator.of(context).pop();
    authSessionStore.clear();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Widget _pageForIndex(int index) {
    switch (index) {
      case 0:
        return DiscoverScreen(
          singlePostId: _discoverPostId,
          onChromeVisibilityChanged: _handleDiscoverChromeVisibilityChanged,
        );
      case 1:
        return isWorkspaceRole(authSessionStore.user?.systemRole)
            ? const WorkspaceScreen()
            : const CampaignsScreen();
      case 2:
        return const InboxScreen();
      case 3:
        return const NotificationsScreen();
    }
    return DiscoverScreen(
      singlePostId: _discoverPostId,
      onChromeVisibilityChanged: _handleDiscoverChromeVisibilityChanged,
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
        icon: Icon(Icons.chat_bubble_outline_rounded),
        selectedIcon: Icon(Icons.chat_bubble_rounded),
        label: 'Inbox',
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

  Widget get _body {
    final destination = _menuDestination;
    if (destination == null) return _pageForIndex(_selectedIndex);
    if (destination == _ProfileMenuDestination.profile) {
      return const ProfileScreen();
    }
    return _ProfileMenuPage(destination: destination);
  }
}

enum _ProfileMenuDestination {
  none,
  profile,
  wallet,
  settings,
  premium,
  help,
  privacy,
}

class _ProfileMenuItemData {
  const _ProfileMenuItemData({
    required this.destination,
    required this.label,
    required this.icon,
  });

  final _ProfileMenuDestination destination;
  final String label;
  final IconData icon;
}

const _profileMenuItems = [
  _ProfileMenuItemData(
    destination: _ProfileMenuDestination.profile,
    label: 'View profile',
    icon: Icons.person_outline_rounded,
  ),
  _ProfileMenuItemData(
    destination: _ProfileMenuDestination.wallet,
    label: 'Wallet',
    icon: Icons.account_balance_wallet_outlined,
  ),
  _ProfileMenuItemData(
    destination: _ProfileMenuDestination.settings,
    label: 'Settings & Privacy',
    icon: Icons.settings_outlined,
  ),
  _ProfileMenuItemData(
    destination: _ProfileMenuDestination.premium,
    label: 'Premium Subscription',
    icon: Icons.workspace_premium_outlined,
  ),
  _ProfileMenuItemData(
    destination: _ProfileMenuDestination.help,
    label: 'Help Center',
    icon: Icons.help_outline_rounded,
  ),
  _ProfileMenuItemData(
    destination: _ProfileMenuDestination.privacy,
    label: 'Privacy Policy',
    icon: Icons.privacy_tip_outlined,
  ),
];

class _ProfileMenuDrawer extends StatelessWidget {
  const _ProfileMenuDrawer({
    required this.activeDestination,
    required this.onDestinationSelected,
    required this.onSignOut,
  });

  final _ProfileMenuDestination activeDestination;
  final ValueChanged<_ProfileMenuDestination> onDestinationSelected;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final user = authSessionStore.user;
    final isPremium = user?.subscriptionTier == SubscriptionTier.premium;
    final name = _displayNameFor(user);
    final roleLabel = _roleLabelFor(user?.systemRole);
    final subtitle = [
      if (name.isNotEmpty) name,
      roleLabel,
    ].where((value) => value.isNotEmpty).join(' · ');
    final width = math.min(MediaQuery.sizeOf(context).width * 0.86, 430.0);
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final surface = isDark ? AppColors.backgroundDark : const Color(0xFFF8FAFC);
    final chrome = isDark ? const Color(0xFF0A1220) : AppColors.white;
    final border = isDark ? const Color(0x1FFFFFFF) : const Color(0xFFE2E8F0);
    final text = isDark ? AppColors.textPrimaryDark : const Color(0xFF0F172A);
    final muted = isDark ? AppColors.textTertiaryDark : const Color(0xFF64748B);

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
              height: 102,
              padding: const EdgeInsets.fromLTRB(28, 18, 22, 18),
              decoration: BoxDecoration(
                color: chrome,
                border: Border(bottom: BorderSide(color: border)),
              ),
              child: Row(
                children: [
                  Image.asset(
                    'assets/brand/tierloom-mark.png',
                    width: 50,
                    height: 50,
                    errorBuilder: (_, _, _) => const SizedBox(width: 50),
                  ),
                  const SizedBox(width: 22),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tierloom',
                          style: AppTextStyles.headlineSmall.copyWith(
                            color: text,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0,
                            height: 1.08,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          subtitle.isEmpty
                              ? 'Creator commerce workspace'
                              : subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyLarge.copyWith(
                            color: muted,
                            letterSpacing: 0,
                            height: 1.2,
                          ),
                        ),
                      ],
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
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(28, 18, 28, 24),
                  children: [
                    if (!isPremium) ...[
                      _PremiumUpgradeCard(
                        onTap: () => onDestinationSelected(
                          _ProfileMenuDestination.premium,
                        ),
                      ),
                      const SizedBox(height: 26),
                    ],
                    for (final item in _profileMenuItems)
                      _ProfileMenuRow(
                        item: item,
                        active: activeDestination == item.destination,
                        onTap: () => onDestinationSelected(item.destination),
                      ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(28, 18, 28, 24),
              decoration: BoxDecoration(
                color: chrome,
                border: Border(top: BorderSide(color: border)),
              ),
              child: _SignOutRow(onTap: onSignOut),
            ),
          ],
        ),
      ),
    );
  }
}

class _PremiumUpgradeCard extends StatelessWidget {
  const _PremiumUpgradeCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFEFFDFD),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 19, 18, 19),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFF67E8F9)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF0891B2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.workspace_premium_outlined,
                  color: AppColors.white,
                  size: 25,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Upgrade to Premium',
                      style: AppTextStyles.titleMedium.copyWith(
                        color: const Color(0xFF0F172A),
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Advanced targeting, richer analytics, and priority tools.',
                      style: AppTextStyles.bodyLarge.copyWith(
                        color: const Color(0xFF475569),
                        letterSpacing: 0,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileMenuRow extends StatelessWidget {
  const _ProfileMenuRow({
    required this.item,
    required this.active,
    required this.onTap,
  });

  final _ProfileMenuItemData item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isDark
        ? AppColors.textSecondaryDark
        : const Color(0xFF42526E);
    final activeBg = isDark ? const Color(0x14FFFFFF) : const Color(0xFFEFF6FF);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: active ? activeBg : AppColors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 36,
            child: Row(
              children: [
                const SizedBox(width: 18),
                Icon(item.icon, size: 22, color: color),
                const SizedBox(width: 18),
                Expanded(
                  child: Text(
                    item.label,
                    style: AppTextStyles.bodyLarge.copyWith(
                      color: color,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SignOutRow extends StatelessWidget {
  const _SignOutRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).brightness == Brightness.dark
        ? AppColors.textSecondaryDark
        : const Color(0xFF42526E);

    return Material(
      color: AppColors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          height: 40,
          child: Row(
            children: [
              const SizedBox(width: 18),
              Icon(Icons.logout_rounded, size: 22, color: color),
              const SizedBox(width: 18),
              Text(
                'Sign out',
                style: AppTextStyles.bodyLarge.copyWith(
                  color: color,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0,
                ),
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

    return Material(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DiscoverHeader(colors: colors),
            Expanded(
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
          ],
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
          title: 'Settings & Privacy',
          body:
              'Manage account preferences, sign-in security, notifications, and privacy controls.',
          icon: Icons.settings_outlined,
        );
      case _ProfileMenuDestination.premium:
        return const _ProfileMenuPageMeta(
          title: 'Premium Subscription',
          body:
              'Upgrade to unlock advanced targeting, richer analytics, and priority creator tools.',
          icon: Icons.workspace_premium_outlined,
        );
      case _ProfileMenuDestination.help:
        return const _ProfileMenuPageMeta(
          title: 'Help Center',
          body:
              'Find product guidance, campaign workflow answers, and support resources.',
          icon: Icons.help_outline_rounded,
        );
      case _ProfileMenuDestination.privacy:
        return const _ProfileMenuPageMeta(
          title: 'Privacy Policy',
          body:
              'Review how Tierloom handles account data, profile information, and platform privacy.',
          icon: Icons.privacy_tip_outlined,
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

String _displayNameFor(AuthUser? user) {
  final displayName = user?.displayName.trim() ?? '';
  if (displayName.isNotEmpty) return displayName;
  final username = user?.username.trim() ?? '';
  if (username.isNotEmpty) return username;
  return '';
}

String _roleLabelFor(SystemRole? role) {
  switch (role) {
    case SystemRole.brand:
      return 'Brand';
    case SystemRole.agency:
      return 'Agency';
    case SystemRole.admin:
      return 'Admin';
    case SystemRole.moderator:
      return 'Moderator';
    case SystemRole.creator:
    case null:
      return 'Creator';
  }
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
