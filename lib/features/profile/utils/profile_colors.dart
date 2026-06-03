import 'package:flutter/material.dart';

class ProfileColors {
  const ProfileColors({
    required this.page,
    required this.card,
    required this.cardDeep,
    required this.statsBg,
    required this.border,
    required this.strongDivider,
    required this.text,
    required this.muted,
    required this.faint,
    required this.blue,
    required this.purple,
    required this.chip,
    required this.chipBorder,
    required this.emptyBg,
    required this.dashed,
    required this.overlayButton,
    required this.overlayBorder,
    required this.lightButtonBg,
    required this.lightButtonText,
    required this.avatarRing,
  });

  final Color page;
  final Color card;
  final Color cardDeep;
  final Color statsBg;
  final Color border;
  final Color strongDivider;
  final Color text;
  final Color muted;
  final Color faint;
  final Color blue;
  final Color purple;
  final Color chip;
  final Color chipBorder;
  final Color emptyBg;
  final Color dashed;
  final Color overlayButton;
  final Color overlayBorder;
  final Color lightButtonBg;
  final Color lightButtonText;
  final Color avatarRing;

  bool get isDark => page.computeLuminance() < 0.2;

  static ProfileColors of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return const ProfileColors(
        page: Color(0xFF071119),
        card: Color(0xFF0A1720),
        cardDeep: Color(0xFF101725),
        statsBg: Color(0xFF101725),
        border: Color(0xFF223044),
        strongDivider: Color(0xFFD7DCE5),
        text: Color(0xFFF8FAFC),
        muted: Color(0xFF91A0B4),
        faint: Color(0xFF687993),
        blue: Color(0xFF06A8D5),
        purple: Color(0xFF8B5CF6),
        chip: Color(0xFF1A2638),
        chipBorder: Color(0xFF344862),
        emptyBg: Color(0x8C101927),
        dashed: Color(0xFF315071),
        overlayButton: Color(0x22FFFFFF),
        overlayBorder: Color(0x29FFFFFF),
        lightButtonBg: Colors.white,
        lightButtonText: Color(0xFF0F172A),
        avatarRing: Color(0xFF071119),
      );
    }

    return const ProfileColors(
      page: Color(0xFFF5F8FC),
      card: Color(0xFFFFFFFF),
      cardDeep: Color(0xFFF8FAFF),
      statsBg: Color(0xFFFFFFFF),
      border: Color(0xFFD9E2EE),
      strongDivider: Color(0xFFCBD5E1),
      text: Color(0xFF0F172A),
      muted: Color(0xFF475569),
      faint: Color(0xFF718096),
      blue: Color(0xFF0284C7),
      purple: Color(0xFF7C3AED),
      chip: Color(0xFFEAF0F8),
      chipBorder: Color(0xFFD3DDEA),
      emptyBg: Color(0xFFF7FAFE),
      dashed: Color(0xFFB7C7DA),
      overlayButton: Color(0xDDF8FAFC),
      overlayBorder: Color(0xFFE2E8F0),
      lightButtonBg: Color(0xFF0F172A),
      lightButtonText: Color(0xFFFFFFFF),
      avatarRing: Color(0xFFFFFFFF),
    );
  }
}
