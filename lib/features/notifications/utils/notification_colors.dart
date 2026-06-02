import 'package:flutter/material.dart';

import '../data/notification_models.dart';

class NotificationColors {
  const NotificationColors({
    required this.background,
    required this.chrome,
    required this.card,
    required this.searchFill,
    required this.border,
    required this.text,
    required this.textSecondary,
    required this.muted,
    required this.faint,
    required this.primary,
    required this.gold,
    required this.green,
    required this.shadow,
    required this.isDark,
  });

  final Color background;
  final Color chrome;
  final Color card;
  final Color searchFill;
  final Color border;
  final Color text;
  final Color textSecondary;
  final Color muted;
  final Color faint;
  final Color primary;
  final Color gold;
  final Color green;
  final Color shadow;
  final bool isDark;

  static NotificationColors of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return const NotificationColors(
        background: Color(0xFF071320),
        chrome: Color(0xFF081321),
        card: Color(0xFF0F1A2E),
        searchFill: Color(0xFF172235),
        border: Color(0x1FFFFFFF),
        text: Color(0xFFFFFFFF),
        textSecondary: Color(0xFFCBD5E1),
        muted: Color(0xFF94A3B8),
        faint: Color(0xFF64748B),
        primary: Color(0xFF22D3EE),
        gold: Color(0xFFF59E0B),
        green: Color(0xFF34D399),
        shadow: Color(0x66000000),
        isDark: true,
      );
    }

    return const NotificationColors(
      background: Color(0xFFF3F4F6),
      chrome: Color(0xFFFFFFFF),
      card: Color(0xFFFFFFFF),
      searchFill: Color(0xFFF1F5F9),
      border: Color(0xFFE2E8F0),
      text: Color(0xFF0F172A),
      textSecondary: Color(0xFF475569),
      muted: Color(0xFF64748B),
      faint: Color(0xFF718096),
      primary: Color(0xFF0EA5E9),
      gold: Color(0xFFF59E0B),
      green: Color(0xFF10B981),
      shadow: Color(0x14020A17),
      isDark: false,
    );
  }
}

class ToneStyle {
  const ToneStyle({
    required this.icon,
    required this.iconBg,
    required this.badgeBg,
    required this.badgeBorder,
    required this.accent,
    required this.unreadFill,
  });

  final Color icon;
  final Color iconBg;
  final Color badgeBg;
  final Color badgeBorder;
  final Color accent;
  final Color unreadFill;

  factory ToneStyle.from(NotificationColors colors, NotificationTone tone) {
    return switch (tone) {
      NotificationTone.amber => _tone(colors, const Color(0xFFD97706)),
      NotificationTone.emerald => _tone(colors, const Color(0xFF059669)),
      NotificationTone.violet => _tone(colors, const Color(0xFF7C3AED)),
      NotificationTone.rose => _tone(colors, const Color(0xFFE11D48)),
      NotificationTone.gold => _tone(colors, colors.gold),
      NotificationTone.cyan => _tone(colors, colors.primary),
    };
  }

  static ToneStyle _tone(NotificationColors colors, Color accent) {
    return ToneStyle(
      icon: accent,
      iconBg: accent.withValues(alpha: colors.isDark ? 0.16 : 0.12),
      badgeBg: accent.withValues(alpha: colors.isDark ? 0.13 : 0.08),
      badgeBorder: accent.withValues(alpha: colors.isDark ? 0.28 : 0.25),
      accent: accent,
      unreadFill: accent.withValues(alpha: colors.isDark ? 0.06 : 0.055),
    );
  }
}

