import 'package:flutter/material.dart';
import 'core/providers/theme_provider.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_spacing.dart';
import 'core/theme/app_text_styles.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/login_screen.dart';

// ── App-level ThemeProvider ─────────────────────────────────────────────────
// In a production app this is typically injected via a DI framework
// (get_it, riverpod, etc.). Top-level singleton keeps bootstrap minimal.
final ThemeProvider themeProvider = ThemeProvider();

void main() {
  runApp(const TierloomApp());
}

// ─────────────────────────────────────────────────────────────────────────────
// App Root
// ─────────────────────────────────────────────────────────────────────────────

class TierloomApp extends StatelessWidget {
  const TierloomApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeProvider,
      builder: (context, _) {
        return MaterialApp(
          title: 'Tierloom',
          debugShowCheckedModeBanner: false,

          // Light / Dark ThemeData built from Tierloom brand tokens.
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,

          // ThemeMode.system by default — follows device appearance setting.
          // Call themeProvider.setThemeMode() anywhere to override at runtime.
          themeMode: themeProvider.themeMode,

          home: const LoginScreen(),
          routes: {'/home': (_) => const TierloomShell()},
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Navigation Shell
// ─────────────────────────────────────────────────────────────────────────────

class TierloomShell extends StatefulWidget {
  const TierloomShell({super.key});

  @override
  State<TierloomShell> createState() => _TierloomShellState();
}

class _TierloomShellState extends State<TierloomShell> {
  int _selectedIndex = 0;

  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.explore_outlined),
      selectedIcon: Icon(Icons.explore),
      label: 'Discover',
    ),
    NavigationDestination(
      icon: Icon(Icons.campaign_outlined),
      selectedIcon: Icon(Icons.campaign),
      label: 'Campaigns',
    ),
    NavigationDestination(
      icon: Icon(Icons.inbox_outlined),
      selectedIcon: Icon(Icons.inbox),
      label: 'Inbox',
    ),
    NavigationDestination(
      icon: Icon(Icons.person_outline),
      selectedIcon: Icon(Icons.person),
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tierloom'),
        actions: [
          _ThemeSwitcherButton(),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: _pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        destinations: _destinations,
      ),
    );
  }

  static final _pages = [
    const _DesignSystemPreviewPage(),
    const _PlaceholderPage(label: 'Campaigns'),
    const _PlaceholderPage(label: 'Inbox'),
    const _PlaceholderPage(label: 'Profile'),
  ];
}

// ─────────────────────────────────────────────────────────────────────────────
// Theme Switcher Action Button
// ─────────────────────────────────────────────────────────────────────────────

class _ThemeSwitcherButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeProvider,
      builder: (context, _) => PopupMenuButton<ThemeMode>(
        tooltip: 'Switch theme',
        icon: Icon(_iconFor(themeProvider.themeMode)),
        onSelected: themeProvider.setThemeMode,
        itemBuilder: (_) => const [
          PopupMenuItem(
            value: ThemeMode.system,
            child: _ThemeMenuOption(
              icon: Icons.brightness_auto,
              label: 'System default',
            ),
          ),
          PopupMenuItem(
            value: ThemeMode.light,
            child: _ThemeMenuOption(
              icon: Icons.light_mode_outlined,
              label: 'Light',
            ),
          ),
          PopupMenuItem(
            value: ThemeMode.dark,
            child: _ThemeMenuOption(
              icon: Icons.dark_mode_outlined,
              label: 'Dark',
            ),
          ),
        ],
      ),
    );
  }

  static IconData _iconFor(ThemeMode mode) => switch (mode) {
    ThemeMode.light => Icons.light_mode_outlined,
    ThemeMode.dark => Icons.dark_mode_outlined,
    ThemeMode.system => Icons.brightness_auto,
  };
}

class _ThemeMenuOption extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ThemeMenuOption({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: AppSpacing.sm),
        Text(label),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Design System Preview Page
// Demonstrates Tierloom tokens applied end-to-end.
// Replace with your feature screens once the design system is integrated.
// ─────────────────────────────────────────────────────────────────────────────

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

class _PlaceholderPage extends StatelessWidget {
  final String label;

  const _PlaceholderPage({required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.construction_outlined,
            size: 48,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(label, style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Text('Coming soon', style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
