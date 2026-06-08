import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../auth/data/auth_session_store.dart';
import '../data/messaging_api_service.dart';
import '../data/messaging_models.dart';
import '../utils/messaging_colors.dart';
import '../widgets/conversation_tile.dart';
import '../widgets/inbox_empty_state.dart';
import '../widgets/inbox_skeleton.dart';
import 'chat_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Inbox filter
// ─────────────────────────────────────────────────────────────────────────────

enum InboxFilter { all, unread, brands, creators }

extension InboxFilterLabel on InboxFilter {
  String get label {
    switch (this) {
      case InboxFilter.all:
        return 'All';
      case InboxFilter.unread:
        return 'Unread';
      case InboxFilter.brands:
        return 'Brands';
      case InboxFilter.creators:
        return 'Creators';
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Inbox Screen
// ─────────────────────────────────────────────────────────────────────────────

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key, this.onBack, MessagingRepository? repository})
    : _repository = repository;

  final VoidCallback? onBack;
  final MessagingRepository? _repository;

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen>
    with AutomaticKeepAliveClientMixin {
  late final MessagingRepository _repository;
  late final bool _ownsRepository;

  List<Conversation> _conversations = const [];
  InboxFilter _activeFilter = InboxFilter.all;
  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _error;
  String _searchQuery = '';
  bool _isSearchActive = false;
  final _searchController = TextEditingController();
  Timer? _refreshTimer;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _repository = widget._repository ?? MessagingApiService();
    _ownsRepository = widget._repository == null;
    _loadConversations();
    // Refresh every 15 seconds to pick up new messages without WebSocket
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _silentRefresh(),
    );
  }

  @override
  void dispose() {
    if (_ownsRepository) _repository.close();
    _refreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadConversations() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await _repository.fetchConversations();
      if (!mounted) return;
      setState(() => _conversations = data);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _refreshConversations() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    try {
      final data = await _repository.fetchConversations();
      if (!mounted) return;
      setState(() => _conversations = data);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  Future<void> _silentRefresh() async {
    try {
      final data = await _repository.fetchConversations();
      if (!mounted) return;
      setState(() => _conversations = data);
    } catch (_) {
      // Silent — don't show errors for background refreshes
    }
  }

  List<Conversation> get _filteredConversations {
    var list = _conversations;

    // Apply search
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      final currentId = authSessionStore.user?.id ?? '';
      list = list.where((c) {
        final other = c.otherParticipant(currentId);
        final name = other?.user.displayName.toLowerCase() ?? '';
        final username = other?.user.username.toLowerCase() ?? '';
        final preview = c.lastMessage?.content.toLowerCase() ?? '';
        return name.contains(query) ||
            username.contains(query) ||
            preview.contains(query);
      }).toList();
    }

    // Apply filter
    final currentId = authSessionStore.user?.id ?? '';
    switch (_activeFilter) {
      case InboxFilter.all:
        break;
      case InboxFilter.unread:
        list = list.where((c) => c.hasUnread).toList();
      case InboxFilter.brands:
        list = list.where((c) {
          final other = c.otherParticipant(currentId);
          return other?.user.isBrand == true;
        }).toList();
      case InboxFilter.creators:
        list = list.where((c) {
          final other = c.otherParticipant(currentId);
          return other?.user.isCreator == true;
        }).toList();
    }

    return list;
  }

  int get _totalUnread =>
      _conversations.fold(0, (sum, c) => sum + c.unreadCount);

  void _openChat(Conversation conversation) {
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) =>
                ChatScreen(conversation: conversation, repository: _repository),
          ),
        )
        .then((_) => _silentRefresh());
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final colors = MessagingColors.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ── Top bar ──────────────────────────────────────────────
            _InboxTopBar(
              colors: colors,
              totalUnread: _totalUnread,
              isSearchActive: _isSearchActive,
              searchController: _searchController,
              onBack: widget.onBack,
              onSearchToggle: () {
                setState(() {
                  _isSearchActive = !_isSearchActive;
                  if (!_isSearchActive) {
                    _searchController.clear();
                    _searchQuery = '';
                  }
                });
              },
              onSearchChanged: (q) => setState(() => _searchQuery = q),
            ),

            // ── Filter chips ─────────────────────────────────────────
            if (!_isSearchActive)
              _FilterChipsRow(
                activeFilter: _activeFilter,
                colors: colors,
                conversations: _conversations,
                onFilterChanged: (f) => setState(() => _activeFilter = f),
              ),

            // ── Body ─────────────────────────────────────────────────
            Expanded(child: _buildBody(colors)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(MessagingColors colors) {
    if (_isLoading) return const InboxSkeleton();

    if (_error != null) {
      return InboxErrorState(
        message: _error!,
        colors: colors,
        onRetry: _loadConversations,
      );
    }

    final conversations = _filteredConversations;

    if (_conversations.isEmpty) {
      return InboxEmptyState(colors: colors);
    }

    if (conversations.isEmpty) {
      if (_searchQuery.isNotEmpty) {
        return InboxSearchEmptyState(query: _searchQuery, colors: colors);
      }
      return Center(
        child: Text(
          'No conversations match this filter',
          style: AppTextStyles.bodyMedium.copyWith(color: colors.textTertiary),
        ),
      );
    }

    return RefreshIndicator(
      color: colors.primary,
      backgroundColor: colors.surface,
      onRefresh: _refreshConversations,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: conversations.length,
        separatorBuilder: (_, __) =>
            Divider(height: 1, thickness: 1, color: colors.divider, indent: 86),
        itemBuilder: (context, index) {
          final conversation = conversations[index];
          return ConversationTile(
            conversation: conversation,
            onTap: () => _openChat(conversation),
            onLongPress: () => _showConversationOptions(conversation),
          );
        },
      ),
    );
  }

  void _showConversationOptions(Conversation conversation) {
    final colors = MessagingColors.of(context);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _ConversationOptionsSheet(
        conversation: conversation,
        colors: colors,
        onArchive: () async {
          Navigator.of(ctx).pop();
          await _repository.setArchived(
            conversation.id,
            archived: !conversation.isArchived,
          );
          _silentRefresh();
        },
        onMute: () async {
          Navigator.of(ctx).pop();
          await _repository.setMuted(
            conversation.id,
            muted: !conversation.isMuted,
          );
          _silentRefresh();
        },
        onMarkRead: () async {
          Navigator.of(ctx).pop();
          await _repository.markConversationRead(conversation.id);
          _silentRefresh();
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Top bar
// ─────────────────────────────────────────────────────────────────────────────

class _InboxTopBar extends StatelessWidget {
  const _InboxTopBar({
    required this.colors,
    required this.totalUnread,
    required this.isSearchActive,
    required this.searchController,
    required this.onBack,
    required this.onSearchToggle,
    required this.onSearchChanged,
  });

  final MessagingColors colors;
  final int totalUnread;
  final bool isSearchActive;
  final TextEditingController searchController;
  final VoidCallback? onBack;
  final VoidCallback onSearchToggle;
  final ValueChanged<String> onSearchChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 8),
      child: Row(
        children: [
          if (!isSearchActive) ...[
            Expanded(
              child: Row(
                children: [
                  IconButton(
                    onPressed: onBack,
                    tooltip: 'Back',
                    icon: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: colors.textPrimary,
                      size: 20,
                    ),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 36,
                      height: 36,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Messages',
                    style: AppTextStyles.headlineSmall.copyWith(
                      color: colors.textPrimary,
                      fontSize: 18,
                      letterSpacing: 0,
                    ),
                  ),
                  if (totalUnread > 0) ...[
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.unreadBadge,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        totalUnread > 99 ? '99+' : '$totalUnread',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: colors.onUnreadBadge,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              onPressed: onSearchToggle,
              tooltip: 'Search conversations',
              icon: Icon(Icons.search_rounded, color: colors.textSecondary),
            ),
          ] else ...[
            Expanded(
              child: TextField(
                controller: searchController,
                autofocus: true,
                onChanged: onSearchChanged,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: colors.textPrimary,
                  letterSpacing: 0,
                ),
                decoration: InputDecoration(
                  hintText: 'Search messages…',
                  hintStyle: AppTextStyles.bodyMedium.copyWith(
                    color: colors.textTertiary,
                    letterSpacing: 0,
                  ),
                  filled: true,
                  fillColor: colors.inputBackground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: colors.iconMuted,
                    size: 20,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  isDense: true,
                ),
              ),
            ),
            TextButton(
              onPressed: onSearchToggle,
              child: Text('Cancel', style: TextStyle(color: colors.primary)),
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Filter chips
// ─────────────────────────────────────────────────────────────────────────────

class _FilterChipsRow extends StatelessWidget {
  const _FilterChipsRow({
    required this.activeFilter,
    required this.colors,
    required this.conversations,
    required this.onFilterChanged,
  });

  final InboxFilter activeFilter;
  final MessagingColors colors;
  final List<Conversation> conversations;
  final ValueChanged<InboxFilter> onFilterChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: InboxFilter.values.map((filter) {
          final isActive = filter == activeFilter;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onFilterChanged(filter),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                height: 32,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: isActive ? colors.primary : colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: isActive ? null : Border.all(color: colors.border),
                ),
                child: Text(
                  filter.label,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: isActive
                        ? colors.onUnreadBadge
                        : colors.textSecondary,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                    height: 1,
                    letterSpacing: 0,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Conversation options bottom sheet
// ─────────────────────────────────────────────────────────────────────────────

class _ConversationOptionsSheet extends StatelessWidget {
  const _ConversationOptionsSheet({
    required this.conversation,
    required this.colors,
    required this.onArchive,
    required this.onMute,
    required this.onMarkRead,
  });

  final Conversation conversation;
  final MessagingColors colors;
  final VoidCallback onArchive;
  final VoidCallback onMute;
  final VoidCallback onMarkRead;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            if (conversation.hasUnread)
              _OptionRow(
                icon: Icons.mark_chat_read_outlined,
                label: 'Mark as read',
                colors: colors,
                onTap: onMarkRead,
              ),
            _OptionRow(
              icon: conversation.isMuted
                  ? Icons.volume_up_outlined
                  : Icons.volume_off_outlined,
              label: conversation.isMuted ? 'Unmute' : 'Mute',
              colors: colors,
              onTap: onMute,
            ),
            _OptionRow(
              icon: conversation.isArchived
                  ? Icons.unarchive_outlined
                  : Icons.archive_outlined,
              label: conversation.isArchived ? 'Unarchive' : 'Archive',
              colors: colors,
              onTap: onArchive,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.icon,
    required this.label,
    required this.colors,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final MessagingColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: colors.textSecondary),
      title: Text(
        label,
        style: AppTextStyles.bodyLarge.copyWith(
          color: colors.textPrimary,
          letterSpacing: 0,
        ),
      ),
      onTap: onTap,
    );
  }
}
