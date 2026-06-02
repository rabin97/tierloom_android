import 'package:flutter/material.dart';

@immutable
class CampaignColors {
  const CampaignColors({
    required this.background,
    required this.card,
    required this.footer,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentSoft,
    required this.accentBorder,
    required this.accentText,
    required this.warningSoft,
    required this.warningBorder,
    required this.warningText,
    required this.successSoft,
    required this.successBorder,
    required this.successText,
    required this.errorSoft,
    required this.errorBorder,
    required this.errorText,
    required this.gradientStart,
    required this.gradientMid,
  });

  final Color background;
  final Color card;
  final Color footer;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color accentSoft;
  final Color accentBorder;
  final Color accentText;
  final Color warningSoft;
  final Color warningBorder;
  final Color warningText;
  final Color successSoft;
  final Color successBorder;
  final Color successText;
  final Color errorSoft;
  final Color errorBorder;
  final Color errorText;
  final Color gradientStart;
  final Color gradientMid;

  static CampaignColors of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (!isDark) {
      return const CampaignColors(
        background: Color(0xFFF8FAFC),
        card: Color(0xFFFFFFFF),
        footer: Color(0xFFF1F5F9),
        border: Color(0xFFE2E8F0),
        textPrimary: Color(0xFF0F172A),
        textSecondary: Color(0xFF475569),
        textMuted: Color(0xFF64748B),
        accent: Color(0xFF0891B2),
        accentSoft: Color(0xFFE0F7FB),
        accentBorder: Color(0x6622D3EE),
        accentText: Color(0xFF0E7490),
        warningSoft: Color(0xFFFFEDD5),
        warningBorder: Color(0xFFFDBA74),
        warningText: Color(0xFFC2410C),
        successSoft: Color(0xFFDCFCE7),
        successBorder: Color(0xFF86EFAC),
        successText: Color(0xFF047857),
        errorSoft: Color(0xFFFEE2E2),
        errorBorder: Color(0xFFFCA5A5),
        errorText: Color(0xFFBE123C),
        gradientStart: Color(0xFF0C4A6E),
        gradientMid: Color(0xFF0E7490),
      );
    }

    return const CampaignColors(
      background: Color(0xFF09121A),
      card: Color(0xFF0D1A26),
      footer: Color(0xFF111827),
      border: Color(0x1FFFFFFF),
      textPrimary: Color(0xFFFFFFFF),
      textSecondary: Color(0xFFCBD5E1),
      textMuted: Color(0xFF94A3B8),
      accent: Color(0xFF22D3EE),
      accentSoft: Color(0x2622D3EE),
      accentBorder: Color(0x6622D3EE),
      accentText: Color(0xFF67E8F9),
      warningSoft: Color(0x26F97316),
      warningBorder: Color(0x66F97316),
      warningText: Color(0xFFF97316),
      successSoft: Color(0x2210B981),
      successBorder: Color(0x6610B981),
      successText: Color(0xFF34D399),
      errorSoft: Color(0x22E11D48),
      errorBorder: Color(0x66E11D48),
      errorText: Color(0xFFFB7185),
      gradientStart: Color(0xFF082F49),
      gradientMid: Color(0xFF155E75),
    );
  }
}
