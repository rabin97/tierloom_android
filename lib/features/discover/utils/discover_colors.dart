import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

@immutable
class DiscoverColors {
  const DiscoverColors({
    required this.background,
    required this.chrome,
    required this.card,
    required this.searchFill,
    required this.mediaFill,
    required this.border,
    required this.avatarBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
  });

  final Color background;
  final Color chrome;
  final Color card;
  final Color searchFill;
  final Color mediaFill;
  final Color border;
  final Color avatarBorder;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;

  static DiscoverColors of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (!isDark) {
      return const DiscoverColors(
        background: Color(0xFFF3F4F6),
        chrome: Color(0xFFFFFFFF),
        card: Color(0xFFFFFFFF),
        searchFill: Color(0xFFF1F5F9),
        mediaFill: Color(0xFFF8FAFC),
        border: Color(0xFFE2E8F0),
        avatarBorder: Color(0xFFE2E8F0),
        textPrimary: Color(0xFF0F172A),
        textSecondary: Color(0xFF475569),
        textMuted: Color(0xFF64748B),
        accent: Color(0xFF0EA5E9),
      );
    }

    return const DiscoverColors(
      background: Color(0xFF071320),
      chrome: Color(0xFF081321),
      card: Color(0xFF0F1A2E),
      searchFill: Color(0xFF172235),
      mediaFill: Color(0xFF0B1424),
      border: Color(0x1AFFFFFF),
      avatarBorder: Color(0x1FFFFFFF),
      textPrimary: Color(0xFFFFFFFF),
      textSecondary: Color(0xFFCBD5E1),
      textMuted: Color(0xFF94A3B8),
      accent: Color(0xFF22D3EE),
    );
  }

  SystemUiOverlayStyle systemOverlayStyle(
    BuildContext context, {
    Color? statusBarColor,
    Color? navigationBarColor,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;

    return base.copyWith(
      statusBarColor: statusBarColor ?? chrome,
      systemNavigationBarColor: navigationBarColor ?? background,
      systemNavigationBarIconBrightness: isDark
          ? Brightness.light
          : Brightness.dark,
    );
  }
}

class ToneChipStyle {
  const ToneChipStyle({
    required this.background,
    required this.border,
    required this.foreground,
  });

  final Color background;
  final Color border;
  final Color foreground;
}
