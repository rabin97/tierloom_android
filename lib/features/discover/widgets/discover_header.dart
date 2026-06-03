import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../../auth/data/auth_session_store.dart';
import '../utils/discover_colors.dart';
import 'discover_avatar.dart';

class DiscoverHeader extends StatelessWidget {
  const DiscoverHeader({super.key, required this.colors, this.onCreatePost});

  final DiscoverColors colors;
  final VoidCallback? onCreatePost;

  @override
  Widget build(BuildContext context) {
    final user = authSessionStore.user;
    final avatarUrl = user?.avatarUrl;
    final displayName = user?.displayName.isNotEmpty == true
        ? user!.displayName
        : 'Tierloom';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.chrome,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: Row(
          children: [
            Tooltip(
              message: 'Open user menu',
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Scaffold.maybeOf(context)?.openDrawer(),
                child: DiscoverAvatar(
                  name: displayName,
                  imageUrl: avatarUrl,
                  size: 48,
                  colors: colors,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: colors.searchFill,
                  borderRadius: BorderRadius.circular(999),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    Icon(Icons.search_rounded, color: colors.textMuted),
                    const SizedBox(width: 10),
                    Text(
                      'Search',
                      style: AppTextStyles.bodyLarge.copyWith(
                        color: colors.textMuted,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 14),
            IconButton(
              onPressed: onCreatePost,
              tooltip: 'Post new content',
              icon: Icon(Icons.add_box_outlined, color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
