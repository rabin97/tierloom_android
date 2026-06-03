import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Theme-aware color tokens scoped to the messaging feature.
/// Pattern mirrors discover_colors.dart in the existing codebase.
class MessagingColors {
  const MessagingColors._({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.card,
    required this.border,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.primary,
    required this.primaryMuted,
    required this.unreadBadge,
    required this.onUnreadBadge,
    required this.outgoingBubble,
    required this.onOutgoingBubble,
    required this.incomingBubble,
    required this.onIncomingBubble,
    required this.inputBackground,
    required this.iconMuted,
    required this.online,
    required this.offerCard,
    required this.onOfferCard,
    required this.offerCardBorder,
    required this.deliveredTick,
    required this.readTick,
  });

  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color card;
  final Color border;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color primary;
  final Color primaryMuted;
  final Color unreadBadge;
  final Color onUnreadBadge;
  final Color outgoingBubble;
  final Color onOutgoingBubble;
  final Color incomingBubble;
  final Color onIncomingBubble;
  final Color inputBackground;
  final Color iconMuted;
  final Color online;
  final Color offerCard;
  final Color onOfferCard;
  final Color offerCardBorder;
  final Color deliveredTick;
  final Color readTick;

  static MessagingColors of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? _dark : _light;
  }

  static const _light = MessagingColors._(
    background: AppColors.backgroundLight,
    surface: AppColors.surfaceLight,
    surfaceElevated: AppColors.surfaceElevatedLight,
    card: AppColors.cardLight,
    border: AppColors.borderLight,
    divider: Color(0xFFE8EDF1),
    textPrimary: AppColors.textPrimaryLight,
    textSecondary: AppColors.textSecondaryLight,
    textTertiary: AppColors.textTertiaryLight,
    primary: AppColors.primary,
    primaryMuted: Color(0x1A855CFF),
    unreadBadge: AppColors.primary,
    onUnreadBadge: AppColors.white,
    outgoingBubble: AppColors.primary,
    onOutgoingBubble: AppColors.white,
    incomingBubble: Color(0xFFF1F0F5),
    onIncomingBubble: AppColors.textPrimaryLight,
    inputBackground: Color(0xFFF1F5F9),
    iconMuted: AppColors.textTertiaryLight,
    online: Color(0xFF22C55E),
    offerCard: Color(0xFFF5F3FF),
    onOfferCard: Color(0xFF4C1D95),
    offerCardBorder: Color(0xFFDDD6FE),
    deliveredTick: AppColors.textTertiaryLight,
    readTick: AppColors.secondary,
  );

  static const _dark = MessagingColors._(
    background: AppColors.backgroundDark,
    surface: AppColors.surfaceDark,
    surfaceElevated: AppColors.surfaceElevatedDark,
    card: AppColors.cardDark,
    border: AppColors.borderDark,
    divider: Color(0xFF1C2330),
    textPrimary: AppColors.textPrimaryDark,
    textSecondary: AppColors.textSecondaryDark,
    textTertiary: AppColors.textTertiaryDark,
    primary: AppColors.primary,
    primaryMuted: Color(0x1A855CFF),
    unreadBadge: AppColors.primary,
    onUnreadBadge: AppColors.white,
    outgoingBubble: AppColors.primary,
    onOutgoingBubble: AppColors.white,
    incomingBubble: Color(0xFF1A2332),
    onIncomingBubble: AppColors.textPrimaryDark,
    inputBackground: Color(0xFF151F2E),
    iconMuted: AppColors.textTertiaryDark,
    online: Color(0xFF4ADE80),
    offerCard: Color(0xFF16103A),
    onOfferCard: Color(0xFFDDD6FE),
    offerCardBorder: Color(0xFF3B2E6E),
    deliveredTick: AppColors.textTertiaryDark,
    readTick: AppColors.secondary,
  );
}
