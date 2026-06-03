import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../utils/messaging_colors.dart';

/// The message composer bar at the bottom of the chat screen.
class ChatInputBar extends StatefulWidget {
  const ChatInputBar({
    super.key,
    required this.onSend,
    this.onTypingChanged,
    this.enabled = true,
  });

  final void Function(String content) onSend;
  final void Function(bool isTyping)? onTypingChanged;
  final bool enabled;

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _hasText = false;
  bool _isTyping = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final hasText = _controller.text.trim().isNotEmpty;
    if (hasText != _hasText) {
      setState(() => _hasText = hasText);
    }

    final isTyping = hasText;
    if (isTyping != _isTyping) {
      _isTyping = isTyping;
      widget.onTypingChanged?.call(isTyping);
    }
  }

  void _send() {
    final content = _controller.text.trim();
    if (content.isEmpty || !widget.enabled) return;
    _controller.clear();
    widget.onSend(content);
    widget.onTypingChanged?.call(false);
    _isTyping = false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = MessagingColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.divider)),
      ),
      padding: EdgeInsets.only(
        left: 12,
        right: 12,
        top: 10,
        bottom: MediaQuery.paddingOf(context).bottom + 10,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // ── Attachment button ──────────────────────────────────────
          _InputIconButton(
            icon: Icons.attach_file_rounded,
            color: colors.iconMuted,
            onTap: widget.enabled ? _handleAttachment : null,
            tooltip: 'Attach file',
          ),
          const SizedBox(width: 6),

          // ── Text field ─────────────────────────────────────────────
          Expanded(
            child: Container(
              constraints: const BoxConstraints(maxHeight: 120),
              decoration: BoxDecoration(
                color: colors.inputBackground,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Scrollbar(
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  enabled: widget.enabled,
                  minLines: 1,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: colors.textPrimary,
                    letterSpacing: 0,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Message…',
                    hintStyle: AppTextStyles.bodyMedium.copyWith(
                      color: colors.textTertiary,
                      letterSpacing: 0,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    isDense: true,
                  ),
                  onSubmitted: (_) => _send(),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),

          // ── Send button ────────────────────────────────────────────
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: animation,
              child: child,
            ),
            child: _hasText
                ? _SendButton(
                    key: const ValueKey('send'),
                    enabled: widget.enabled,
                    colors: colors,
                    onTap: _send,
                  )
                : _InputIconButton(
                    key: const ValueKey('emoji'),
                    icon: Icons.sentiment_satisfied_alt_outlined,
                    color: colors.iconMuted,
                    onTap: null,
                    tooltip: 'Emoji',
                  ),
          ),
        ],
      ),
    );
  }

  void _handleAttachment() {
    // Attachment picker — placeholder for future implementation
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('File attachments coming soon'),
        duration: Duration(seconds: 2),
      ),
    );
  }
}

// ── Send button ───────────────────────────────────────────────────────────────

class _SendButton extends StatelessWidget {
  const _SendButton({
    super.key,
    required this.enabled,
    required this.colors,
    required this.onTap,
  });

  final bool enabled;
  final MessagingColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: enabled
              ? colors.primary
              : colors.primary.withValues(alpha: 0.4),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.send_rounded,
          size: 20,
          color: Colors.white,
        ),
      ),
    );
  }
}

// ── Icon action button ────────────────────────────────────────────────────────

class _InputIconButton extends StatelessWidget {
  const _InputIconButton({
    super.key,
    required this.icon,
    required this.color,
    required this.onTap,
    required this.tooltip,
  });

  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            icon,
            size: 24,
            color: onTap != null ? color : color.withValues(alpha: 0.3),
          ),
        ),
      ),
    );
  }
}
