import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../auth/data/auth_session_store.dart';
import '../data/messaging_api_service.dart';
import '../data/messaging_models.dart';
import '../data/messaging_socket_service.dart';
import '../utils/messaging_colors.dart';
import '../utils/messaging_helpers.dart';
import '../widgets/chat_input_bar.dart';
import '../widgets/inbox_skeleton.dart';
import '../widgets/message_bubble.dart';
import '../widgets/typing_indicator.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Chat Screen
// ─────────────────────────────────────────────────────────────────────────────

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.conversation,
    required this.repository,
    this.socketService,
  });

  final Conversation conversation;
  final MessagingRepository repository;
  final MessagingSocketService? socketService;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  final _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];

  bool _isLoadingInitial = true;
  bool _isLoadingMore = false;
  bool _isSending = false;
  bool _isTyping = false;
  String? _error;
  String? _nextCursor;
  bool _hasMore = false;

  Timer? _typingTimer;
  Timer? _typingStopTimer;
  StreamSubscription<void>? _connectedSub;
  StreamSubscription<MessagingSocketNewMessage>? _newMessageSub;
  StreamSubscription<MessagingSocketMessageDelivered>? _deliveredSub;
  StreamSubscription<MessagingSocketMessagesRead>? _readSub;
  StreamSubscription<MessagingSocketTyping>? _typingSub;

  late final String _currentUserId;
  late final ConversationParticipant? _otherParticipant;
  late final MessagingSocketService _socketService;
  late final bool _ownsSocketService;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _currentUserId = authSessionStore.user?.id ?? '';
    _otherParticipant = widget.conversation.otherParticipant(_currentUserId);
    _socketService = widget.socketService ?? MessagingSocketService();
    _ownsSocketService = widget.socketService == null;
    _bindSocket();
    _loadInitialMessages();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _socketService.leaveConversation(widget.conversation.id);
    _scrollController.dispose();
    _typingTimer?.cancel();
    _typingStopTimer?.cancel();
    _connectedSub?.cancel();
    _newMessageSub?.cancel();
    _deliveredSub?.cancel();
    _readSub?.cancel();
    _typingSub?.cancel();
    if (_ownsSocketService) _socketService.dispose();
    super.dispose();
  }

  // ── App lifecycle ───────────────────────────────────────────────────────

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _socketService.connect();
      _silentRefresh();
    }
  }

  // ── Realtime socket ─────────────────────────────────────────────────────

  void _bindSocket() {
    _connectedSub = _socketService.connected.listen((_) {
      _silentRefresh();
      _markRead();
    });
    _newMessageSub = _socketService.newMessages.listen(_handleSocketMessage);
    _deliveredSub = _socketService.messageDelivered.listen(
      _handleSocketDelivered,
    );
    _readSub = _socketService.messagesRead.listen(_handleSocketRead);
    _typingSub = _socketService.typing.listen(_handleSocketTyping);

    _socketService.joinConversation(widget.conversation.id);
  }

  void _handleSocketMessage(MessagingSocketNewMessage event) {
    if (!mounted || event.conversationId != widget.conversation.id) return;

    setState(() => _upsertMessage(event.message));
    if (event.message.senderId != _currentUserId) {
      _markRead();
    }
    _scrollToBottom();
  }

  void _handleSocketDelivered(MessagingSocketMessageDelivered event) {
    if (!mounted || event.conversationId != widget.conversation.id) return;

    setState(() {
      final index = _messages.indexWhere((m) => m.id == event.messageId);
      if (index == -1) return;
      _messages[index] = _messages[index].copyWith(
        deliveredAt: event.deliveredAt,
      );
    });
  }

  void _handleSocketRead(MessagingSocketMessagesRead event) {
    if (!mounted ||
        event.conversationId != widget.conversation.id ||
        event.readBy == _currentUserId) {
      return;
    }

    setState(() {
      for (var i = 0; i < _messages.length; i++) {
        final message = _messages[i];
        if (message.senderId == _currentUserId && message.readAt == null) {
          _messages[i] = message.copyWith(
            isRead: true,
            deliveredAt: message.deliveredAt ?? event.readAt,
            readAt: event.readAt,
          );
        }
      }
    });
  }

  void _handleSocketTyping(MessagingSocketTyping event) {
    if (!mounted ||
        event.conversationId != widget.conversation.id ||
        event.userId == _currentUserId) {
      return;
    }

    _typingTimer?.cancel();
    setState(() => _isTyping = event.isTyping);
    if (event.isTyping) {
      _typingTimer = Timer(const Duration(milliseconds: 3500), () {
        if (mounted) setState(() => _isTyping = false);
      });
    }
  }

  void _upsertMessage(ChatMessage message) {
    final index = _messages.indexWhere((m) => m.id == message.id);
    if (index == -1) {
      _messages.insert(0, message);
    } else {
      _messages[index] = message;
    }
  }

  Future<void> _silentRefresh() async {
    try {
      final page = await widget.repository.fetchMessages(
        widget.conversation.id,
        limit: 50,
      );
      if (!mounted) return;
      setState(() {
        _messages.clear();
        _messages.addAll(page.messages);
        _nextCursor = page.nextCursor;
        _hasMore = page.hasMore;
      });
    } catch (_) {}
  }

  // ── Scroll — load more when reaching the top ─────────────────────────────

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_isLoadingMore &&
        _hasMore) {
      _loadMoreMessages();
    }
  }

  // ── Initial load ──────────────────────────────────────────────────────────

  Future<void> _loadInitialMessages() async {
    setState(() {
      _isLoadingInitial = true;
      _error = null;
    });

    try {
      final page = await widget.repository.fetchMessages(
        widget.conversation.id,
      );
      if (!mounted) return;

      setState(() {
        _messages.clear();
        _messages.addAll(page.messages);
        _nextCursor = page.nextCursor;
        _hasMore = page.hasMore;
      });

      _markRead();
      _scrollToBottom(animate: false);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isLoadingInitial = false);
    }
  }

  Future<void> _loadMoreMessages() async {
    if (_isLoadingMore || !_hasMore || _nextCursor == null) return;
    setState(() => _isLoadingMore = true);

    try {
      final page = await widget.repository.fetchMessages(
        widget.conversation.id,
        cursor: _nextCursor,
      );
      if (!mounted) return;
      setState(() {
        _messages.addAll(page.messages);
        _nextCursor = page.nextCursor;
        _hasMore = page.hasMore;
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  // ── Send message ──────────────────────────────────────────────────────────

  Future<void> _sendMessage(String content) async {
    if (content.isEmpty || _isSending) return;

    final currentUser = authSessionStore.user;
    final receiverId = _otherParticipant?.userId ?? '';

    // Optimistic message
    final optimistic = ChatMessage.optimistic(
      conversationId: widget.conversation.id,
      senderId: _currentUserId,
      receiverId: receiverId,
      content: content,
      sender: currentUser != null
          ? MessageSender(
              id: currentUser.id,
              firstName: currentUser.firstName,
              lastName: currentUser.lastName,
              username: currentUser.username,
              avatarUrl: currentUser.avatarUrl,
            )
          : null,
    );

    setState(() {
      _messages.insert(0, optimistic);
      _isSending = true;
    });
    _scrollToBottom();

    try {
      final confirmed = await _socketService.sendMessage(
        widget.conversation.id,
        content,
      );
      if (!mounted) return;

      // Replace optimistic with confirmed
      setState(() {
        final idx = _messages.indexWhere((m) => m.id == optimistic.id);
        if (idx != -1) _messages[idx] = confirmed;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      // Mark optimistic as failed
      setState(() {
        final idx = _messages.indexWhere((m) => m.id == optimistic.id);
        if (idx != -1) _messages[idx] = optimistic.copyWith(isFailed: true);
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  // ── Read receipt ──────────────────────────────────────────────────────────

  Future<void> _markRead() async {
    try {
      await _socketService.markRead(widget.conversation.id);
    } catch (_) {
      try {
        await widget.repository.markConversationRead(widget.conversation.id);
      } catch (_) {
        // Non-fatal
      }
    }
  }

  // ── Typing indicator ──────────────────────────────────────────────────────

  void _onTypingChanged(bool isTyping) {
    _typingStopTimer?.cancel();
    if (isTyping) {
      _socketService.startTyping(widget.conversation.id);
      _typingStopTimer = Timer(const Duration(seconds: 3), () {
        _socketService.stopTyping(widget.conversation.id);
      });
    } else {
      _socketService.stopTyping(widget.conversation.id);
    }
  }

  // ── Scroll helpers ────────────────────────────────────────────────────────

  void _scrollToBottom({bool animate = true}) {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      if (animate) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      } else {
        _scrollController.jumpTo(0);
      }
    });
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final colors = MessagingColors.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: _ChatAppBar(
        conversation: widget.conversation,
        otherParticipant: _otherParticipant,
        colors: colors,
        onMorePressed: () => _showChatOptions(colors),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ── Load-more indicator ──────────────────────────────────
            if (_isLoadingMore)
              LinearProgressIndicator(
                color: colors.primary,
                backgroundColor: colors.background,
                minHeight: 2,
              ),

            // ── Messages list ────────────────────────────────────────
            Expanded(child: _buildMessagesList(colors)),

            // ── Typing indicator ─────────────────────────────────────
            TypingIndicator(isVisible: _isTyping, colors: colors),

            // ── Composer ─────────────────────────────────────────────
            ChatInputBar(
              onSend: _sendMessage,
              onTypingChanged: _onTypingChanged,
              enabled: !_isLoadingInitial,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessagesList(MessagingColors colors) {
    if (_isLoadingInitial) return const ChatMessagesSkeleton();

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_rounded,
                size: 48,
                color: colors.textTertiary,
              ),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              OutlinedButton(
                onPressed: _loadInitialMessages,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.waving_hand_rounded,
                size: 48,
                color: colors.textTertiary,
              ),
              const SizedBox(height: 16),
              Text(
                'Say hello!',
                style: AppTextStyles.titleMedium.copyWith(
                  color: colors.textPrimary,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'This is the start of your conversation with ${_otherParticipant?.user.displayName ?? 'them'}.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: colors.textSecondary,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Build grouped list: messages come newest-first from API/state.
    // We reverse for display, then group by date.
    final grouped = groupMessagesByDate(_messages);

    return ListView.builder(
      controller: _scrollController,
      reverse: true,
      padding: const EdgeInsets.symmetric(vertical: 12),
      itemCount: grouped.length,
      itemBuilder: (context, index) {
        // Reverse index: grouped has oldest-first, list is reverse (newest at top)
        final reversedIndex = grouped.length - 1 - index;
        final item = grouped[reversedIndex];

        if (item is String) {
          return _DateHeader(label: item, colors: colors);
        }

        if (item is ChatMessage) {
          final isMe = item.senderId == _currentUserId;

          // Show timestamp if this is the last message, or if next message is
          // more than 5 minutes away.
          final nextItem = reversedIndex > 0
              ? grouped[reversedIndex - 1]
              : null;
          final showTimestamp =
              nextItem == null ||
              nextItem is String ||
              (nextItem is ChatMessage &&
                  item.createdAt
                          .difference(nextItem.createdAt)
                          .abs()
                          .inMinutes >
                      5);

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 1),
            child: GestureDetector(
              onLongPress: () => _showMessageOptions(item, colors),
              child: MessageBubble(
                message: item,
                isMe: isMe,
                colors: colors,
                showTimestamp: showTimestamp,
              ),
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  void _showChatOptions(MessagingColors colors) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: Icon(
                Icons.archive_outlined,
                color: colors.textSecondary,
              ),
              title: Text(
                widget.conversation.isArchived ? 'Unarchive' : 'Archive',
                style: AppTextStyles.bodyLarge.copyWith(
                  color: colors.textPrimary,
                  letterSpacing: 0,
                ),
              ),
              onTap: () async {
                Navigator.of(ctx).pop();
                await widget.repository.setArchived(
                  widget.conversation.id,
                  archived: !widget.conversation.isArchived,
                );
              },
            ),
            ListTile(
              leading: Icon(
                widget.conversation.isMuted
                    ? Icons.volume_up_outlined
                    : Icons.volume_off_outlined,
                color: colors.textSecondary,
              ),
              title: Text(
                widget.conversation.isMuted ? 'Unmute' : 'Mute',
                style: AppTextStyles.bodyLarge.copyWith(
                  color: colors.textPrimary,
                  letterSpacing: 0,
                ),
              ),
              onTap: () async {
                Navigator.of(ctx).pop();
                await widget.repository.setMuted(
                  widget.conversation.id,
                  muted: !widget.conversation.isMuted,
                );
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showMessageOptions(ChatMessage message, MessagingColors colors) {
    if (message.isOptimistic) return;

    HapticFeedback.mediumImpact();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: Icon(Icons.copy_outlined, color: colors.textSecondary),
              title: Text(
                'Copy text',
                style: AppTextStyles.bodyLarge.copyWith(
                  color: colors.textPrimary,
                  letterSpacing: 0,
                ),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                Clipboard.setData(ClipboardData(text: message.content));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Copied to clipboard')),
                );
              },
            ),
            ListTile(
              leading: Icon(
                Icons.access_time_rounded,
                color: colors.textSecondary,
              ),
              title: Text(
                _fullTimestamp(message.createdAt),
                style: AppTextStyles.bodyLarge.copyWith(
                  color: colors.textPrimary,
                  letterSpacing: 0,
                ),
              ),
              onTap: () => Navigator.of(ctx).pop(),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  String _fullTimestamp(DateTime dt) {
    final months = [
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
    final hour = dt.hour;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = hour < 12 ? 'AM' : 'PM';
    final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year} · $displayHour:$minute $period';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Chat App Bar
// ─────────────────────────────────────────────────────────────────────────────

class _ChatAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _ChatAppBar({
    required this.conversation,
    required this.otherParticipant,
    required this.colors,
    required this.onMorePressed,
  });

  final Conversation conversation;
  final ConversationParticipant? otherParticipant;
  final MessagingColors colors;
  final VoidCallback onMorePressed;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final user = otherParticipant?.user;
    final displayName = user?.displayName ?? 'Conversation';
    final subtitle = user?.tagline ?? user?.roleLabel ?? '';
    final avatarUrl = user?.avatarUrl;
    final initials = _initials(displayName);

    return AppBar(
      backgroundColor: colors.surface,
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: colors.border,
      toolbarHeight: 64,
      leadingWidth: 40,
      leading: Padding(
        padding: const EdgeInsets.only(left: 4),
        child: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: colors.textSecondary,
            size: 20,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      title: InkWell(
        onTap: () {
          // Navigate to user profile — placeholder
        },
        borderRadius: BorderRadius.circular(8),
        child: Row(
          children: [
            // Avatar
            CircleAvatar(
              radius: 20,
              backgroundColor: colors.primaryMuted,
              backgroundImage: (avatarUrl != null && avatarUrl.isNotEmpty)
                  ? NetworkImage(avatarUrl)
                  : null,
              child: (avatarUrl == null || avatarUrl.isEmpty)
                  ? Text(
                      initials,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    displayName,
                    style: AppTextStyles.titleSmall.copyWith(
                      color: colors.textPrimary,
                      letterSpacing: 0,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: colors.textTertiary,
                        letterSpacing: 0,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(Icons.more_vert_rounded, color: colors.textSecondary),
          onPressed: onMorePressed,
          tooltip: 'More options',
        ),
      ],
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Date header separator
// ─────────────────────────────────────────────────────────────────────────────

class _DateHeader extends StatelessWidget {
  const _DateHeader({required this.label, required this.colors});

  final String label;
  final MessagingColors colors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Expanded(child: Divider(color: colors.divider, thickness: 1)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              label,
              style: AppTextStyles.labelSmall.copyWith(
                color: colors.textTertiary,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.3,
              ),
            ),
          ),
          Expanded(child: Divider(color: colors.divider, thickness: 1)),
        ],
      ),
    );
  }
}
