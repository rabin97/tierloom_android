import 'package:flutter/material.dart';

import '../utils/messaging_colors.dart';

/// Shimmer-style skeleton loaders for the inbox and chat screens.
/// Uses pure animation — no external shimmer package required.
class InboxSkeleton extends StatelessWidget {
  const InboxSkeleton({super.key, this.itemCount = 7});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final colors = MessagingColors.of(context);
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      itemCount: itemCount,
      separatorBuilder: (_, __) => Divider(
        height: 1,
        thickness: 1,
        color: colors.divider,
        indent: 86,
      ),
      itemBuilder: (context, index) => _ConversationSkeletonRow(
        colors: colors,
        // Vary widths for a more natural look
        nameWidth: 80.0 + (index % 3) * 30,
        previewWidth: 140.0 + (index % 4) * 20,
      ),
    );
  }
}

class _ConversationSkeletonRow extends StatefulWidget {
  const _ConversationSkeletonRow({
    required this.colors,
    required this.nameWidth,
    required this.previewWidth,
  });

  final MessagingColors colors;
  final double nameWidth;
  final double previewWidth;

  @override
  State<_ConversationSkeletonRow> createState() =>
      _ConversationSkeletonRowState();
}

class _ConversationSkeletonRowState extends State<_ConversationSkeletonRow>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _shimmer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _shimmer = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shimmer,
      builder: (context, _) {
        final opacity = 0.35 + (_shimmer.value * 0.25);
        final base = widget.colors.border.withValues(alpha: opacity);

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            children: [
              // Avatar placeholder
              _Bone(
                width: 52,
                height: 52,
                radius: 26,
                color: base,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _Bone(
                          width: widget.nameWidth,
                          height: 13,
                          radius: 6,
                          color: base,
                        ),
                        const Spacer(),
                        _Bone(
                          width: 32,
                          height: 10,
                          radius: 5,
                          color: base,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _Bone(
                      width: widget.previewWidth,
                      height: 11,
                      radius: 5,
                      color: base.withValues(alpha: base.a * 0.7),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Simple rectangular bone for skeletons.
class _Bone extends StatelessWidget {
  const _Bone({
    required this.width,
    required this.height,
    required this.radius,
    required this.color,
  });

  final double width;
  final double height;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Skeleton rows for the message list inside a chat.
class ChatMessagesSkeleton extends StatelessWidget {
  const ChatMessagesSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = MessagingColors.of(context);
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      itemCount: 10,
      itemBuilder: (context, index) => _MessageSkeletonBubble(
        colors: colors,
        isMe: index % 3 == 0,
        width: 120.0 + (index % 5) * 30,
      ),
    );
  }
}

class _MessageSkeletonBubble extends StatefulWidget {
  const _MessageSkeletonBubble({
    required this.colors,
    required this.isMe,
    required this.width,
  });

  final MessagingColors colors;
  final bool isMe;
  final double width;

  @override
  State<_MessageSkeletonBubble> createState() => _MessageSkeletonBubbleState();
}

class _MessageSkeletonBubbleState extends State<_MessageSkeletonBubble>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _shimmer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _shimmer = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shimmer,
      builder: (context, _) {
        final opacity = 0.35 + (_shimmer.value * 0.25);
        final color = widget.colors.border.withValues(alpha: opacity);

        return Padding(
          padding: EdgeInsets.only(
            left: widget.isMe ? 80 : 12,
            right: widget.isMe ? 12 : 80,
            bottom: 8,
          ),
          child: Align(
            alignment: widget.isMe
                ? Alignment.centerRight
                : Alignment.centerLeft,
            child: Container(
              width: widget.width,
              height: 38,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
        );
      },
    );
  }
}
