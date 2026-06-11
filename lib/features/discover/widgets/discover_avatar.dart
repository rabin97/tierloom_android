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
    final cleanImageUrl = imageUrl?.trim();
    final hasImage = cleanImageUrl != null && cleanImageUrl.isNotEmpty;

    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: colors.avatarBorder),
        ),
        child: Padding(
          padding: const EdgeInsets.all(1),
          child: ClipOval(
            child: hasImage
                ? Image.network(
                    cleanImageUrl,
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        _AvatarInitials(abbrev: abbrev, size: size, tone: tone),
                  )
                : _AvatarInitials(abbrev: abbrev, size: size, tone: tone),
          ),
        ),
      ),
    );
  }
}

class _AvatarInitials extends StatelessWidget {
  const _AvatarInitials({
    required this.abbrev,
    required this.size,
    required this.tone,
  });

  final String abbrev;
  final double size;
  final DiscoverTone tone;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: toneGradient(tone),
        ),
      ),
      child: Center(
        child: Text(
          abbrev,
          style: AppTextStyles.titleMedium.copyWith(
            color: const Color(0xFF04111F),
            fontSize: size * 0.28,
            letterSpacing: 0,
          ),
        ),
      ),
    );
  }
}
