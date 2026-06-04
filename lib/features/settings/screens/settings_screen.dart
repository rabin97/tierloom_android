import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import '../../auth/utils/auth_validators.dart';
import '../data/settings_api_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.themeController,
    required this.onBack,
    required this.onOpenProfile,
    required this.onOpenWallet,
    required this.onSignedOut,
    SettingsRepository? repository,
  }) : _repository = repository;

  final ThemeProvider themeController;
  final VoidCallback onBack;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenWallet;
  final VoidCallback onSignedOut;
  final SettingsRepository? _repository;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final SettingsRepository _repository;
  late final bool _ownsRepository;

  @override
  void initState() {
    super.initState();
    _repository = widget._repository ?? SettingsApiService();
    _ownsRepository = widget._repository == null;
  }

  @override
  void dispose() {
    if (_ownsRepository) _repository.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = SettingsPalette.of(context);

    return _SettingsScaffold(
      title: 'Settings',
      colors: colors,
      onBack: widget.onBack,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          _AccountSummary(colors: colors),
          const SizedBox(height: 16),
          _SettingsGroup(
            colors: colors,
            children: [
              _SettingsTile(
                colors: colors,
                icon: Icons.person_outline_rounded,
                title: 'Profile',
                subtitle: 'Profile information, bio, category, and photo',
                onTap: () => _push(
                  ProfileSettingsPage(
                    colors: colors,
                    onOpenProfile: () {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                      widget.onOpenProfile();
                    },
                    onOpenSocialAccounts: () =>
                        _push(SocialAccountsSettingsPage(colors: colors)),
                  ),
                ),
              ),
              _SettingsTile(
                colors: colors,
                icon: Icons.badge_outlined,
                title: 'Account',
                subtitle: 'Email, phone number, username, and status',
                onTap: () => _push(
                  AccountSettingsPage(
                    colors: colors,
                    repository: _repository,
                    onSignedOut: widget.onSignedOut,
                  ),
                ),
              ),
              _SettingsTile(
                colors: colors,
                icon: Icons.notifications_none_rounded,
                title: 'Notifications',
                subtitle: 'Push, email, campaign, and application updates',
                onTap: () => _push(NotificationsSettingsPage(colors: colors)),
              ),
              _SettingsTile(
                colors: colors,
                icon: Icons.privacy_tip_outlined,
                title: 'Privacy',
                subtitle: 'Profile visibility and public profile settings',
                onTap: () => _push(PrivacySettingsPage(colors: colors)),
              ),
              _SettingsTile(
                colors: colors,
                icon: Icons.shield_outlined,
                title: 'Security',
                subtitle: 'Password, sessions, and account security',
                onTap: () => _push(
                  SecuritySettingsPage(colors: colors, repository: _repository),
                ),
              ),
              _SettingsTile(
                colors: colors,
                icon: Icons.link_rounded,
                title: 'Social Accounts',
                subtitle: 'Connect and manage social profiles',
                onTap: () => _push(SocialAccountsSettingsPage(colors: colors)),
              ),
              _SettingsTile(
                colors: colors,
                icon: Icons.account_balance_outlined,
                title: 'Payout & Banking',
                subtitle: 'Bank, UPI, and withdrawal preferences',
                onTap: () => _push(PayoutBankingSettingsPage(colors: colors)),
              ),
              _SettingsTile(
                colors: colors,
                icon: Icons.account_balance_wallet_outlined,
                title: 'Wallet',
                subtitle: 'Wallet balance and transaction access',
                onTap: () => _push(
                  WalletSettingsPage(
                    colors: colors,
                    onOpenWallet: () {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                      widget.onOpenWallet();
                    },
                  ),
                ),
              ),
              _SettingsTile(
                colors: colors,
                icon: Icons.tune_rounded,
                title: 'Creator Preferences',
                subtitle: 'Display, language, content formats, and feed',
                onTap: () => _push(
                  CreatorPreferencesSettingsPage(
                    colors: colors,
                    themeController: widget.themeController,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsGroup(
            colors: colors,
            children: [
              _SettingsTile(
                colors: colors,
                icon: Icons.help_outline_rounded,
                title: 'Help & Support',
                subtitle: 'Contact support, FAQ, and report an issue',
                onTap: () => _push(HelpSupportSettingsPage(colors: colors)),
              ),
              _SettingsTile(
                colors: colors,
                icon: Icons.info_outline_rounded,
                title: 'About Tierloom',
                subtitle: 'Version, product details, and company information',
                onTap: () => _push(AboutSettingsPage(colors: colors)),
              ),
              _SettingsTile(
                colors: colors,
                icon: Icons.gavel_outlined,
                title: 'Terms & Conditions',
                subtitle: 'Tierloom service terms',
                onTap: () => _push(
                  LegalTextSettingsPage(
                    colors: colors,
                    title: 'Terms & Conditions',
                    body: _termsText,
                  ),
                ),
              ),
              _SettingsTile(
                colors: colors,
                icon: Icons.policy_outlined,
                title: 'Privacy Policy',
                subtitle: 'How Tierloom handles account data',
                onTap: () => _push(
                  LegalTextSettingsPage(
                    colors: colors,
                    title: 'Privacy Policy',
                    body: _privacyText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsGroup(
            colors: colors,
            children: [
              _SettingsTile(
                colors: colors,
                icon: Icons.logout_rounded,
                title: 'Logout',
                subtitle: 'Sign out of this device',
                danger: true,
                onTap: () => _push(
                  LogoutSettingsPage(
                    colors: colors,
                    onSignedOut: widget.onSignedOut,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }
}

class _SettingsScaffold extends StatelessWidget {
  const _SettingsScaffold({
    required this.title,
    required this.colors,
    required this.body,
    this.onBack,
  });

  final String title;
  final SettingsPalette colors;
  final Widget body;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: colors.page,
      appBar: AppBar(
        backgroundColor: colors.chrome,
        foregroundColor: colors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: Text(
          title,
          style: AppTextStyles.titleLarge.copyWith(
            color: colors.text,
            fontWeight: FontWeight.w800,
            letterSpacing: 0,
          ),
        ),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: onBack ?? () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: colors.border),
        ),
      ),
      body: SafeArea(top: false, bottom: false, child: body),
    );
  }
}

class SettingsPalette {
  const SettingsPalette({
    required this.page,
    required this.chrome,
    required this.card,
    required this.row,
    required this.border,
    required this.text,
    required this.muted,
    required this.faint,
    required this.accent,
    required this.danger,
    required this.success,
  });

  final Color page;
  final Color chrome;
  final Color card;
  final Color row;
  final Color border;
  final Color text;
  final Color muted;
  final Color faint;
  final Color accent;
  final Color danger;
  final Color success;

  static SettingsPalette of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SettingsPalette(
      page: isDark ? const Color(0xFF09121A) : const Color(0xFFF8FAFC),
      chrome: isDark ? const Color(0xFF0A1220) : AppColors.white,
      card: isDark ? const Color(0xFF0F1A2E) : AppColors.white,
      row: isDark ? const Color(0xFF132035) : const Color(0xFFF8FAFC),
      border: isDark ? const Color(0x1FFFFFFF) : const Color(0xFFE2E8F0),
      text: isDark ? AppColors.textPrimaryDark : const Color(0xFF0F172A),
      muted: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
      faint: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
      accent: const Color(0xFF22D3EE),
      danger: isDark ? const Color(0xFFFF477E) : const Color(0xFFE11D48),
      success: isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
    );
  }
}

class _AccountSummary extends StatelessWidget {
  const _AccountSummary({required this.colors});

  final SettingsPalette colors;

  @override
  Widget build(BuildContext context) {
    final user = authSessionStore.user;
    final displayName = user?.displayName.trim().isNotEmpty == true
        ? user!.displayName.trim()
        : user?.username ?? 'Tierloom account';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(colors),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: colors.accent,
            backgroundImage: _imageProvider(user?.avatarUrl),
            child: user?.avatarUrl == null
                ? Text(
                    _initials(user),
                    style: AppTextStyles.titleMedium.copyWith(
                      color: const Color(0xFF08111C),
                      fontWeight: FontWeight.w900,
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
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: colors.text,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    if (user?.email.isNotEmpty == true) user!.email,
                    _roleLabel(user?.systemRole),
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.muted,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.colors, required this.children});

  final SettingsPalette colors;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _cardDecoration(colors),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var index = 0; index < children.length; index++) ...[
            children[index],
            if (index != children.length - 1)
              Padding(
                padding: const EdgeInsets.only(left: 64),
                child: Divider(height: 1, color: colors.border),
              ),
          ],
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.colors,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.danger = false,
  });

  final SettingsPalette colors;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final iconColor = danger ? colors.danger : colors.muted;
    final titleColor = danger ? colors.danger : colors.text;

    return Material(
      color: AppColors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colors.row,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: titleColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: colors.muted,
                        letterSpacing: 0,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: colors.faint),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.colors,
    required this.title,
    required this.children,
  });

  final SettingsPalette colors;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              title.toUpperCase(),
              style: AppTextStyles.labelSmall.copyWith(
                color: colors.faint,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.9,
              ),
            ),
          ),
          _SettingsGroup(colors: colors, children: children),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.colors,
    required this.icon,
    required this.title,
    required this.value,
    this.enabled = true,
    this.trailing,
    this.onTap,
  });

  final SettingsPalette colors;
  final IconData icon;
  final String title;
  final String value;
  final bool enabled;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Material(
        color: AppColors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
            child: Row(
              children: [
                Icon(icon, color: colors.muted, size: 21),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: colors.text,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        value,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: colors.muted,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                ),
                if (trailing != null) trailing!,
                if (onTap != null)
                  Icon(Icons.chevron_right_rounded, color: colors.faint),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.colors,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final SettingsPalette colors;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      child: Row(
        children: [
          Icon(icon, color: colors.muted, size: 21),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: colors.text,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.muted,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.white,
            activeTrackColor: colors.accent,
            inactiveThumbColor: AppColors.white,
            inactiveTrackColor: colors.faint.withValues(alpha: 0.32),
            trackOutlineColor: WidgetStateProperty.all(AppColors.transparent),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.colors,
    this.success = false,
  });

  final String label;
  final SettingsPalette colors;
  final bool success;

  @override
  Widget build(BuildContext context) {
    final color = success ? colors.success : colors.faint;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: color,
          fontWeight: FontWeight.w900,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

class ProfileSettingsPage extends StatelessWidget {
  const ProfileSettingsPage({
    super.key,
    required this.colors,
    required this.onOpenProfile,
    required this.onOpenSocialAccounts,
  });

  final SettingsPalette colors;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenSocialAccounts;

  @override
  Widget build(BuildContext context) {
    return _SettingsScaffold(
      title: 'Profile',
      colors: colors,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsSection(
            colors: colors,
            title: 'Profile details',
            children: [
              _InfoTile(
                colors: colors,
                icon: Icons.person_outline_rounded,
                title: 'Profile information',
                value: 'Name, location, industry, and public identity',
                onTap: onOpenProfile,
              ),
              _InfoTile(
                colors: colors,
                icon: Icons.notes_rounded,
                title: 'Bio',
                value:
                    'Edit your creator introduction from your profile editor',
                onTap: onOpenProfile,
              ),
              _InfoTile(
                colors: colors,
                icon: Icons.category_outlined,
                title: 'Category',
                value: 'Manage your content niche and industry',
                onTap: onOpenProfile,
              ),
              _InfoTile(
                colors: colors,
                icon: Icons.photo_camera_outlined,
                title: 'Profile photo',
                value: 'Update your avatar and cover image',
                onTap: onOpenProfile,
              ),
              _InfoTile(
                colors: colors,
                icon: Icons.link_rounded,
                title: 'Social links',
                value: 'Manage connected social accounts',
                onTap: onOpenSocialAccounts,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class AccountSettingsPage extends StatelessWidget {
  const AccountSettingsPage({
    super.key,
    required this.colors,
    required this.repository,
    required this.onSignedOut,
  });

  final SettingsPalette colors;
  final SettingsRepository repository;
  final VoidCallback onSignedOut;

  @override
  Widget build(BuildContext context) {
    final user = authSessionStore.user;
    return _SettingsScaffold(
      title: 'Account',
      colors: colors,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsSection(
            colors: colors,
            title: 'Account information',
            children: [
              _InfoTile(
                colors: colors,
                icon: Icons.mail_outline_rounded,
                title: 'Email',
                value: user?.email ?? 'Not available',
              ),
              _InfoTile(
                colors: colors,
                icon: Icons.phone_outlined,
                title: 'Phone number',
                value: 'Phone verification is coming soon',
                enabled: false,
                trailing: _StatusPill(label: 'Coming Soon', colors: colors),
              ),
              _InfoTile(
                colors: colors,
                icon: Icons.alternate_email_rounded,
                title: 'Username',
                value: user?.username ?? 'Not available',
              ),
              _InfoTile(
                colors: colors,
                icon: Icons.verified_user_outlined,
                title: 'Account status',
                value: 'Your Tierloom account is active',
                trailing: _StatusPill(
                  label: 'Active',
                  colors: colors,
                  success: true,
                ),
              ),
            ],
          ),
          _SettingsSection(
            colors: colors,
            title: 'Account actions',
            children: [
              _InfoTile(
                colors: colors,
                icon: Icons.warning_amber_rounded,
                title: 'Deactivate account',
                value: 'Temporarily hide your profile',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CloseAccountSettingsPage(
                      colors: colors,
                      repository: repository,
                      onSignedOut: onSignedOut,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class NotificationsSettingsPage extends StatefulWidget {
  const NotificationsSettingsPage({super.key, required this.colors});

  final SettingsPalette colors;

  @override
  State<NotificationsSettingsPage> createState() =>
      _NotificationsSettingsPageState();
}

class _NotificationsSettingsPageState extends State<NotificationsSettingsPage> {
  bool _push = true;
  bool _email = true;
  bool _campaign = true;
  bool _applications = true;

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    return _SettingsScaffold(
      title: 'Notifications',
      colors: colors,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsSection(
            colors: colors,
            title: 'Notification preferences',
            children: [
              _SwitchTile(
                colors: colors,
                icon: Icons.notifications_none_rounded,
                title: 'Push notifications',
                subtitle: 'Alerts on this device',
                value: _push,
                onChanged: (value) => setState(() => _push = value),
              ),
              _SwitchTile(
                colors: colors,
                icon: Icons.mail_outline_rounded,
                title: 'Email notifications',
                subtitle: 'Important updates sent to your inbox',
                value: _email,
                onChanged: (value) => setState(() => _email = value),
              ),
              _SwitchTile(
                colors: colors,
                icon: Icons.campaign_outlined,
                title: 'Campaign notifications',
                subtitle: 'Campaign invites, messages, and milestones',
                value: _campaign,
                onChanged: (value) => setState(() => _campaign = value),
              ),
              _SwitchTile(
                colors: colors,
                icon: Icons.assignment_turned_in_outlined,
                title: 'Application updates',
                subtitle: 'Status changes for your campaign applications',
                value: _applications,
                onChanged: (value) => setState(() => _applications = value),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class PrivacySettingsPage extends StatefulWidget {
  const PrivacySettingsPage({super.key, required this.colors});

  final SettingsPalette colors;

  @override
  State<PrivacySettingsPage> createState() => _PrivacySettingsPageState();
}

class _PrivacySettingsPageState extends State<PrivacySettingsPage> {
  bool _profileVisible = true;
  bool _contactVisible = false;
  bool _publicProfile = true;

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    return _SettingsScaffold(
      title: 'Privacy',
      colors: colors,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsSection(
            colors: colors,
            title: 'Privacy controls',
            children: [
              _SwitchTile(
                colors: colors,
                icon: Icons.visibility_outlined,
                title: 'Profile visibility',
                subtitle: 'Allow people to find your profile on Tierloom',
                value: _profileVisible,
                onChanged: (value) => setState(() => _profileVisible = value),
              ),
              _SwitchTile(
                colors: colors,
                icon: Icons.contact_mail_outlined,
                title: 'Contact visibility',
                subtitle: 'Show contact access to eligible collaborators',
                value: _contactVisible,
                onChanged: (value) => setState(() => _contactVisible = value),
              ),
              _SwitchTile(
                colors: colors,
                icon: Icons.public_rounded,
                title: 'Public profile settings',
                subtitle: 'Allow public profile previews outside Tierloom',
                value: _publicProfile,
                onChanged: (value) => setState(() => _publicProfile = value),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class SecuritySettingsPage extends StatelessWidget {
  const SecuritySettingsPage({
    super.key,
    required this.colors,
    required this.repository,
  });

  final SettingsPalette colors;
  final SettingsRepository repository;

  @override
  Widget build(BuildContext context) {
    return _SettingsScaffold(
      title: 'Security',
      colors: colors,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsSection(
            colors: colors,
            title: 'Sign in and security',
            children: [
              _InfoTile(
                colors: colors,
                icon: Icons.lock_outline_rounded,
                title: 'Change password',
                value: 'Choose a strong, unique password',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ChangePasswordSettingsPage(
                      colors: colors,
                      repository: repository,
                    ),
                  ),
                ),
              ),
              _InfoTile(
                colors: colors,
                icon: Icons.devices_outlined,
                title: 'Active sessions',
                value: 'Session management is coming soon',
                enabled: false,
                trailing: _StatusPill(label: 'Coming Soon', colors: colors),
              ),
              _InfoTile(
                colors: colors,
                icon: Icons.phone_android_rounded,
                title: 'Account security options',
                value: 'Two-step verification is coming soon',
                enabled: false,
                trailing: _StatusPill(label: 'Coming Soon', colors: colors),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ChangePasswordSettingsPage extends StatefulWidget {
  const ChangePasswordSettingsPage({
    super.key,
    required this.colors,
    required this.repository,
  });

  final SettingsPalette colors;
  final SettingsRepository repository;

  @override
  State<ChangePasswordSettingsPage> createState() =>
      _ChangePasswordSettingsPageState();
}

class _ChangePasswordSettingsPageState
    extends State<ChangePasswordSettingsPage> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    return _SettingsScaffold(
      title: 'Change Password',
      colors: colors,
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_error != null) ...[
              _InlineMessage(colors: colors, message: _error!, danger: true),
              const SizedBox(height: 14),
            ],
            TextFormField(
              controller: _currentController,
              obscureText: true,
              validator: AuthValidators.loginPassword,
              decoration: const InputDecoration(
                labelText: 'Current password',
                prefixIcon: Icon(Icons.lock_outline_rounded),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _newController,
              obscureText: true,
              validator: (value) {
                final error = AuthValidators.password(value);
                if (error != null) return error;
                if (value == _currentController.text) {
                  return 'New password must be different.';
                }
                return null;
              },
              decoration: const InputDecoration(
                labelText: 'New password',
                helperText:
                    'Use uppercase, lowercase, a number, and a special character.',
                prefixIcon: Icon(Icons.password_rounded),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _confirmController,
              obscureText: true,
              validator: (value) =>
                  AuthValidators.confirmPassword(value, _newController.text),
              decoration: const InputDecoration(
                labelText: 'Confirm new password',
                prefixIcon: Icon(Icons.verified_user_outlined),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _isSaving ? null : _save,
              child: Text(_isSaving ? 'Updating...' : 'Update Password'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSaving = true);
    try {
      await widget.repository.changePassword(
        currentPassword: _currentController.text,
        newPassword: _newController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Password updated.')));
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _messageFor(error));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}

class SocialAccountsSettingsPage extends StatelessWidget {
  const SocialAccountsSettingsPage({super.key, required this.colors});

  final SettingsPalette colors;

  @override
  Widget build(BuildContext context) {
    return _SettingsScaffold(
      title: 'Social Accounts',
      colors: colors,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsSection(
            colors: colors,
            title: 'Connected accounts',
            children: [
              _InfoTile(
                colors: colors,
                icon: Icons.camera_alt_outlined,
                title: 'Instagram',
                value: 'Connection management is coming soon',
                enabled: false,
                trailing: _StatusPill(label: 'Coming Soon', colors: colors),
              ),
              _InfoTile(
                colors: colors,
                icon: Icons.ondemand_video_outlined,
                title: 'YouTube',
                value: 'Connection management is coming soon',
                enabled: false,
                trailing: _StatusPill(label: 'Coming Soon', colors: colors),
              ),
              _InfoTile(
                colors: colors,
                icon: Icons.music_video_outlined,
                title: 'TikTok',
                value: 'Connection management is coming soon',
                enabled: false,
                trailing: _StatusPill(label: 'Coming Soon', colors: colors),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class PayoutBankingSettingsPage extends StatelessWidget {
  const PayoutBankingSettingsPage({super.key, required this.colors});

  final SettingsPalette colors;

  @override
  Widget build(BuildContext context) {
    return _SettingsScaffold(
      title: 'Payout & Banking',
      colors: colors,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsSection(
            colors: colors,
            title: 'Payout setup',
            children: [
              _InfoTile(
                colors: colors,
                icon: Icons.account_balance_outlined,
                title: 'Bank details',
                value: 'Bank account management is coming soon',
                enabled: false,
                trailing: _StatusPill(label: 'Coming Soon', colors: colors),
              ),
              _InfoTile(
                colors: colors,
                icon: Icons.qr_code_2_rounded,
                title: 'UPI details',
                value: 'UPI payout setup is coming soon',
                enabled: false,
                trailing: _StatusPill(label: 'Coming Soon', colors: colors),
              ),
              _InfoTile(
                colors: colors,
                icon: Icons.payments_outlined,
                title: 'Withdrawal preferences',
                value: 'Automatic withdrawal preferences are coming soon',
                enabled: false,
                trailing: _StatusPill(label: 'Coming Soon', colors: colors),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class WalletSettingsPage extends StatelessWidget {
  const WalletSettingsPage({
    super.key,
    required this.colors,
    required this.onOpenWallet,
  });

  final SettingsPalette colors;
  final VoidCallback onOpenWallet;

  @override
  Widget build(BuildContext context) {
    return _SettingsScaffold(
      title: 'Wallet',
      colors: colors,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _InlineMessage(
            colors: colors,
            message:
                'Wallet balances, pending payouts, and transaction history live in the Wallet area.',
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onOpenWallet,
            icon: const Icon(Icons.account_balance_wallet_outlined),
            label: const Text('Open Wallet'),
          ),
        ],
      ),
    );
  }
}

class CreatorPreferencesSettingsPage extends StatefulWidget {
  const CreatorPreferencesSettingsPage({
    super.key,
    required this.colors,
    required this.themeController,
  });

  final SettingsPalette colors;
  final ThemeProvider themeController;

  @override
  State<CreatorPreferencesSettingsPage> createState() =>
      _CreatorPreferencesSettingsPageState();
}

class _CreatorPreferencesSettingsPageState
    extends State<CreatorPreferencesSettingsPage> {
  bool _autoplay = true;
  bool _shortForm = true;
  bool _longForm = false;
  bool _photography = false;

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final isDark =
        widget.themeController.resolvedBrightness(context) == Brightness.dark;

    return _SettingsScaffold(
      title: 'Creator Preferences',
      colors: colors,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsSection(
            colors: colors,
            title: 'Display',
            children: [
              _SwitchTile(
                colors: colors,
                icon: Icons.dark_mode_outlined,
                title: 'Dark mode',
                subtitle: 'Toggle the dark interface',
                value: isDark,
                onChanged: (value) => setState(
                  () => widget.themeController.setThemeMode(
                    value ? ThemeMode.dark : ThemeMode.light,
                  ),
                ),
              ),
              _SwitchTile(
                colors: colors,
                icon: Icons.play_circle_outline_rounded,
                title: 'Autoplay videos',
                subtitle: 'Automatically play videos in the feed',
                value: _autoplay,
                onChanged: (value) => setState(() => _autoplay = value),
              ),
            ],
          ),
          _SettingsSection(
            colors: colors,
            title: 'Language',
            children: [
              _InfoTile(
                colors: colors,
                icon: Icons.language_rounded,
                title: 'Language',
                value: 'English',
              ),
              _InfoTile(
                colors: colors,
                icon: Icons.translate_rounded,
                title: 'Content language',
                value: 'English',
              ),
            ],
          ),
          _SettingsSection(
            colors: colors,
            title: 'Content formats',
            children: [
              _SwitchTile(
                colors: colors,
                icon: Icons.movie_creation_outlined,
                title: 'Short-form Video',
                subtitle: 'Reels, Shorts, and TikTok-style formats',
                value: _shortForm,
                onChanged: (value) => setState(() => _shortForm = value),
              ),
              _SwitchTile(
                colors: colors,
                icon: Icons.video_library_outlined,
                title: 'Long-form Video',
                subtitle: 'YouTube and long-form storytelling',
                value: _longForm,
                onChanged: (value) => setState(() => _longForm = value),
              ),
              _SwitchTile(
                colors: colors,
                icon: Icons.photo_outlined,
                title: 'Photography',
                subtitle: 'Static image and product photography',
                value: _photography,
                onChanged: (value) => setState(() => _photography = value),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class HelpSupportSettingsPage extends StatelessWidget {
  const HelpSupportSettingsPage({super.key, required this.colors});

  final SettingsPalette colors;

  @override
  Widget build(BuildContext context) {
    return _SettingsScaffold(
      title: 'Help & Support',
      colors: colors,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsSection(
            colors: colors,
            title: 'Support',
            children: [
              _InfoTile(
                colors: colors,
                icon: Icons.support_agent_rounded,
                title: 'Contact support',
                value: 'support@tierloom.com',
              ),
              _InfoTile(
                colors: colors,
                icon: Icons.question_answer_outlined,
                title: 'FAQ',
                value: 'Common questions about campaigns and profiles',
              ),
              _InfoTile(
                colors: colors,
                icon: Icons.bug_report_outlined,
                title: 'Report issue',
                value: 'Share product issues with the Tierloom team',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class AboutSettingsPage extends StatelessWidget {
  const AboutSettingsPage({super.key, required this.colors});

  final SettingsPalette colors;

  @override
  Widget build(BuildContext context) {
    return _SettingsScaffold(
      title: 'About Tierloom',
      colors: colors,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: _cardDecoration(colors),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Image.asset(
                  'assets/brand/tierloom-mark.png',
                  width: 52,
                  height: 52,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 16),
                Text(
                  'Tierloom',
                  style: AppTextStyles.headlineSmall.copyWith(
                    color: colors.text,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Creator commerce workspace for discovery, campaigns, messaging, notifications, wallet, and profile proof.',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: colors.muted,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 16),
                _StatusPill(label: 'Version 1.0.0', colors: colors),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class LegalTextSettingsPage extends StatelessWidget {
  const LegalTextSettingsPage({
    super.key,
    required this.colors,
    required this.title,
    required this.body,
  });

  final SettingsPalette colors;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return _SettingsScaffold(
      title: title,
      colors: colors,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: _cardDecoration(colors),
            child: Text(
              body,
              style: AppTextStyles.bodyMedium.copyWith(
                color: colors.muted,
                letterSpacing: 0,
                height: 1.55,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CloseAccountSettingsPage extends StatefulWidget {
  const CloseAccountSettingsPage({
    super.key,
    required this.colors,
    required this.repository,
    required this.onSignedOut,
  });

  final SettingsPalette colors;
  final SettingsRepository repository;
  final VoidCallback onSignedOut;

  @override
  State<CloseAccountSettingsPage> createState() =>
      _CloseAccountSettingsPageState();
}

class _CloseAccountSettingsPageState extends State<CloseAccountSettingsPage> {
  bool _isClosing = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    return _SettingsScaffold(
      title: 'Deactivate Account',
      colors: colors,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_error != null) ...[
            _InlineMessage(colors: colors, message: _error!, danger: true),
            const SizedBox(height: 14),
          ],
          _InlineMessage(
            colors: colors,
            message:
                'We will deactivate your account and hide your profile. You can contact support@tierloom.com to reactivate it.',
            danger: true,
          ),
          const SizedBox(height: 18),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.danger,
              foregroundColor: AppColors.white,
            ),
            onPressed: _isClosing ? null : _closeAccount,
            child: Text(_isClosing ? 'Deactivating...' : 'Deactivate account'),
          ),
        ],
      ),
    );
  }

  Future<void> _closeAccount() async {
    setState(() {
      _isClosing = true;
      _error = null;
    });
    try {
      await widget.repository.closeAccount();
      authSessionStore.clear();
      widget.onSignedOut();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _messageFor(error));
    } finally {
      if (mounted) setState(() => _isClosing = false);
    }
  }
}

class LogoutSettingsPage extends StatelessWidget {
  const LogoutSettingsPage({
    super.key,
    required this.colors,
    required this.onSignedOut,
  });

  final SettingsPalette colors;
  final VoidCallback onSignedOut;

  @override
  Widget build(BuildContext context) {
    return _SettingsScaffold(
      title: 'Logout',
      colors: colors,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _InlineMessage(
            colors: colors,
            message: 'Sign out of this device and return to the login screen.',
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: colors.danger,
              foregroundColor: AppColors.white,
            ),
            onPressed: () {
              authSessionStore.clear();
              onSignedOut();
            },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Logout'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}

class _InlineMessage extends StatelessWidget {
  const _InlineMessage({
    required this.colors,
    required this.message,
    this.danger = false,
  });

  final SettingsPalette colors;
  final String message;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? colors.danger : colors.accent;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Text(
        message,
        style: AppTextStyles.bodyMedium.copyWith(
          color: danger ? colors.danger : colors.text,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

BoxDecoration _cardDecoration(SettingsPalette colors) => BoxDecoration(
  color: colors.card,
  borderRadius: BorderRadius.circular(16),
  border: Border.all(color: colors.border),
);

ImageProvider? _imageProvider(String? url) {
  final clean = url?.trim();
  if (clean == null || clean.isEmpty) return null;
  return NetworkImage(clean);
}

String _initials(AuthUser? user) {
  final name = user?.displayName.trim();
  if (name != null && name.isNotEmpty) {
    final parts = name.split(RegExp(r'\s+'));
    return parts.take(2).map((part) => part[0].toUpperCase()).join();
  }
  final username = user?.username.trim();
  if (username != null && username.isNotEmpty) {
    return username.substring(0, username.length < 2 ? 1 : 2).toUpperCase();
  }
  return 'TL';
}

String _roleLabel(SystemRole? role) {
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

String _messageFor(Object error) {
  if (error is ApiException) return error.message;
  return 'We could not complete that request right now. Please try again.';
}

const _termsText =
    'Tierloom operates as a creator commerce platform for profiles, campaigns, messaging, and wallet workflows. By using Tierloom, you agree to keep account information accurate, follow campaign commitments, and respect platform community expectations. Subscription, payout, and collaboration terms may vary by account role and feature availability.';

const _privacyText =
    'Tierloom uses account, profile, campaign, message, notification, and payment-related data to operate the service, protect users, and improve creator discovery. Payment credentials are handled by payment processors where applicable. For privacy questions, contact support@tierloom.com.';
