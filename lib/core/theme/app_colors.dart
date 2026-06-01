import 'package:flutter/material.dart';

/// Tierloom Brand Color Palette
///
/// Sources:
///   - Web client: `globals.css` CSS custom properties
///   - iOS app: `Assets.xcassets/*.colorset` color definitions
///
/// Conversion note: iOS sRGB floats → 8-bit hex (value × 255, rounded).
abstract final class AppColors {
  // ── Primary Brand ─────────────────────────────────────────────────────
  /// Tierloom Purple — primary interactive color, brand signature.
  static const Color primary = Color(0xFF855CFF);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainerLight = Color(0xFFEDE8FF);
  static const Color primaryContainerDark = Color(0xFF2D1F4A);
  static const Color onPrimaryContainerLight = Color(0xFF2D1F4A);
  static const Color onPrimaryContainerDark = Color(0xFFCBB8FF);

  // ── Secondary Brand ───────────────────────────────────────────────────
  /// Tierloom Cyan — accent / highlight color used across iOS and web.
  static const Color secondary = Color(0xFF22D3EE);
  static const Color onSecondary = Color(0xFF0D121A);
  static const Color secondaryContainerLight = Color(0xFFD4F4FB);
  static const Color secondaryContainerDark = Color(0xFF0E3A45);
  static const Color onSecondaryContainerLight = Color(0xFF003B4A);
  static const Color onSecondaryContainerDark = Color(0xFF22D3EE);

  // ── Light Mode ────────────────────────────────────────────────────────
  /// Page / scaffold background.
  static const Color backgroundLight = Color(0xFFF8FAFC);

  /// Default surface (cards, sheets, dialogs).
  static const Color surfaceLight = Color(0xFFFFFFFF);

  /// Slightly elevated surfaces (inputs, chips).
  static const Color surfaceElevatedLight = Color(0xFFF1F6F9);

  /// Card background.
  static const Color cardLight = Color(0xFFFFFFFF);

  /// Dividers and borders.
  static const Color borderLight = Color(0xFFD2DBE0);

  static const Color textPrimaryLight = Color(0xFF101214);
  static const Color textSecondaryLight = Color(0xFF404A52);
  static const Color textTertiaryLight = Color(0xFF687582);

  static const Color successLight = Color(0xFF0C8462);
  static const Color successContainerLight = Color(0xFFCDF3E4);
  static const Color warningLight = Color(0xFFD67716);
  static const Color warningContainerLight = Color(0xFFFFEDD4);
  static const Color errorLight = Color(0xFFD6262A);
  static const Color errorContainerLight = Color(0xFFFFDAD6);

  // ── Dark Mode ─────────────────────────────────────────────────────────
  /// Page / scaffold background (deep navy — matches web #09121A exactly).
  static const Color backgroundDark = Color(0xFF09121A);

  /// Default surface.
  static const Color surfaceDark = Color(0xFF101316);

  /// Slightly elevated surfaces.
  static const Color surfaceElevatedDark = Color(0xFF171B20);

  /// Card background (matches web dark card #0d1a26).
  static const Color cardDark = Color(0xFF0D1A26);

  /// Dividers and borders.
  static const Color borderDark = Color(0xFF242A30);

  static const Color textPrimaryDark = Color(0xFFECF0F4);
  static const Color textSecondaryDark = Color(0xFFB4C0C8);
  static const Color textTertiaryDark = Color(0xFF82909C);

  static const Color successDark = Color(0xFF56D38F);
  static const Color successContainerDark = Color(0xFF0A3D28);
  static const Color warningDark = Color(0xFFFAB13A);
  static const Color warningContainerDark = Color(0xFF4A2E00);
  static const Color errorDark = Color(0xFFFF624D);
  static const Color errorContainerDark = Color(0xFF93000A);

  // ── Neutral Globals ───────────────────────────────────────────────────
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color transparent = Color(0x00000000);
}
