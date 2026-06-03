import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../../auth/data/auth_session_store.dart';
import '../data/messaging_models.dart';
import '../utils/messaging_colors.dart';
import '../utils/messaging_helpers.dart';

/// A single row in the Inbox conversation list.
class ConversationTile extends StatelessWidget {
  const ConversationTile({
    super.key,
    required this.conversation,
    required this.onTap,
    this.onLongPress,
  });

  final Conversation conversation;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final colors = MessagingColors.of(context);
    final currentUserId = authSessionStore.user?.id ?? '';
    final other = conversation.otherParticipant(currentUserId);
    final user = other?.user;

    final displayName = user?.displayName ?? 'Unknown';
    final avatarUrl = user?.avatarUrl;
    final hasUnread = conversation.hasUnread;

    final lastMsg = conversation.lastMessage;
    final isMe = lastMsg?.senderId == currentUserId;
    final preview = messagePreview(lastMsg, isMe: isMe);
    final timeLabel = messagingRelativeTime(conversation.lastActivityAt);

    return Material(
      color: hasUnread ? colors.primaryMuted : colors.background,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Avatar ─────────────────────────────────────────────
              _ConversationAvatar(
                avatarUrl: avatarUrl,
                displayName: displayName,
                colors: colors,
              ),
              const SizedBox(width: 14),

              // ── Text content ───────────────────────────────────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name row
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.titleSmall.copyWith(
                                    color: colors.textPrimary,
                                    fontWeight: hasUnread
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    letterSpacing: 0,
                                  ),
                                ),
                              ),
                              if (user?.isBrand == true ||
                                  user?.isAgency == true) ...[
                                const SizedBox(width: 6),
                                _RoleBadge(
                                  label: user!.roleLabel,
                                  colors: colors,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Timestamp
                        Text(
                          timeLabel,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: hasUnread
                                ? colors.primary
                                : colors.textTertiary,
                            letterSpacing: 0,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    // Preview + unread badge row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            preview,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: hasUnread
                                  ? colors.textSecondary
                                  : colors.textTertiary,
                              fontWeight: hasUnread
                                  ? FontWeight.w500
                                  : FontWeight.w400,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                        if (conversation.isMuted)
                          Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: Icon(
                              Icons.volume_off_rounded,
                              size: 14,
                              color: colors.iconMuted,
                            ),
                          ),
                        if (hasUnread) ...[
                          const SizedBox(width: 8),
                          _UnreadBadge(
                            count: conversation.unreadCount,
                            colors: colors,
                          ),
                        ],
                      ],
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

// ── Avatar with optional online ring ─────────────────────────────────────────

class _ConversationAvatar extends StatelessWidget {
  const _ConversationAvatar({
    required this.avatarUrl,
    required this.displayName,
    required this.colors,
  });

  final String? avatarUrl;
  final String displayName;
  final MessagingColors colors;

  @override
  Widget build(BuildContext context) {
    final initials = _initials(displayName);

    return SizedBox(
      width: 52,
      height: 52,
      child: Stack(
        children: [
          // Avatar circle
          CircleAvatar(
            radius: 26,
            backgroundColor: colors.primaryMuted,
            backgroundImage: (avatarUrl != null && avatarUrl!.isNotEmpty)
                ? NetworkImage(avatarUrl!)
                : null,
            child: (avatarUrl == null || avatarUrl!.isEmpty)
                ? Text(
                    initials,
                    style: AppTextStyles.titleSmall.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                    ),
                  )
                : null,
          ),
        ],
      ),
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

// ── Role badge chip ───────────────────────────────────────────────────────────

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.label, required this.colors});

  final String label;
  final MessagingColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: colors.primaryMuted,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: colors.primary,
          fontWeight: FontWeight.w600,
          fontSize: 10,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

// ── Unread count badge ────────────────────────────────────────────────────────

class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge({required this.count, required this.colors});

  final int count;
  final MessagingColors colors;

  @override
  Widget build(BuildContext context) {
    final label = count > 99 ? '99+' : count.toString();
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: colors.unreadBadge,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: colors.onUnreadBadge,
          fontWeight: FontWeight.w700,
          fontSize: 11,
          letterSpacing: 0,
        ),
      ),
    );
  }
}
