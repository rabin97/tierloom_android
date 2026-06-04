import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import '../data/wallet_api_service.dart';
import '../data/wallet_models.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key, WalletRepository? repository, this.onBack})
    : _repository = repository;

  final WalletRepository? _repository;
  final VoidCallback? onBack;

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  static const _pageSize = 8;

  late final WalletRepository _repository;
  late final bool _ownsRepository;
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  WalletRecord? _wallet;
  WalletTransactionFilter _activeFilter = WalletTransactionFilter.all;
  WalletTransactionSort _sort = WalletTransactionSort.recent;
  String _query = '';
  int _visibleCount = _pageSize;
  bool _isInitialLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repository = widget._repository ?? WalletApiService();
    _ownsRepository = widget._repository == null;
    _scrollController.addListener(_maybeRevealMore);
    _searchController.addListener(_onSearchChanged);
    _loadWallet();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _scrollController.removeListener(_maybeRevealMore);
    _scrollController.dispose();
    if (_ownsRepository) _repository.close();
    super.dispose();
  }

  Future<void> _loadWallet({bool refresh = false}) async {
    if (refresh) {
      setState(() {
        _error = null;
      });
    } else {
      setState(() {
        _isInitialLoading = true;
        _error = null;
      });
    }

    try {
      final wallet = await _repository.fetchWallet();
      if (!mounted) return;
      setState(() {
        _wallet = wallet;
        _visibleCount = _pageSize;
      });
      _queueRevealIfNeeded();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = walletErrorMessage(error));
    } finally {
      if (mounted) {
        setState(() {
          _isInitialLoading = false;
        });
      }
    }
  }

  void _onSearchChanged() {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() {
        _query = _searchController.text.trim().toLowerCase();
        _visibleCount = _pageSize;
      });
      _queueRevealIfNeeded();
    });
  }

  void _setFilter(WalletTransactionFilter filter) {
    if (_activeFilter == filter) return;
    setState(() {
      _activeFilter = filter;
      _visibleCount = _pageSize;
    });
    _queueRevealIfNeeded();
  }

  void _setSort(WalletTransactionSort sort) {
    if (_sort == sort) return;
    setState(() {
      _sort = sort;
      _visibleCount = _pageSize;
    });
  }

  void _maybeRevealMore() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.extentAfter >= 700) return;
    final total = _filteredTransactions.length;
    if (_visibleCount >= total) return;
    setState(() => _visibleCount = math.min(_visibleCount + _pageSize, total));
  }

  void _queueRevealIfNeeded() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _maybeRevealMore();
    });
  }

  List<WalletTransactionRecord> get _filteredTransactions {
    final wallet = _wallet;
    if (wallet == null) return const [];
    final filtered = wallet.transactions.where((item) {
      if (_activeFilter != WalletTransactionFilter.all &&
          item.filter != _activeFilter) {
        return false;
      }
      if (_query.isEmpty) return true;
      return item.title.toLowerCase().contains(_query) ||
          item.id.toLowerCase().contains(_query) ||
          (item.offerId?.toLowerCase().contains(_query) ?? false);
    }).toList();

    filtered.sort((a, b) {
      if (_sort == WalletTransactionSort.amount) {
        return b.amount.compareTo(a.amount);
      }
      final aDate = a.date ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = b.date ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });
    return filtered;
  }

  Future<void> _openWithdrawSheet() async {
    final wallet = _wallet;
    if (wallet == null) return;
    final completed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _WithdrawSheet(
        repository: _repository,
        availableBalance: wallet.balance,
        currency: wallet.currency,
      ),
    );
    if (completed == true) await _loadWallet(refresh: true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = WalletColors.of(context);

    return Material(
      color: colors.background,
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: colors.accent,
          onRefresh: () => _loadWallet(refresh: true),
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: _WalletHeader(colors: colors, onBack: widget.onBack),
              ),
              if (_isInitialLoading)
                SliverToBoxAdapter(child: _WalletSkeleton(colors: colors))
              else if (_wallet == null && _error != null)
                SliverFillRemaining(
                  child: _WalletEmptyOrError(
                    colors: colors,
                    icon: Icons.error_outline_rounded,
                    title: 'Failed to load wallet data',
                    message: _error!,
                    actionLabel: 'Try again',
                    onAction: () => _loadWallet(),
                  ),
                )
              else if (_wallet != null) ...[
                SliverToBoxAdapter(
                  child: _WalletOverview(
                    wallet: _wallet!,
                    colors: colors,
                    canWithdraw: _canWithdraw(_wallet!),
                    withdrawReason: _withdrawReason(_wallet!),
                    onWithdraw: _openWithdrawSheet,
                  ),
                ),
                SliverToBoxAdapter(
                  child: _TransactionControls(
                    colors: colors,
                    activeFilter: _activeFilter,
                    sort: _sort,
                    searchController: _searchController,
                    onFilterChanged: _setFilter,
                    onSortChanged: _setSort,
                  ),
                ),
                if (_filteredTransactions.isEmpty)
                  SliverToBoxAdapter(
                    child: _WalletEmptyOrError(
                      colors: colors,
                      icon: Icons.receipt_long_outlined,
                      title: 'No transactions found',
                      message: _query.isNotEmpty
                          ? 'Try a different search or filter.'
                          : 'Escrow holds, payments, and withdrawals will appear here.',
                      actionLabel: 'Reset filters',
                      onAction: () {
                        _searchController.clear();
                        _setFilter(WalletTransactionFilter.all);
                      },
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    sliver: SliverList.separated(
                      itemCount: math.min(
                        _visibleCount,
                        _filteredTransactions.length,
                      ),
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) => _TransactionCard(
                        colors: colors,
                        transaction: _filteredTransactions[index],
                      ),
                    ),
                  ),
                if (_visibleCount < _filteredTransactions.length)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 28),
                      child: OutlinedButton.icon(
                        onPressed: _maybeRevealMore,
                        icon: const Icon(Icons.expand_more_rounded),
                        label: Text(
                          'Show more transactions',
                          style: AppTextStyles.labelLarge.copyWith(
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  bool _canWithdraw(WalletRecord wallet) {
    final user = authSessionStore.user;
    return user?.systemRole == SystemRole.creator && wallet.balance >= 100;
  }

  String _withdrawReason(WalletRecord wallet) {
    final user = authSessionStore.user;
    if (user?.systemRole != SystemRole.creator) {
      return 'Only creator accounts can request withdrawals.';
    }
    if (wallet.balance < 100) {
      return 'Minimum withdrawal amount is ₹100.';
    }
    return 'Eligible for manual finance processing.';
  }
}

class _WalletHeader extends StatelessWidget {
  const _WalletHeader({required this.colors, this.onBack});

  final WalletColors colors;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final handleBack = onBack ?? () => Navigator.of(context).maybePop();

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Material(
                color: colors.iconFill,
                borderRadius: BorderRadius.circular(AppRadius.full),
                child: InkWell(
                  onTap: handleBack,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  child: SizedBox(
                    width: 42,
                    height: 42,
                    child: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 19,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Wallet',
                  style: AppTextStyles.headlineLarge.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                    height: 1.06,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Track your balance, escrow holds, and payment history.',
            style: AppTextStyles.bodyLarge.copyWith(
              color: colors.textMuted,
              letterSpacing: 0,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletOverview extends StatelessWidget {
  const _WalletOverview({
    required this.wallet,
    required this.colors,
    required this.canWithdraw,
    required this.withdrawReason,
    required this.onWithdraw,
  });

  final WalletRecord wallet;
  final WalletColors colors;
  final bool canWithdraw;
  final String withdrawReason;
  final VoidCallback onWithdraw;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: colors.accentBorder),
              gradient: LinearGradient(
                colors: [colors.accentSoft, colors.tealSoft],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AVAILABLE BALANCE',
                            style: AppTextStyles.labelMedium.copyWith(
                              color: colors.accentText,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            formatWalletCurrency(
                              wallet.balance,
                              wallet.currency,
                            ),
                            style: AppTextStyles.displaySmall.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0,
                              height: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: canWithdraw ? onWithdraw : null,
                      icon: const Icon(Icons.account_balance_outlined),
                      label: const Text('Withdraw'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  withdrawReason,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: colors.textSecondary,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.28,
            ),
            children: [
              _MetricTile(
                colors: colors,
                icon: Icons.verified_user_outlined,
                label: 'In escrow',
                value: formatWalletCurrency(wallet.heldAmount, wallet.currency),
                detail:
                    '${wallet.fundedHoldCount} funded hold${wallet.fundedHoldCount == 1 ? '' : 's'}',
              ),
              _MetricTile(
                colors: colors,
                icon: Icons.pending_actions_outlined,
                label: 'Pending payment',
                value: '${wallet.pendingPaymentCount}',
                detail: 'Awaiting brand payment',
              ),
              _MetricTile(
                colors: colors,
                icon: Icons.rate_review_outlined,
                label: 'In review',
                value: '${wallet.inReviewCount}',
                detail: 'Pending brand approval',
              ),
              _MetricTile(
                colors: colors,
                icon: Icons.payments_outlined,
                label: 'Withdrawable',
                value: formatWalletCurrency(wallet.balance, wallet.currency),
                detail: 'Available for payout',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.colors,
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
  });

  final WalletColors colors;
  final IconData icon;
  final String label;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colors.iconFill,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(icon, size: 20, color: colors.textSecondary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: colors.textMuted,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                    height: 1.15,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.headlineSmall.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w900,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: colors.textMuted,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionControls extends StatelessWidget {
  const _TransactionControls({
    required this.colors,
    required this.activeFilter,
    required this.sort,
    required this.searchController,
    required this.onFilterChanged,
    required this.onSortChanged,
  });

  final WalletColors colors;
  final WalletTransactionFilter activeFilter;
  final WalletTransactionSort sort;
  final TextEditingController searchController;
  final ValueChanged<WalletTransactionFilter> onFilterChanged;
  final ValueChanged<WalletTransactionSort> onSortChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'TRANSACTION HISTORY',
              style: AppTextStyles.labelSmall.copyWith(
                color: colors.accentText,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.8,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              walletFilterLabel(activeFilter),
              style: AppTextStyles.titleLarge.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w800,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: searchController,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hintText: 'Search transactions...',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: PopupMenuButton<WalletTransactionFilter>(
                    tooltip: 'Filter transactions',
                    onSelected: onFilterChanged,
                    itemBuilder: (_) => [
                      for (final filter in WalletTransactionFilter.values)
                        PopupMenuItem(
                          value: filter,
                          child: Row(
                            children: [
                              Expanded(child: Text(walletFilterLabel(filter))),
                              if (activeFilter == filter)
                                Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: colors.accentText,
                                ),
                            ],
                          ),
                        ),
                    ],
                    child: _TransactionControlButton(
                      colors: colors,
                      icon: Icons.filter_list_rounded,
                      label: walletFilterLabel(activeFilter),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                PopupMenuButton<WalletTransactionSort>(
                  tooltip: 'Sort transactions',
                  onSelected: onSortChanged,
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: WalletTransactionSort.recent,
                      child: Text('Recently updated'),
                    ),
                    PopupMenuItem(
                      value: WalletTransactionSort.amount,
                      child: Text('Amount'),
                    ),
                  ],
                  child: _TransactionControlButton(
                    colors: colors,
                    icon: Icons.swap_vert_rounded,
                    label: sort == WalletTransactionSort.recent
                        ? 'Recent'
                        : 'Amount',
                    compact: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionControlButton extends StatelessWidget {
  const _TransactionControlButton({
    required this.colors,
    required this.icon,
    required this.label,
    this.compact = false,
  });

  final WalletColors colors;
  final IconData icon;
  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      constraints: BoxConstraints(minWidth: compact ? 108 : 0),
      padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 14),
      decoration: BoxDecoration(
        color: colors.iconFill,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        children: [
          Icon(icon, size: 18, color: colors.textSecondary),
          const SizedBox(width: 8),
          if (compact)
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodyMedium.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
              ),
            )
          else
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
              ),
            ),
          const SizedBox(width: 4),
          Icon(Icons.keyboard_arrow_down_rounded, color: colors.textMuted),
        ],
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  const _TransactionCard({required this.colors, required this.transaction});

  final WalletColors colors;
  final WalletTransactionRecord transaction;

  @override
  Widget build(BuildContext context) {
    final tone = _toneFor(transaction, colors);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: tone.soft,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(_iconFor(transaction), color: tone.text, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0,
                        height: 1.18,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _subtitleFor(transaction),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: colors.textMuted,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: transaction.isDebit ? colors.errorSoft : tone.soft,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(
                    color: transaction.isDebit
                        ? colors.errorBorder
                        : tone.border,
                  ),
                ),
                child: Text(
                  '${transaction.isDebit ? '-' : '+'}${formatWalletCurrency(transaction.amount, transaction.currency)}',
                  textAlign: TextAlign.right,
                  style: AppTextStyles.labelLarge.copyWith(
                    color: transaction.isDebit ? colors.errorText : tone.text,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.iconFill,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              children: [
                _TransactionDetailRow(
                  colors: colors,
                  label: 'Status',
                  child: _StatusPill(
                    label: walletFilterLabel(transaction.filter),
                    soft: tone.soft,
                    border: tone.border,
                    text: tone.text,
                  ),
                ),
                const SizedBox(height: 10),
                _TransactionDetailRow(
                  colors: colors,
                  label: 'Date',
                  value: formatWalletDate(transaction.date),
                ),
                const SizedBox(height: 10),
                _TransactionDetailRow(
                  colors: colors,
                  label: 'Reference',
                  value: transaction.id,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconFor(WalletTransactionRecord transaction) {
    if (transaction.type == WalletTransactionType.payment) {
      if (transaction.isRefund) return Icons.sync_rounded;
      return transaction.isInbound
          ? Icons.south_west_rounded
          : Icons.north_east_rounded;
    }
    if (transaction.type == WalletTransactionType.withdrawal) {
      return Icons.north_east_rounded;
    }
    return Icons.verified_user_outlined;
  }

  String _subtitleFor(WalletTransactionRecord transaction) {
    if (transaction.type == WalletTransactionType.withdrawal &&
        transaction.withdrawalStatus != null) {
      return 'Withdrawal Status: ${withdrawalStatusLabel(transaction.withdrawalStatus!)}';
    }
    return walletTransactionTypeLabel(transaction.type);
  }
}

class _TransactionDetailRow extends StatelessWidget {
  const _TransactionDetailRow({
    required this.colors,
    required this.label,
    this.value,
    this.child,
  });

  final WalletColors colors;
  final String label;
  final String? value;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 74,
          child: Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: colors.textMuted,
              fontWeight: FontWeight.w700,
              letterSpacing: 0,
            ),
          ),
        ),
        Expanded(
          child: child != null
              ? Align(alignment: Alignment.centerRight, child: child)
              : Text(
                  value ?? '-',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                  ),
                ),
        ),
      ],
    );
  }
}

class _WithdrawSheet extends StatefulWidget {
  const _WithdrawSheet({
    required this.repository,
    required this.availableBalance,
    required this.currency,
  });

  final WalletRepository repository;
  final num availableBalance;
  final String currency;

  @override
  State<_WithdrawSheet> createState() => _WithdrawSheetState();
}

class _WithdrawSheetState extends State<_WithdrawSheet> {
  final _amountController = TextEditingController();
  final _accountHolderController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _ifscController = TextEditingController();
  bool _isSubmitting = false;
  String? _error;
  WithdrawalRecord? _created;

  @override
  void dispose() {
    _amountController.dispose();
    _accountHolderController.dispose();
    _accountNumberController.dispose();
    _ifscController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final validationError = _validate();
    if (validationError != null) {
      setState(() => _error = validationError);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final withdrawal = await widget.repository.initiateWithdrawal(
        WithdrawalRequest(
          amount: num.parse(_amountController.text.trim()),
          accountHolderName: _accountHolderController.text.trim(),
          accountNumber: _accountNumberController.text.trim(),
          ifsc: _ifscController.text.trim().toUpperCase(),
        ),
      );
      if (!mounted) return;
      setState(() => _created = withdrawal);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = walletErrorMessage(error));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String? _validate() {
    final rawAmount = _amountController.text.trim();
    final amount = num.tryParse(rawAmount);
    if (amount == null || amount <= 0) return 'Please enter a valid amount.';
    if (amount < 100) return 'Minimum withdrawal amount is ₹100.';
    if (amount > widget.availableBalance) {
      return 'Amount exceeds available balance of ${formatWalletCurrency(widget.availableBalance, widget.currency)}.';
    }
    if (_accountHolderController.text.trim().isEmpty) {
      return 'Account holder name is required.';
    }
    if (!RegExp(r'^\d{9,18}$').hasMatch(_accountNumberController.text.trim())) {
      return 'Account number must be 9-18 digits.';
    }
    if (!RegExp(
      r'^[A-Za-z]{4}0[A-Za-z0-9]{6}$',
    ).hasMatch(_ifscController.text.trim())) {
      return 'Invalid IFSC code, for example SBIN0001234.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = WalletColors.of(context);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
          border: Border(top: BorderSide(color: colors.border)),
        ),
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
        child: _created == null
            ? _buildForm(colors)
            : _buildSuccess(colors, _created!),
      ),
    );
  }

  Widget _buildSuccess(WalletColors colors, WithdrawalRecord withdrawal) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 6),
        Icon(
          Icons.check_circle_outline_rounded,
          size: 52,
          color: colors.successText,
        ),
        const SizedBox(height: 12),
        Text(
          'Withdrawal requested',
          style: AppTextStyles.titleLarge.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w800,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${formatWalletCurrency(withdrawal.amount, withdrawal.currency)} is queued for manual finance processing via Razorpay payout rails.',
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMedium.copyWith(
            color: colors.textSecondary,
            letterSpacing: 0,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Done'),
          ),
        ),
      ],
    );
  }

  Widget _buildForm(WalletColors colors) {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(
                  Icons.account_balance_outlined,
                  color: colors.accentText,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Withdraw Funds',
                      style: AppTextStyles.titleLarge.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Transfer your earnings to your bank account via Razorpay.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: colors.textMuted,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.iconFill,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Available to withdraw',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.textMuted,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatWalletCurrency(
                    widget.availableBalance,
                    widget.currency,
                  ),
                  style: AppTextStyles.titleLarge.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: false),
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Amount (₹)',
              prefixText: '₹ ',
              hintText: 'Enter amount',
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => _amountController.text = widget.availableBalance
                  .floor()
                  .toString(),
              child: const Text('Withdraw all'),
            ),
          ),
          TextField(
            controller: _accountHolderController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Account Holder Name',
              hintText: 'As printed on your passbook',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _accountNumberController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Bank Account Number',
              hintText: '9-18 digit account number',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ifscController,
            textCapitalization: TextCapitalization.characters,
            maxLength: 11,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
              TextInputFormatter.withFunction((oldValue, newValue) {
                return newValue.copyWith(text: newValue.text.toUpperCase());
              }),
            ],
            decoration: const InputDecoration(
              labelText: 'IFSC Code',
              hintText: 'SBIN0001234',
              counterText: '',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.errorSoft,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: colors.errorBorder),
              ),
              child: Text(
                _error!,
                style: AppTextStyles.bodySmall.copyWith(
                  color: colors.errorText,
                  letterSpacing: 0,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            'Funds are transferred via Razorpay IMPS. Bank details are used only for this transaction and are not stored for future withdrawals.',
            style: AppTextStyles.bodySmall.copyWith(
              color: colors.textMuted,
              letterSpacing: 0,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Withdraw'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.soft,
    required this.border,
    required this.text,
  });

  final String label;
  final Color soft;
  final Color border;
  final Color text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: soft,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: border),
      ),
      child: Text(
        label.toUpperCase(),
        style: AppTextStyles.labelSmall.copyWith(
          color: text,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class _WalletEmptyOrError extends StatelessWidget {
  const _WalletEmptyOrError({
    required this.colors,
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final WalletColors colors;
  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Center(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 42, color: colors.textMuted),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTextStyles.titleLarge.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: colors.textMuted,
                  letterSpacing: 0,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel)),
            ],
          ),
        ),
      ),
    );
  }
}

class _WalletSkeleton extends StatelessWidget {
  const _WalletSkeleton({required this.colors});

  final WalletColors colors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
      child: Column(
        children: [
          _SkeletonBox(colors: colors, height: 170),
          const SizedBox(height: 14),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.28,
            children: [
              for (var i = 0; i < 4; i++) _SkeletonBox(colors: colors),
            ],
          ),
          const SizedBox(height: 14),
          _SkeletonBox(colors: colors, height: 156),
          const SizedBox(height: 12),
          for (var i = 0; i < 3; i++) ...[
            _SkeletonBox(colors: colors, height: 126),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({required this.colors, this.height});

  final WalletColors colors;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.45, end: 0.82),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeInOut,
      builder: (context, alpha, _) {
        return Container(
          height: height,
          decoration: BoxDecoration(
            color: colors.iconFill.withValues(alpha: alpha),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: colors.border),
          ),
        );
      },
    );
  }
}

class _Tone {
  const _Tone({required this.soft, required this.border, required this.text});

  final Color soft;
  final Color border;
  final Color text;
}

_Tone _toneFor(WalletTransactionRecord transaction, WalletColors colors) {
  if (transaction.type == WalletTransactionType.withdrawal) {
    return _Tone(
      soft: colors.indigoSoft,
      border: colors.indigoBorder,
      text: colors.indigoText,
    );
  }
  switch (transaction.filter) {
    case WalletTransactionFilter.pendingPayment:
      return _Tone(
        soft: colors.violetSoft,
        border: colors.violetBorder,
        text: colors.violetText,
      );
    case WalletTransactionFilter.escrow:
      return _Tone(
        soft: colors.warningSoft,
        border: colors.warningBorder,
        text: colors.warningText,
      );
    case WalletTransactionFilter.inReview:
      return _Tone(
        soft: colors.accentSoft,
        border: colors.accentBorder,
        text: colors.accentText,
      );
    case WalletTransactionFilter.settled:
      return _Tone(
        soft: colors.successSoft,
        border: colors.successBorder,
        text: colors.successText,
      );
    case WalletTransactionFilter.withdrawals:
      return _Tone(
        soft: colors.indigoSoft,
        border: colors.indigoBorder,
        text: colors.indigoText,
      );
    case WalletTransactionFilter.all:
      return _Tone(
        soft: colors.iconFill,
        border: colors.border,
        text: colors.textSecondary,
      );
  }
}

String walletErrorMessage(Object error) {
  if (error is ApiException) return error.message;
  final message = error.toString().trim();
  if (message.isEmpty) return 'We could not load your wallet right now.';
  return message.replaceFirst(RegExp(r'^Exception:\s*'), '');
}

@immutable
class WalletColors {
  const WalletColors({
    required this.background,
    required this.card,
    required this.border,
    required this.iconFill,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentSoft,
    required this.tealSoft,
    required this.accentBorder,
    required this.accentText,
    required this.warningSoft,
    required this.warningBorder,
    required this.warningText,
    required this.successSoft,
    required this.successBorder,
    required this.successText,
    required this.errorSoft,
    required this.errorBorder,
    required this.errorText,
    required this.indigoSoft,
    required this.indigoBorder,
    required this.indigoText,
    required this.violetSoft,
    required this.violetBorder,
    required this.violetText,
  });

  final Color background;
  final Color card;
  final Color border;
  final Color iconFill;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color accentSoft;
  final Color tealSoft;
  final Color accentBorder;
  final Color accentText;
  final Color warningSoft;
  final Color warningBorder;
  final Color warningText;
  final Color successSoft;
  final Color successBorder;
  final Color successText;
  final Color errorSoft;
  final Color errorBorder;
  final Color errorText;
  final Color indigoSoft;
  final Color indigoBorder;
  final Color indigoText;
  final Color violetSoft;
  final Color violetBorder;
  final Color violetText;

  static WalletColors of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (!isDark) {
      return const WalletColors(
        background: AppColors.backgroundLight,
        card: AppColors.cardLight,
        border: Color(0xFFE2E8F0),
        iconFill: Color(0xFFF1F5F9),
        textPrimary: Color(0xFF0F172A),
        textSecondary: Color(0xFF475569),
        textMuted: Color(0xFF64748B),
        accent: Color(0xFF0891B2),
        accentSoft: Color(0xFFE0F7FB),
        tealSoft: Color(0xFFE6FFFA),
        accentBorder: Color(0x6622D3EE),
        accentText: Color(0xFF0E7490),
        warningSoft: Color(0xFFFFEDD5),
        warningBorder: Color(0xFFFDBA74),
        warningText: Color(0xFFC2410C),
        successSoft: Color(0xFFDCFCE7),
        successBorder: Color(0xFF86EFAC),
        successText: Color(0xFF047857),
        errorSoft: Color(0xFFFEE2E2),
        errorBorder: Color(0xFFFCA5A5),
        errorText: Color(0xFFBE123C),
        indigoSoft: Color(0xFFE0E7FF),
        indigoBorder: Color(0xFFA5B4FC),
        indigoText: Color(0xFF4338CA),
        violetSoft: Color(0xFFEDE9FE),
        violetBorder: Color(0xFFC4B5FD),
        violetText: Color(0xFF6D28D9),
      );
    }

    return const WalletColors(
      background: AppColors.backgroundDark,
      card: AppColors.cardDark,
      border: Color(0x1FFFFFFF),
      iconFill: Color(0x12FFFFFF),
      textPrimary: AppColors.textPrimaryDark,
      textSecondary: AppColors.textSecondaryDark,
      textMuted: AppColors.textTertiaryDark,
      accent: Color(0xFF22D3EE),
      accentSoft: Color(0x1A22D3EE),
      tealSoft: Color(0x1414B8A6),
      accentBorder: Color(0x5522D3EE),
      accentText: Color(0xFF67E8F9),
      warningSoft: Color(0x24F97316),
      warningBorder: Color(0x66F97316),
      warningText: Color(0xFFFBBF24),
      successSoft: Color(0x2210B981),
      successBorder: Color(0x6610B981),
      successText: Color(0xFF34D399),
      errorSoft: Color(0x22E11D48),
      errorBorder: Color(0x66E11D48),
      errorText: Color(0xFFFB7185),
      indigoSoft: Color(0x226366F1),
      indigoBorder: Color(0x666366F1),
      indigoText: Color(0xFFA5B4FC),
      violetSoft: Color(0x228B5CF6),
      violetBorder: Color(0x668B5CF6),
      violetText: Color(0xFFC4B5FD),
    );
  }
}
