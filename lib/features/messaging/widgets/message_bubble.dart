import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../data/messaging_models.dart';
import '../utils/messaging_colors.dart';
import '../utils/messaging_helpers.dart';

/// Renders a single chat message bubble.
/// Outgoing messages (from current user) appear on the right with brand purple.
/// Incoming messages appear on the left with a neutral surface color.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    required this.colors,
    this.showSenderName = false,
    this.showTimestamp = true,
  });

  final ChatMessage message;
  final bool isMe;
  final MessagingColors colors;

  /// Show sender name above the bubble (useful for group contexts).
  final bool showSenderName;

  /// Whether to show the time label below the bubble.
  final bool showTimestamp;

  @override
  Widget build(BuildContext context) {
    if (message.messageKind == MessageKind.offerCard ||
        message.messageKind == MessageKind.deliveryCard) {
      return _OfferCardBubble(
        message: message,
        isMe: isMe,
        colors: colors,
      );
    }

    return _TextBubble(
      message: message,
      isMe: isMe,
      colors: colors,
      showSenderName: showSenderName,
      showTimestamp: showTimestamp,
    );
  }
}

// ── Regular text / media bubble ───────────────────────────────────────────────

class _TextBubble extends StatelessWidget {
  const _TextBubble({
    required this.message,
    required this.isMe,
    required this.colors,
    required this.showSenderName,
    required this.showTimestamp,
  });

  final ChatMessage message;
  final bool isMe;
  final MessagingColors colors;
  final bool showSenderName;
  final bool showTimestamp;

  @override
  Widget build(BuildContext context) {
    const radius = Radius.circular(18);
    const sharpRadius = Radius.circular(4);

    final bubbleRadius = isMe
        ? const BorderRadius.only(
            topLeft: radius,
            topRight: radius,
            bottomLeft: radius,
            bottomRight: sharpRadius,
          )
        : const BorderRadius.only(
            topLeft: radius,
            topRight: radius,
            bottomLeft: sharpRadius,
            bottomRight: radius,
          );

    final bgColor = isMe ? colors.outgoingBubble : colors.incomingBubble;
    final textColor = isMe ? colors.onOutgoingBubble : colors.onIncomingBubble;

    return Padding(
      padding: EdgeInsets.only(
        left: isMe ? 60 : 12,
        right: isMe ? 12 : 60,
        bottom: 2,
      ),
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: isMe
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Sender name (optional)
            if (showSenderName && !isMe && message.sender != null)
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 2),
                child: Text(
                  message.sender!.displayName,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0,
                  ),
                ),
              ),

            // Bubble
            Container(
              constraints: const BoxConstraints(maxWidth: 280),
              decoration: BoxDecoration(
                color: message.isFailed
                    ? colors.outgoingBubble.withValues(alpha: 0.4)
                    : bgColor,
                borderRadius: bubbleRadius,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Media previews
                    if (message.hasMedia) ...[
                      _MediaPreview(
                        mediaUrls: message.mediaUrls,
                        textColor: textColor,
                      ),
                      if (message.content.isNotEmpty)
                        const SizedBox(height: 8),
                    ],

                    // Text content
                    if (message.content.isNotEmpty)
                      Text(
                        message.content,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: textColor,
                          letterSpacing: 0,
                          height: 1.4,
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Time + status row
            if (showTimestamp)
              Padding(
                padding: const EdgeInsets.only(top: 3, left: 4, right: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      messagingTimeLabel(message.createdAt),
                      style: AppTextStyles.labelSmall.copyWith(
                        color: colors.textTertiary,
                        fontSize: 10,
                        letterSpacing: 0,
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 4),
                      _DeliveryStatusIcon(
                        status: message.status,
                        colors: colors,
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Offer / delivery card bubble ──────────────────────────────────────────────

class _OfferCardBubble extends StatelessWidget {
  const _OfferCardBubble({
    required this.message,
    required this.isMe,
    required this.colors,
  });

  final ChatMessage message;
  final bool isMe;
  final MessagingColors colors;

  @override
  Widget build(BuildContext context) {
    final isOffer = message.messageKind == MessageKind.offerCard;
    final offer = message.offer;

    final bgColor = isMe ? colors.outgoingBubble : colors.incomingBubble;
    final textColor = isMe ? colors.onOutgoingBubble : colors.onIncomingBubble;
    final mutedTextColor = isMe 
        ? colors.onOutgoingBubble.withValues(alpha: 0.8)
        : colors.onIncomingBubble.withValues(alpha: 0.6);

    const radius = Radius.circular(18);
    const sharpRadius = Radius.circular(4);

    final bubbleRadius = isMe
        ? const BorderRadius.only(
            topLeft: radius,
            topRight: radius,
            bottomLeft: radius,
            bottomRight: sharpRadius,
          )
        : const BorderRadius.only(
            topLeft: radius,
            topRight: radius,
            bottomLeft: sharpRadius,
            bottomRight: radius,
          );

    return Padding(
      padding: EdgeInsets.only(
        left: isMe ? 60 : 12,
        right: isMe ? 12 : 60,
        bottom: 4,
      ),
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 280),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: bubbleRadius,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header row
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isMe 
                            ? Colors.white.withValues(alpha: 0.2)
                            : colors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        isOffer
                            ? Icons.handshake_rounded
                            : Icons.check_circle_outline_rounded,
                        size: 20,
                        color: isMe ? Colors.white : colors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        isOffer ? 'Offer Details' : 'Deliverable Details',
                        style: AppTextStyles.titleSmall.copyWith(
                          color: textColor,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Description
                Text(
                  message.content.isNotEmpty
                      ? message.content
                      : (offer?.description ?? 'No description provided.'),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: textColor.withValues(alpha: 0.9),
                    letterSpacing: 0,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),

                // Amount & Status Row
                if (offer != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: isMe 
                          ? Colors.white.withValues(alpha: 0.15)
                          : colors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: isMe 
                          ? null 
                          : Border.all(color: colors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          offer.finalAmount > 0 
                              ? offer.formattedAmount 
                              : 'Custom',
                          style: AppTextStyles.titleMedium.copyWith(
                            color: textColor,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0,
                          ),
                        ),
                        _OfferStatusText(
                          status: offer.status,
                          isMe: isMe,
                          colors: colors,
                        ),
                      ],
                    ),
                  ),

                // Timestamp
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        messagingTimeLabel(message.createdAt),
                        style: AppTextStyles.labelSmall.copyWith(
                          color: mutedTextColor,
                          fontSize: 10,
                          letterSpacing: 0,
                        ),
                      ),
                      if (isMe) ...[
                        const SizedBox(width: 4),
                        _DeliveryStatusIcon(
                          status: message.status,
                          colors: colors,
                        ),
                      ],
                    ],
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

// ── Offer status text ─────────────────────────────────────────────────────────

class _OfferStatusText extends StatelessWidget {
  const _OfferStatusText({
    required this.status,
    required this.isMe,
    required this.colors,
  });

  final String status;
  final bool isMe;
  final MessagingColors colors;

  @override
  Widget build(BuildContext context) {
    final String label;
    final Color fg;

    switch (status.toUpperCase()) {
      case 'ACCEPTED':
        label = 'Accepted';
        fg = isMe ? Colors.white : const Color(0xFF10B981);
        break;
      case 'PENDING_CREATOR':
      case 'PENDING_BRAND':
        label = 'Pending';
        fg = isMe ? Colors.white70 : const Color(0xFFF59E0B);
        break;
      case 'REJECTED':
      case 'EXPIRED':
      case 'ARCHIVED_STALEMATE':
        label = status.toUpperCase() == 'EXPIRED' ? 'Expired' : 'Rejected';
        fg = isMe ? Colors.white70 : const Color(0xFFEF4444);
        break;
      case 'FUNDS_HELD':
        label = 'Payment Secured';
        fg = isMe ? Colors.white : const Color(0xFF3B82F6);
        break;
      default:
        label = status.split('_').first;
        fg = isMe ? Colors.white70 : colors.textSecondary;
    }

    return Text(
      label,
      style: AppTextStyles.labelMedium.copyWith(
        color: fg,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
    );
  }
}

// ── Media attachment preview ──────────────────────────────────────────────────

class _MediaPreview extends StatelessWidget {
  const _MediaPreview({required this.mediaUrls, required this.textColor});

  final List<String> mediaUrls;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: mediaUrls.take(4).map((url) {
        final isImage = _isImage(url);
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 80,
            height: 80,
            child: isImage
                ? Image.network(
                    url,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _AttachmentPlaceholder(
                      textColor: textColor,
                    ),
                  )
                : _AttachmentPlaceholder(textColor: textColor),
          ),
        );
      }).toList(),
    );
  }

  bool _isImage(String url) {
    final lower = url.toLowerCase();
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.webp');
  }
}

class _AttachmentPlaceholder extends StatelessWidget {
  const _AttachmentPlaceholder({required this.textColor});

  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: textColor.withValues(alpha: 0.1),
      child: Icon(
        Icons.attach_file_rounded,
        size: 28,
        color: textColor.withValues(alpha: 0.5),
      ),
    );
  }
}

// ── Delivery status icon ──────────────────────────────────────────────────────

class _DeliveryStatusIcon extends StatelessWidget {
  const _DeliveryStatusIcon({
    required this.status,
    required this.colors,
  });

  final MessageStatus status;
  final MessagingColors colors;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case MessageStatus.sending:
        return SizedBox(
          width: 12,
          height: 12,
          child: CircularProgressIndicator(
            strokeWidth: 1.5,
            color: colors.onOutgoingBubble.withValues(alpha: 0.6),
          ),
        );
      case MessageStatus.failed:
        return Icon(
          Icons.error_outline_rounded,
          size: 13,
          color: Colors.red.shade300,
        );
      case MessageStatus.sent:
        return Icon(
          Icons.check_rounded,
          size: 14,
          color: colors.deliveredTick,
        );
      case MessageStatus.delivered:
        return Icon(
          Icons.done_all_rounded,
          size: 14,
          color: colors.deliveredTick,
        );
      case MessageStatus.read:
        return Icon(
          Icons.done_all_rounded,
          size: 14,
          color: colors.readTick,
        );
    }
  }
}
