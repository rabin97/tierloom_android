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

    return Padding(
      padding: EdgeInsets.only(
        left: isMe ? 40 : 12,
        right: isMe ? 12 : 40,
        bottom: 2,
      ),
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 300),
          decoration: BoxDecoration(
            color: colors.offerCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.offerCardBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        isOffer
                            ? Icons.handshake_outlined
                            : Icons.upload_file_outlined,
                        size: 17,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      isOffer ? 'Offer' : 'Deliverable',
                      style: AppTextStyles.titleSmall.copyWith(
                        color: colors.onOfferCard,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
                    ),
                    if (offer != null) ...[
                      const Spacer(),
                      _OfferStatusChip(
                        status: offer.status,
                        colors: colors,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),

                // Description
                Text(
                  message.content.isNotEmpty
                      ? message.content
                      : (offer?.description ?? 'No description'),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.onOfferCard.withValues(alpha: 0.8),
                    letterSpacing: 0,
                    height: 1.4,
                  ),
                ),

                // Amount
                if (offer != null && offer.finalAmount > 0) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        Icons.payments_outlined,
                        size: 14,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        offer.formattedAmount,
                        style: AppTextStyles.labelLarge.copyWith(
                          color: colors.primary,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                ],

                // Timestamp
                const SizedBox(height: 8),
                Text(
                  messagingTimeLabel(message.createdAt),
                  style: AppTextStyles.labelSmall.copyWith(
                    color: colors.textTertiary,
                    fontSize: 10,
                    letterSpacing: 0,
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

// ── Offer status chip ─────────────────────────────────────────────────────────

class _OfferStatusChip extends StatelessWidget {
  const _OfferStatusChip({required this.status, required this.colors});

  final String status;
  final MessagingColors colors;

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = _statusStyle(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
          fontSize: 10,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  (String label, Color bg, Color fg) _statusStyle(String status) {
    switch (status.toUpperCase()) {
      case 'ACCEPTED':
        return ('Accepted', const Color(0xFF166534), const Color(0xFF4ADE80));
      case 'PENDING_CREATOR':
      case 'PENDING_BRAND':
        return ('Pending', const Color(0xFF78350F), const Color(0xFFFACC15));
      case 'REJECTED':
      case 'ARCHIVED_STALEMATE':
        return ('Rejected', const Color(0xFF7F1D1D), const Color(0xFFF87171));
      case 'FUNDS_HELD':
        return ('Live', const Color(0xFF1E3A5F), const Color(0xFF60A5FA));
      default:
        return (
          status.split('_').first,
          colors.primaryMuted,
          colors.primary,
        );
    }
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
