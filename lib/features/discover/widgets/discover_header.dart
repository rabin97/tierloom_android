import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import '../utils/discover_colors.dart';
import 'discover_avatar.dart';

class DiscoverHeader extends StatelessWidget {
  const DiscoverHeader({
    super.key,
    required this.colors,
    this.onSearchTap,
    this.onOpenInbox,
    this.onCreate,
  });

  final DiscoverColors colors;
  final VoidCallback? onSearchTap;
  final VoidCallback? onOpenInbox;
  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) {
    final user = authSessionStore.user;
    final avatarUrl =
        user?.avatarUrl ??
        user?.brandProfile?.logoUrl ??
        user?.agencyProfile?.logoUrl;
    final displayName = _headerDisplayName(user);
    final colors = this.colors;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.chrome,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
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
                  size: 36,
                  colors: colors,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onSearchTap,
                  borderRadius: BorderRadius.circular(999),
                  child: Ink(
                    height: 38,
                    decoration: BoxDecoration(
                      color: colors.searchFill,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: colors.border),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        Icon(
                          Icons.search_rounded,
                          color: colors.textMuted,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Search',
                          style: AppTextStyles.bodyLarge.copyWith(
                            color: colors.textMuted,
                            fontSize: 16,
                            letterSpacing: 0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (onOpenInbox != null || onCreate != null)
              const SizedBox(width: 8),
            if (onOpenInbox != null)
              IconButton(
                onPressed: onOpenInbox,
                tooltip: 'Open inbox',
                constraints: const BoxConstraints.tightFor(
                  width: 38,
                  height: 38,
                ),
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: colors.textSecondary,
                ),
              ),
            if (onOpenInbox != null && onCreate != null)
              const SizedBox(width: 2),
            if (onCreate != null)
              IconButton(
                onPressed: onCreate,
                tooltip: 'Create',
                constraints: const BoxConstraints.tightFor(
                  width: 38,
                  height: 38,
                ),
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.add_rounded,
                  color: colors.textPrimary,
                  size: 32,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String _headerDisplayName(AuthUser? user) {
  final brandName = user?.brandProfile?.companyName?.trim() ?? '';
  if (brandName.isNotEmpty) return brandName;
  final agencyName = user?.agencyProfile?.agencyName?.trim() ?? '';
  if (agencyName.isNotEmpty) return agencyName;
  final displayName = user?.displayName.trim() ?? '';
  if (displayName.isNotEmpty) return displayName;
  final username = user?.username.trim() ?? '';
  if (username.isNotEmpty) return username;
  return 'Tierloom';
}
