import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../data/discover_models.dart';
import '../utils/discover_colors.dart';
import '../utils/discover_helpers.dart';

/// Circular avatar widget used in [DiscoverHeader] and [DiscoverPostCard].
/// Shows a network image when [imageUrl] is provided, otherwise renders
/// colored initials using the [tone] gradient.
class DiscoverAvatar extends StatelessWidget {
  const DiscoverAvatar({
    super.key,
    required this.name,
    required this.size,
    required this.colors,
    this.imageUrl,
    this.tone = DiscoverTone.cyan,
  });

  final String name;
  final String? imageUrl;
  final double size;
  final DiscoverColors colors;
  final DiscoverTone tone;

  @override
  Widget build(BuildContext context) {
    final abbrev = initials(name);

    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: imageUrl == null
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: toneGradient(tone),
              )
            : null,
        border: Border.all(color: colors.avatarBorder),
      ),
      child: imageUrl == null
          ? Center(
              child: Text(
                abbrev,
                style: AppTextStyles.titleMedium.copyWith(
                  color: const Color(0xFF04111F),
                  fontSize: size * 0.28,
                  letterSpacing: 0,
                ),
              ),
            )
          : Image.network(
              imageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Center(
                child: Text(
                  abbrev,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: colors.textPrimary,
                    letterSpacing: 0,
                  ),
                ),
              ),
            ),
    );
  }
}
