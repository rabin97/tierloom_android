import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../../auth/data/auth_models.dart';
import '../data/workspace_api_service.dart';
import '../data/workspace_models.dart';
import '../utils/workspace_helpers.dart';

class WorkspaceSettingsContent extends StatefulWidget {
  const WorkspaceSettingsContent({
    super.key,
    required this.workspaceId,
    required this.repository,
    required this.user,
  });

  final String workspaceId;
  final WorkspaceRepository repository;
  final AuthUser? user;

  @override
  State<WorkspaceSettingsContent> createState() =>
      _WorkspaceSettingsContentState();
}

class _WorkspaceSettingsContentState extends State<WorkspaceSettingsContent> {
  WorkspaceNotificationPreferences _preferences =
      const WorkspaceNotificationPreferences.defaults();
  WorkspaceNotificationPreferences _savedPreferences =
      const WorkspaceNotificationPreferences.defaults();
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;
  String? _statusMessage;
  bool _statusIsError = false;

  bool get _hasChanges =>
      _preferences.toJson().toString() != _savedPreferences.toJson().toString();

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    if (widget.workspaceId.isEmpty) {
      setState(() {
        _isLoading = false;
        _error = 'Workspace settings need a workspace ID.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
      _statusMessage = null;
    });

    try {
      final settings = await widget.repository.fetchWorkspaceSettings(
        widget.workspaceId,
      );
      if (!mounted) return;
      setState(() {
        _preferences = settings.notificationPreferences;
        _savedPreferences = settings.notificationPreferences;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = workspaceErrorMessage(error);
        _preferences = const WorkspaceNotificationPreferences.defaults();
        _savedPreferences = _preferences;
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveSettings() async {
    if (!_hasChanges || _isSaving || widget.workspaceId.isEmpty) return;

    setState(() {
      _isSaving = true;
      _statusMessage = null;
    });

    try {
      final settings = await widget.repository.updateWorkspaceSettings(
        workspaceId: widget.workspaceId,
        notificationPreferences: _preferences,
      );
      if (!mounted) return;
      setState(() {
        _preferences = settings.notificationPreferences;
        _savedPreferences = settings.notificationPreferences;
        _statusMessage = 'Workspace settings saved.';
        _statusIsError = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _statusMessage = workspaceErrorMessage(error);
        _statusIsError = true;
      });
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _resetSettings() {
    setState(() {
      _preferences = _savedPreferences;
      _statusMessage = null;
      _statusIsError = false;
    });
  }

  void _toggle(_PreferenceKey key) {
    setState(() {
      _preferences = switch (key) {
        _PreferenceKey.creatorApprovalAlerts => _preferences.copyWith(
          creatorApprovalAlerts: !_preferences.creatorApprovalAlerts,
        ),
        _PreferenceKey.messageMentions => _preferences.copyWith(
          messageMentions: !_preferences.messageMentions,
        ),
        _PreferenceKey.offerContractUpdates => _preferences.copyWith(
          offerContractUpdates: !_preferences.offerContractUpdates,
        ),
        _PreferenceKey.deliverableReview => _preferences.copyWith(
          deliverableReview: !_preferences.deliverableReview,
        ),
        _PreferenceKey.paymentRiskAlerts => _preferences.copyWith(
          paymentRiskAlerts: !_preferences.paymentRiskAlerts,
        ),
        _PreferenceKey.premiumIntentTeasers => _preferences.copyWith(
          premiumIntentTeasers: !_preferences.premiumIntentTeasers,
        ),
        _PreferenceKey.weeklyBrandDigest => _preferences.copyWith(
          weeklyBrandDigest: !_preferences.weeklyBrandDigest,
        ),
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = _SettingsPalette.of(context);
    final user = widget.user;
    final role = workspaceRoleLabelFor(user?.systemRole);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SettingsSummaryPanel(
          palette: palette,
          enabledAlerts: _preferences.enabledCount,
          isLoading: _isLoading,
          roleLabel: role,
        ),
        const SizedBox(height: 16),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _SettingsNotice(
              palette: palette,
              message: _error!,
              isError: true,
              actionLabel: 'Retry',
              onAction: _loadSettings,
            ),
          ),
        if (_statusMessage != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _SettingsNotice(
              palette: palette,
              message: _statusMessage!,
              isError: _statusIsError,
            ),
          ),
        _WorkspaceIdentityCard(
          palette: palette,
          user: user,
          workspaceId: widget.workspaceId,
        ),
        const SizedBox(height: 16),
        _NotificationPreferencesCard(
          palette: palette,
          preferences: _preferences,
          isBusy: _isLoading || _isSaving,
          hasChanges: _hasChanges,
          onToggle: _toggle,
          onReset: _resetSettings,
          onSave: _saveSettings,
        ),
        const SizedBox(height: 16),
        _PolicySection(
          palette: palette,
          title: 'Campaign defaults',
          icon: Icons.calendar_month_outlined,
          rows: _campaignDefaults,
        ),
        const SizedBox(height: 16),
        _PolicySection(
          palette: palette,
          title: 'Approval workflow',
          icon: Icons.edit_document,
          rows: _approvalPolicies,
        ),
        const SizedBox(height: 16),
        _CommercialTermsCard(palette: palette),
        const SizedBox(height: 16),
        _AccessGuardrailsCard(
          palette: palette,
          roleLabel: role,
          canEdit:
              user?.systemRole == SystemRole.brand ||
              user?.systemRole == SystemRole.agency,
        ),
        const SizedBox(height: 16),
        _InsightPreviewCard(palette: palette),
        const SizedBox(height: 16),
        _SettingsNotice(
          palette: palette,
          message:
              'Role, approval, and payment-sensitive changes should be reviewed by a workspace owner before launch.',
          isError: false,
          icon: Icons.tune_rounded,
        ),
      ],
    );
  }
}

class _SettingsSummaryPanel extends StatelessWidget {
  const _SettingsSummaryPanel({
    required this.palette,
    required this.enabledAlerts,
    required this.isLoading,
    required this.roleLabel,
  });

  final _SettingsPalette palette;
  final int enabledAlerts;
  final bool isLoading;
  final String roleLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.settings_outlined,
                  color: palette.accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Workspace settings',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      roleLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: palette.textMuted,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                isLoading ? '--' : '$enabledAlerts',
                style: AppTextStyles.headlineSmall.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: palette.border, height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              _SettingsMiniStat(
                palette: palette,
                label: 'Approvals',
                value: '4',
                color: palette.accent,
                icon: Icons.verified_user_outlined,
              ),
              const SizedBox(width: 8),
              _SettingsMiniStat(
                palette: palette,
                label: 'Review SLA',
                value: '3d',
                color: palette.warning,
                icon: Icons.schedule_rounded,
              ),
              const SizedBox(width: 8),
              _SettingsMiniStat(
                palette: palette,
                label: 'Terms',
                value: 'Private',
                color: palette.success,
                icon: Icons.lock_outline_rounded,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingsMiniStat extends StatelessWidget {
  const _SettingsMiniStat({
    required this.palette,
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final _SettingsPalette palette;
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        constraints: const BoxConstraints(minHeight: 70),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: palette.textMuted,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ],
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: AppTextStyles.titleLarge.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkspaceIdentityCard extends StatelessWidget {
  const _WorkspaceIdentityCard({
    required this.palette,
    required this.user,
    required this.workspaceId,
  });

  final _SettingsPalette palette;
  final AuthUser? user;
  final String workspaceId;

  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
      palette: palette,
      title: 'Workspace identity',
      icon: Icons.business_outlined,
      child: Column(
        children: [
          _IdentityRow(
            palette: palette,
            label: 'Workspace name',
            value: workspaceNameFor(user),
          ),
          const SizedBox(height: 8),
          _IdentityRow(
            palette: palette,
            label: 'Public handle',
            value: '@${_workspaceHandle(user)}',
          ),
          const SizedBox(height: 8),
          _IdentityRow(
            palette: palette,
            label: 'Workspace ID',
            value: workspaceId.isEmpty ? 'Not available' : workspaceId,
          ),
          const SizedBox(height: 10),
          Text(
            'Identity edits are synced from the web workspace owner tools. Notification rules can be updated here.',
            style: AppTextStyles.bodySmall.copyWith(
              color: palette.textMuted,
              height: 1.4,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _IdentityRow extends StatelessWidget {
  const _IdentityRow({
    required this.palette,
    required this.label,
    required this.value,
  });

  final _SettingsPalette palette;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.control,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                color: palette.textMuted,
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: AppTextStyles.bodySmall.copyWith(
                color: palette.textPrimary,
                fontWeight: FontWeight.w800,
                letterSpacing: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationPreferencesCard extends StatelessWidget {
  const _NotificationPreferencesCard({
    required this.palette,
    required this.preferences,
    required this.isBusy,
    required this.hasChanges,
    required this.onToggle,
    required this.onReset,
    required this.onSave,
  });

  final _SettingsPalette palette;
  final WorkspaceNotificationPreferences preferences;
  final bool isBusy;
  final bool hasChanges;
  final ValueChanged<_PreferenceKey> onToggle;
  final VoidCallback onReset;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final rows = _preferenceRows(preferences);
    return _SettingsCard(
      palette: palette,
      title: 'Notification preferences',
      icon: Icons.notifications_none_rounded,
      trailing: hasChanges
          ? _SmallPill(
              palette: palette,
              label: 'Unsaved',
              color: palette.warning,
            )
          : null,
      child: Column(
        children: [
          for (final row in rows) ...[
            _PreferenceToggleRow(
              palette: palette,
              row: row,
              isBusy: isBusy,
              onToggle: () => onToggle(row.key),
            ),
            if (row != rows.last) const SizedBox(height: 8),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: hasChanges && !isBusy ? onReset : null,
                  icon: const Icon(Icons.restart_alt_rounded, size: 17),
                  label: const Text('Reset'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: palette.textPrimary,
                    side: BorderSide(color: palette.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: hasChanges && !isBusy ? onSave : null,
                  icon: isBusy
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined, size: 17),
                  label: Text(isBusy ? 'Saving' : 'Save'),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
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

class _PreferenceToggleRow extends StatelessWidget {
  const _PreferenceToggleRow({
    required this.palette,
    required this.row,
    required this.isBusy,
    required this.onToggle,
  });

  final _SettingsPalette palette;
  final _PreferenceRow row;
  final bool isBusy;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.control,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.label,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  row.description,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: palette.textMuted,
                    height: 1.35,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch.adaptive(
            value: row.enabled,
            onChanged: isBusy ? null : (_) => onToggle(),
            activeThumbColor: palette.accent,
            activeTrackColor: palette.accent.withValues(alpha: 0.35),
          ),
        ],
      ),
    );
  }
}

class _PolicySection extends StatelessWidget {
  const _PolicySection({
    required this.palette,
    required this.title,
    required this.icon,
    required this.rows,
  });

  final _SettingsPalette palette;
  final String title;
  final IconData icon;
  final List<_PolicyRow> rows;

  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
      palette: palette,
      title: title,
      icon: icon,
      child: Column(
        children: [
          for (final row in rows) ...[
            _PolicyCard(palette: palette, row: row),
            if (row != rows.last) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _PolicyCard extends StatelessWidget {
  const _PolicyCard({required this.palette, required this.row});

  final _SettingsPalette palette;
  final _PolicyRow row;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.control,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  row.label,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                  ),
                ),
              ),
              _SmallPill(
                palette: palette,
                label: row.value,
                color: palette.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            row.detail,
            style: AppTextStyles.bodySmall.copyWith(
              color: palette.textMuted,
              height: 1.35,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _CommercialTermsCard extends StatelessWidget {
  const _CommercialTermsCard({required this.palette});

  final _SettingsPalette palette;

  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
      palette: palette,
      title: 'Commercial terms',
      icon: Icons.shield_outlined,
      child: Column(
        children: [
          _StatusRow(
            palette: palette,
            label: 'Workspace agreement',
            value: 'Managed',
            detail:
                'Pricing, platform terms, and payment commercials stay outside the operational UI.',
          ),
          const SizedBox(height: 8),
          _StatusRow(
            palette: palette,
            label: 'Escrow policy',
            value: 'Per contract',
            detail:
                'Release rules are governed by the signed offer and review window.',
          ),
          const SizedBox(height: 8),
          _StatusRow(
            palette: palette,
            label: 'Finance visibility',
            value: 'Restricted',
            detail:
                'Only approved finance roles should see sensitive payout detail.',
          ),
        ],
      ),
    );
  }
}

class _AccessGuardrailsCard extends StatelessWidget {
  const _AccessGuardrailsCard({
    required this.palette,
    required this.roleLabel,
    required this.canEdit,
  });

  final _SettingsPalette palette;
  final String roleLabel;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
      palette: palette,
      title: 'Access guardrails',
      icon: Icons.key_outlined,
      child: Column(
        children: [
          _AccessRow(palette: palette, label: 'Owner seats', value: '1 active'),
          const SizedBox(height: 8),
          _AccessRow(palette: palette, label: 'Current role', value: roleLabel),
          const SizedBox(height: 8),
          _AccessRow(
            palette: palette,
            label: 'Settings access',
            value: canEdit ? 'enabled' : 'view only',
          ),
        ],
      ),
    );
  }
}

class _InsightPreviewCard extends StatelessWidget {
  const _InsightPreviewCard({required this.palette});

  final _SettingsPalette palette;

  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
      palette: palette,
      title: 'Locked insight previews',
      icon: Icons.lock_outline_rounded,
      child: Column(
        children: [
          for (final item in _insightTeasers) ...[
            _InsightTile(palette: palette, item: item),
            if (item != _insightTeasers.last) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.palette,
    required this.label,
    required this.value,
    required this.detail,
  });

  final _SettingsPalette palette;
  final String label;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.control,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                  ),
                ),
              ),
              _SmallPill(palette: palette, label: value, color: palette.accent),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            detail,
            style: AppTextStyles.bodySmall.copyWith(
              color: palette.textMuted,
              height: 1.35,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _AccessRow extends StatelessWidget {
  const _AccessRow({
    required this.palette,
    required this.label,
    required this.value,
  });

  final _SettingsPalette palette;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.control,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.bodyMedium.copyWith(
                color: palette.textPrimary,
                fontWeight: FontWeight.w800,
                letterSpacing: 0,
              ),
            ),
          ),
          _SmallPill(palette: palette, label: value, color: palette.textMuted),
        ],
      ),
    );
  }
}

class _InsightTile extends StatelessWidget {
  const _InsightTile({required this.palette, required this.item});

  final _SettingsPalette palette;
  final _InsightItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.warning.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_outline_rounded, size: 18, color: palette.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.label,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.copy,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: palette.textSecondary,
                    height: 1.35,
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

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.palette,
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
  });

  final _SettingsPalette palette;
  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: palette.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0,
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _SettingsNotice extends StatelessWidget {
  const _SettingsNotice({
    required this.palette,
    required this.message,
    required this.isError,
    this.icon,
    this.actionLabel,
    this.onAction,
  });

  final _SettingsPalette palette;
  final String message;
  final bool isError;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final color = isError ? palette.error : palette.warning;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon ?? (isError ? Icons.error_outline : Icons.info_outline),
            size: 18,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.bodySmall.copyWith(
                color: palette.textSecondary,
                height: 1.4,
                letterSpacing: 0,
              ),
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(width: 8),
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

class _SmallPill extends StatelessWidget {
  const _SmallPill({
    required this.palette,
    required this.label,
    required this.color,
  });

  final _SettingsPalette palette;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.2)),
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

@immutable
class _SettingsPalette {
  const _SettingsPalette({
    required this.card,
    required this.control,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.success,
    required this.warning,
    required this.error,
  });

  final Color card;
  final Color control;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color success;
  final Color warning;
  final Color error;

  static _SettingsPalette of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return const _SettingsPalette(
        card: Color(0xFF0D1A26),
        control: Color(0xFF0B1220),
        border: Color(0x1FFFFFFF),
        textPrimary: Colors.white,
        textSecondary: Color(0xFFCBD5E1),
        textMuted: Color(0xFF94A3B8),
        accent: Color(0xFF22D3EE),
        success: Color(0xFF34D399),
        warning: Color(0xFFFBBF24),
        error: Color(0xFFFB7185),
      );
    }
    return const _SettingsPalette(
      card: Colors.white,
      control: Color(0xFFF8FAFC),
      border: Color(0xFFE2E8F0),
      textPrimary: Color(0xFF0F172A),
      textSecondary: Color(0xFF475569),
      textMuted: Color(0xFF64748B),
      accent: Color(0xFF0891B2),
      success: Color(0xFF047857),
      warning: Color(0xFFC2410C),
      error: Color(0xFFBE123C),
    );
  }
}

enum _PreferenceKey {
  creatorApprovalAlerts,
  messageMentions,
  offerContractUpdates,
  deliverableReview,
  paymentRiskAlerts,
  premiumIntentTeasers,
  weeklyBrandDigest,
}

class _PreferenceRow {
  const _PreferenceRow({
    required this.key,
    required this.label,
    required this.description,
    required this.enabled,
  });

  final _PreferenceKey key;
  final String label;
  final String description;
  final bool enabled;
}

class _PolicyRow {
  const _PolicyRow({
    required this.label,
    required this.value,
    required this.detail,
  });

  final String label;
  final String value;
  final String detail;
}

class _InsightItem {
  const _InsightItem({required this.label, required this.copy});

  final String label;
  final String copy;
}

List<_PreferenceRow> _preferenceRows(
  WorkspaceNotificationPreferences preferences,
) => [
  _PreferenceRow(
    key: _PreferenceKey.creatorApprovalAlerts,
    label: 'New creator applications',
    description:
        'Notify campaign owners when a creator applies or changes application status.',
    enabled: preferences.creatorApprovalAlerts,
  ),
  _PreferenceRow(
    key: _PreferenceKey.messageMentions,
    label: 'Messages and mentions',
    description:
        'Send alerts when a teammate, creator, or brand contact needs a response.',
    enabled: preferences.messageMentions,
  ),
  _PreferenceRow(
    key: _PreferenceKey.offerContractUpdates,
    label: 'Offer and contract movement',
    description:
        'Track counter-offers, signature status, and contract stage changes.',
    enabled: preferences.offerContractUpdates,
  ),
  _PreferenceRow(
    key: _PreferenceKey.deliverableReview,
    label: 'Deliverable review deadlines',
    description:
        'Warn owners before approval windows close or feedback becomes overdue.',
    enabled: preferences.deliverableReview,
  ),
  _PreferenceRow(
    key: _PreferenceKey.paymentRiskAlerts,
    label: 'Payment and escrow risk',
    description:
        'Flag unfunded work, delayed escrow, and payout-sensitive exceptions.',
    enabled: preferences.paymentRiskAlerts,
  ),
  _PreferenceRow(
    key: _PreferenceKey.premiumIntentTeasers,
    label: 'Premium insight teasers',
    description:
        'Show anonymized signals without exposing identity or private details.',
    enabled: preferences.premiumIntentTeasers,
  ),
  _PreferenceRow(
    key: _PreferenceKey.weeklyBrandDigest,
    label: 'Weekly workspace digest',
    description: 'Send a summary of campaign, creator, and approval movement.',
    enabled: preferences.weeklyBrandDigest,
  ),
];

const _campaignDefaults = [
  _PolicyRow(
    label: 'Application review window',
    value: '3 business days',
    detail: 'Default response SLA for new campaign applications.',
  ),
  _PolicyRow(
    label: 'Deliverable review window',
    value: '14 days',
    detail: 'Default approval window before escalation reminders begin.',
  ),
  _PolicyRow(
    label: 'Default campaign owner',
    value: 'Workspace owner',
    detail: 'Used when a campaign has no assigned operator.',
  ),
  _PolicyRow(
    label: 'Usage rights note',
    value: 'Set per campaign',
    detail: 'Keeps legal and commercial language out of global defaults.',
  ),
];

const _approvalPolicies = [
  _PolicyRow(
    label: 'Creator approval',
    value: 'Manager or above',
    detail: 'Campaign operators can shortlist and approve applicants.',
  ),
  _PolicyRow(
    label: 'Deliverable approval',
    value: 'Admin review',
    detail: 'Final content approval stays with workspace admins.',
  ),
  _PolicyRow(
    label: 'Contract sign-off',
    value: 'Owner required',
    detail: 'Sensitive terms require explicit owner confirmation.',
  ),
  _PolicyRow(
    label: 'Payment-sensitive actions',
    value: 'Owner + finance',
    detail: 'Escrow release and exception handling remain gated.',
  ),
];

const _insightTeasers = [
  _InsightItem(
    label: 'Qualified profile activity',
    copy: 'A high-fit creator viewed your campaign workspace.',
  ),
  _InsightItem(
    label: 'Intent signal',
    copy: 'New intent activity appeared around a campaign category.',
  ),
  _InsightItem(
    label: 'Search insight',
    copy: 'Workspace visibility increased in a relevant creator search.',
  ),
];

String _workspaceHandle(AuthUser? user) {
  final name = workspaceNameFor(user).toLowerCase();
  final slug = name
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  if (slug.isNotEmpty) return slug;
  return user?.username ?? 'workspace';
}
