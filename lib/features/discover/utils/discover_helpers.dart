import 'package:flutter/material.dart';

import '../data/discover_models.dart';
import 'discover_colors.dart';

/// Converts an API/network error into a user-facing message.
String discoverErrorMessage(Object error) {
  final message = error.toString().trim();
  if (message.isEmpty) return 'We could not load Discover right now.';
  if (message.startsWith('ApiException: ')) {
    return message.substring('ApiException: '.length);
  }
  return message;
}

/// Gradient colors used for avatar initials backgrounds, keyed by [DiscoverTone].
List<Color> toneGradient(DiscoverTone tone) {
  switch (tone) {
    case DiscoverTone.amber:
      return const [Color(0xFFFDE68A), Color(0xFFF59E0B)];
    case DiscoverTone.emerald:
      return const [Color(0xFFA7F3D0), Color(0xFF10B981)];
    case DiscoverTone.violet:
      return const [Color(0xFFDDD6FE), Color(0xFF8B5CF6)];
    case DiscoverTone.rose:
      return const [Color(0xFFFBCFE8), Color(0xFFE11D48)];
    case DiscoverTone.cyan:
      return const [Color(0xFF67E8F9), Color(0xFF0EA5E9)];
  }
}

/// Background / border / foreground colors for the format chip, keyed by [DiscoverTone].
ToneChipStyle toneChipStyle(DiscoverTone tone) {
  switch (tone) {
    case DiscoverTone.amber:
      return const ToneChipStyle(
        background: Color(0x26F59E0B),
        border: Color(0x66F59E0B),
        foreground: Color(0xFFFBBF24),
      );
    case DiscoverTone.emerald:
      return const ToneChipStyle(
        background: Color(0x2210B981),
        border: Color(0x6610B981),
        foreground: Color(0xFF34D399),
      );
    case DiscoverTone.violet:
      return const ToneChipStyle(
        background: Color(0x228B5CF6),
        border: Color(0x668B5CF6),
        foreground: Color(0xFFC4B5FD),
      );
    case DiscoverTone.rose:
      return const ToneChipStyle(
        background: Color(0x22E11D48),
        border: Color(0x66E11D48),
        foreground: Color(0xFFFB7185),
      );
    case DiscoverTone.cyan:
      return const ToneChipStyle(
        background: Color(0x2622D3EE),
        border: Color(0x6622D3EE),
        foreground: Color(0xFF67E8F9),
      );
  }
}

/// Parses a media aspect ratio string such as "16/9", "16:9", or "1.77".
double? parseAspectRatio(String value) {
  final match = RegExp(
    r'^(\d+(?:\.\d+)?)\s*(?:\/|:|x)\s*(\d+(?:\.\d+)?)$',
  ).firstMatch(value.trim().toLowerCase());
  if (match == null) return double.tryParse(value);

  final width = double.tryParse(match.group(1)!);
  final height = double.tryParse(match.group(2)!);
  if (width == null || height == null || width <= 0 || height <= 0) return null;
  return width / height;
}

/// Returns the icon that represents a user [role] string.
IconData roleIcon(String role) {
  switch (role) {
    case 'BRAND':
      return Icons.storefront_outlined;
    case 'AGENCY':
      return Icons.groups_2_outlined;
    default:
      return Icons.auto_awesome_outlined;
  }
}

/// Extracts up to 2 uppercase initials from a display [name].
String initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  final result = parts.take(2).map((p) => p[0].toUpperCase()).join();
  return result.isEmpty ? 'TL' : result;
}

/// Formats a raw integer count into a compact label (e.g. 1200 → "1.2k").
String formatCount(int value) {
  if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
  if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}k';
  return '$value';
}
