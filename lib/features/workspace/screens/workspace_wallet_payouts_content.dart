import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../data/workspace_api_service.dart';
import '../data/workspace_models.dart';

class WorkspaceWalletPayoutsContent extends StatefulWidget {
  const WorkspaceWalletPayoutsContent({super.key, required this.repository});

  final WorkspaceRepository repository;

  @override
  State<WorkspaceWalletPayoutsContent> createState() =>
      _WorkspaceWalletPayoutsContentState();
}

class _WorkspaceWalletPayoutsContentState
    extends State<WorkspaceWalletPayoutsContent> {
  final TextEditingController _searchController = TextEditingController();

  WorkspacePayouts _payouts = WorkspacePayouts.empty();
  bool _isLoading = true;
  String? _error;
  String _query = '';
  String _filter = 'ALL';
  String _sort = 'recent';

  @override
  void initState() {
    super.initState();
    _loadPayouts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPayouts() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final payouts = await widget.repository.fetchWorkspacePayouts(limit: 50);
      if (!mounted) return;
      setState(() => _payouts = payouts);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _walletPayoutErrorMessage(error));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<WorkspacePayoutRecord> get _filteredPayouts {
    final normalizedQuery = _query.trim().toLowerCase();
    final filtered = _payouts.payouts.where((record) {
      final matchesFilter = _filter == 'ALL' || record.status == _filter;
      final haystack = [
        record.title,
        record.creatorName,
        record.creatorHandle,
        record.status,
        record.nextAction,
      ].whereType<String>().join(' ').toLowerCase();
      final matchesSearch =
          normalizedQuery.isEmpty || haystack.contains(normalizedQuery);
      return matchesFilter && matchesSearch;
    }).toList();

    filtered.sort((left, right) {
      switch (_sort) {
        case 'dueDate':
          final leftDue = left.dueDate;
          final rightDue = right.dueDate;
          if (leftDue == null && rightDue == null) return 0;
          if (leftDue == null) return 1;
          if (rightDue == null) return -1;
          return leftDue.compareTo(rightDue);
        case 'brandTotal':
          return right.brandTotalCost.compareTo(left.brandTotalCost);
        case 'creatorNet':
          return right.netPayout.compareTo(left.netPayout);
        default:
          final leftDate = left.lastUpdatedAt;
          final rightDate = right.lastUpdatedAt;
          if (leftDate == null && rightDate == null) return 0;
          if (leftDate == null) return 1;
          if (rightDate == null) return -1;
          return rightDate.compareTo(leftDate);
      }
    });

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final palette = _WalletPayoutPalette.of(context);
    final filteredPayouts = _filteredPayouts;
    final currency = _payouts.payouts.isEmpty
        ? 'INR'
        : _payouts.payouts.first.currency;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _WalletPayoutSummaryPanel(
          palette: palette,
          summary: _payouts.summary,
          currency: currency,
          isLoading: _isLoading,
        ),
        const SizedBox(height: 16),
        _PayoutFeedPanel(
          palette: palette,
          isLoading: _isLoading,
          error: _error,
          payouts: filteredPayouts,
          totalCount: _payouts.payouts.length,
          filter: _filter,
          sort: _sort,
          searchController: _searchController,
          onSearchChanged: (value) => setState(() => _query = value),
          onFilterChanged: (value) => setState(() => _filter = value),
          onSortChanged: (value) => setState(() => _sort = value),
          onRetry: _loadPayouts,
        ),
      ],
    );
  }
}

class _WalletPayoutSummaryPanel extends StatelessWidget {
  const _WalletPayoutSummaryPanel({
    required this.palette,
    required this.summary,
    required this.currency,
    required this.isLoading,
  });

  final _WalletPayoutPalette palette;
  final WorkspacePayoutsSummary summary;
  final String currency;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return _SkeletonBox(palette: palette, height: 168);
    }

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
                  Icons.verified_user_outlined,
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
                      'Escrow & payouts',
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
                      '${summary.heldCount} funded hold${summary.heldCount == 1 ? '' : 's'}',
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
                _formatWalletAmount(summary.totalEscrowAmount, currency),
                style: AppTextStyles.titleLarge.copyWith(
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
              _WalletMiniStat(
                palette: palette,
                label: 'Pending',
                value: summary.scheduledCount,
                color: palette.warning,
                icon: Icons.pending_actions_outlined,
              ),
              const SizedBox(width: 8),
              _WalletMiniStat(
                palette: palette,
                label: 'Review',
                value: summary.reviewCount,
                color: palette.accent,
                icon: Icons.rate_review_outlined,
              ),
              const SizedBox(width: 8),
              _WalletMiniStat(
                palette: palette,
                label: 'Settled',
                value: summary.paidCount,
                color: palette.success,
                icon: Icons.payments_outlined,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WalletMiniStat extends StatelessWidget {
  const _WalletMiniStat({
    required this.palette,
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final _WalletPayoutPalette palette;
  final String label;
  final int value;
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
            Text(
              '$value',
              style: AppTextStyles.titleLarge.copyWith(
                color: palette.textPrimary,
                fontWeight: FontWeight.w900,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PayoutFeedPanel extends StatelessWidget {
  const _PayoutFeedPanel({
    required this.palette,
    required this.isLoading,
    required this.error,
    required this.payouts,
    required this.totalCount,
    required this.filter,
    required this.sort,
    required this.searchController,
    required this.onSearchChanged,
    required this.onFilterChanged,
    required this.onSortChanged,
    required this.onRetry,
  });

  final _WalletPayoutPalette palette;
  final bool isLoading;
  final String? error;
  final List<WorkspacePayoutRecord> payouts;
  final int totalCount;
  final String filter;
  final String sort;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onFilterChanged;
  final ValueChanged<String> onSortChanged;
  final VoidCallback onRetry;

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
          Text(
            'Payout feed',
            style: AppTextStyles.labelSmall.copyWith(
              color: palette.textMuted,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _filterLabel(filter),
            style: AppTextStyles.titleLarge.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w900,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 12),
          _PayoutSearchField(
            palette: palette,
            controller: searchController,
            onChanged: onSearchChanged,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _PayoutSelect(
                  palette: palette,
                  value: filter,
                  icon: Icons.filter_list_rounded,
                  items: const [
                    DropdownMenuItem(value: 'ALL', child: Text('All')),
                    DropdownMenuItem(
                      value: 'SCHEDULED',
                      child: Text('Pending'),
                    ),
                    DropdownMenuItem(
                      value: 'HELD_IN_ESCROW',
                      child: Text('Escrow'),
                    ),
                    DropdownMenuItem(
                      value: 'AWAITING_REVIEW',
                      child: Text('Review'),
                    ),
                    DropdownMenuItem(value: 'PAID', child: Text('Paid')),
                  ],
                  onChanged: (value) {
                    if (value != null) onFilterChanged(value);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _PayoutSelect(
                  palette: palette,
                  value: sort,
                  icon: Icons.swap_vert_rounded,
                  items: const [
                    DropdownMenuItem(value: 'recent', child: Text('Recent')),
                    DropdownMenuItem(value: 'dueDate', child: Text('Due date')),
                    DropdownMenuItem(
                      value: 'brandTotal',
                      child: Text('Payment'),
                    ),
                    DropdownMenuItem(
                      value: 'creatorNet',
                      child: Text('Creator'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) onSortChanged(value);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (isLoading)
            Column(
              children: [
                _SkeletonBox(palette: palette, height: 164),
                const SizedBox(height: 10),
                _SkeletonBox(palette: palette, height: 164),
              ],
            )
          else if (error != null)
            _PayoutInlineState(
              palette: palette,
              icon: Icons.cloud_off_outlined,
              text: error!,
              actionLabel: 'Retry',
              onAction: onRetry,
            )
          else if (payouts.isEmpty)
            _PayoutInlineState(
              palette: palette,
              icon: Icons.check_circle_outline_rounded,
              text: totalCount == 0
                  ? 'Offers that reach payment will appear here.'
                  : 'No payouts match the current filters.',
            )
          else ...[
            for (final payout in payouts)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _PayoutRecordCard(palette: palette, record: payout),
              ),
            Divider(color: palette.border, height: 1),
            const SizedBox(height: 12),
            Text(
              'Showing ${payouts.length} of $totalCount',
              style: AppTextStyles.bodySmall.copyWith(
                color: palette.textMuted,
                fontWeight: FontWeight.w600,
                letterSpacing: 0,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PayoutSearchField extends StatelessWidget {
  const _PayoutSearchField({
    required this.palette,
    required this.controller,
    required this.onChanged,
  });

  final _WalletPayoutPalette palette;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: AppTextStyles.bodyMedium.copyWith(
        color: palette.textPrimary,
        fontSize: 14,
      ),
      cursorColor: palette.accent,
      decoration: InputDecoration(
        hintText: 'Search title or creator',
        hintStyle: AppTextStyles.bodyMedium.copyWith(
          color: palette.textMuted,
          fontSize: 14,
          letterSpacing: 0,
        ),
        prefixIcon: Icon(Icons.search, color: palette.textMuted, size: 19),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 38,
          minHeight: 42,
        ),
        isDense: true,
        filled: true,
        fillColor: palette.control,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: palette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: palette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: palette.accent),
        ),
      ),
    );
  }
}

class _PayoutSelect extends StatelessWidget {
  const _PayoutSelect({
    required this.palette,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.icon,
  });

  final _WalletPayoutPalette palette;
  final String value;
  final List<DropdownMenuItem<String>> items;
  final ValueChanged<String?> onChanged;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      items: items,
      onChanged: onChanged,
      isExpanded: true,
      dropdownColor: palette.card,
      iconEnabledColor: palette.textSecondary,
      style: AppTextStyles.bodyMedium.copyWith(
        color: palette.textPrimary,
        fontWeight: FontWeight.w800,
        fontSize: 13,
        letterSpacing: 0,
      ),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, size: 17, color: palette.textMuted),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 34,
          minHeight: 40,
        ),
        isDense: true,
        filled: true,
        fillColor: palette.control,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: palette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: palette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: palette.accent),
        ),
      ),
    );
  }
}

class _PayoutRecordCard extends StatelessWidget {
  const _PayoutRecordCard({required this.palette, required this.record});

  final _WalletPayoutPalette palette;
  final WorkspacePayoutRecord record;

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(record.status, palette);
    final directionLabel = record.direction == 'OUTBOUND'
        ? 'Payout sent'
        : 'In escrow';
    final actionLabel = _actionLabel(record.status);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.panel,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  record.isDisputed
                      ? Icons.report_problem_outlined
                      : Icons.verified_user_outlined,
                  color: statusColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        record.creatorName,
                        if (record.creatorHandle != null) record.creatorHandle!,
                      ].join('  '),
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
              const SizedBox(width: 8),
              _StatusPill(
                palette: palette,
                label: _statusLabel(record.status),
                color: statusColor,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _PayoutMiniMetric(
                palette: palette,
                label: 'Deal',
                value: _formatWalletAmount(record.dealValue, record.currency),
              ),
              const SizedBox(width: 8),
              _PayoutMiniMetric(
                palette: palette,
                label: 'You pay',
                value: record.brandTotalCost > 0
                    ? _formatWalletAmount(
                        record.brandTotalCost,
                        record.currency,
                      )
                    : '-',
              ),
              const SizedBox(width: 8),
              _PayoutMiniMetric(
                palette: palette,
                label: 'Creator',
                value: record.netPayout > 0
                    ? _formatWalletAmount(record.netPayout, record.currency)
                    : '-',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: palette.control,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: palette.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.nextAction,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: palette.textSecondary,
                    height: 1.4,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _InfoChip(
                      palette: palette,
                      icon: Icons.calendar_month_outlined,
                      label: _formatPayoutDate(record.dueDate),
                    ),
                    _InfoChip(
                      palette: palette,
                      icon: Icons.account_balance_outlined,
                      label: 'Razorpay',
                    ),
                    _InfoChip(
                      palette: palette,
                      icon: Icons.sync_rounded,
                      label: directionLabel,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Updated ${_formatRelative(record.lastUpdatedAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: palette.textMuted,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _StatusPill(
                palette: palette,
                label: actionLabel,
                color: palette.textPrimary,
                filled: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PayoutMiniMetric extends StatelessWidget {
  const _PayoutMiniMetric({
    required this.palette,
    required this.label,
    required this.value,
  });

  final _WalletPayoutPalette palette;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        decoration: BoxDecoration(
          color: palette.control,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: palette.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelSmall.copyWith(
                color: palette.textMuted,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: AppTextStyles.bodySmall.copyWith(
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

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.palette,
    required this.label,
    required this.color,
    this.filled = false,
  });

  final _WalletPayoutPalette palette;
  final String label;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: filled ? color : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: filled ? Colors.transparent : color.withValues(alpha: 0.35),
        ),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: filled ? palette.selectedText : color,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.palette,
    required this.icon,
    required this.label,
  });

  final _WalletPayoutPalette palette;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: palette.panel,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: palette.textMuted),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: palette.textSecondary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _PayoutInlineState extends StatelessWidget {
  const _PayoutInlineState({
    required this.palette,
    required this.icon,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  final _WalletPayoutPalette palette;
  final IconData icon;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.panel,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: palette.textMuted),
          const SizedBox(height: 10),
          Text(
            text,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: palette.textSecondary,
              letterSpacing: 0,
              height: 1.4,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({required this.palette, required this.height});

  final _WalletPayoutPalette palette;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.border),
      ),
      child: Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: palette.accent,
          ),
        ),
      ),
    );
  }
}

@immutable
class _WalletPayoutPalette {
  const _WalletPayoutPalette({
    required this.card,
    required this.panel,
    required this.control,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.selectedText,
    required this.accent,
    required this.success,
    required this.warning,
    required this.error,
  });

  final Color card;
  final Color panel;
  final Color control;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color selectedText;
  final Color accent;
  final Color success;
  final Color warning;
  final Color error;

  static _WalletPayoutPalette of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return const _WalletPayoutPalette(
        card: Color(0xFF0D1A26),
        panel: Color(0xFF111827),
        control: Color(0xFF0B1220),
        border: Color(0x1FFFFFFF),
        textPrimary: Colors.white,
        textSecondary: Color(0xFFCBD5E1),
        textMuted: Color(0xFF94A3B8),
        selectedText: Color(0xFF09121A),
        accent: Color(0xFF22D3EE),
        success: Color(0xFF34D399),
        warning: Color(0xFFFBBF24),
        error: Color(0xFFFB7185),
      );
    }
    return const _WalletPayoutPalette(
      card: Colors.white,
      panel: Color(0xFFF8FAFC),
      control: Colors.white,
      border: Color(0xFFE2E8F0),
      textPrimary: Color(0xFF0F172A),
      textSecondary: Color(0xFF475569),
      textMuted: Color(0xFF64748B),
      selectedText: Colors.white,
      accent: Color(0xFF0891B2),
      success: Color(0xFF047857),
      warning: Color(0xFFC2410C),
      error: Color(0xFFBE123C),
    );
  }
}

String _filterLabel(String filter) {
  return switch (filter) {
    'SCHEDULED' => 'Pending payment',
    'HELD_IN_ESCROW' => 'Escrow',
    'AWAITING_REVIEW' => 'In review',
    'PAID' => 'Paid',
    _ => 'All payouts',
  };
}

String _statusLabel(String status) {
  return switch (status) {
    'SCHEDULED' => 'Pending',
    'HELD_IN_ESCROW' => 'Escrow',
    'AWAITING_REVIEW' => 'Review',
    'PAID' => 'Paid',
    _ => status,
  };
}

Color _statusColor(String status, _WalletPayoutPalette palette) {
  return switch (status) {
    'SCHEDULED' => const Color(0xFFA78BFA),
    'HELD_IN_ESCROW' => palette.warning,
    'AWAITING_REVIEW' => palette.accent,
    'PAID' => palette.success,
    _ => palette.textMuted,
  };
}

String _actionLabel(String status) {
  return switch (status) {
    'SCHEDULED' => 'Complete',
    'HELD_IN_ESCROW' => 'View escrow',
    'AWAITING_REVIEW' => 'Review',
    _ => 'Open offer',
  };
}

String _formatWalletAmount(num value, String currency) {
  final symbol = switch (currency.toUpperCase()) {
    'INR' => '₹',
    'GBP' => '£',
    'EUR' => '€',
    'USD' => r'$',
    _ => '${currency.toUpperCase()} ',
  };
  if (value >= 100000) {
    return '$symbol${(value / 100000).toStringAsFixed(1).replaceAll('.0', '')}L';
  }
  if (value >= 1000) {
    return '$symbol${(value / 1000).toStringAsFixed(value >= 10000 ? 0 : 1).replaceAll('.0', '')}k';
  }
  return '$symbol${value.round()}';
}

String _formatPayoutDate(DateTime? value) {
  if (value == null) return 'No deadline';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${value.day} ${months[value.month - 1]}';
}

String _formatRelative(DateTime? value) {
  if (value == null) return 'recently';
  final diff = DateTime.now().difference(value);
  if (diff.inMinutes < 2) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays == 1) return 'yesterday';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return _formatPayoutDate(value);
}

String _walletPayoutErrorMessage(Object error) {
  final message = error.toString().replaceFirst('Exception: ', '').trim();
  if (message.isEmpty) return 'We could not load payouts right now.';
  return message;
}
