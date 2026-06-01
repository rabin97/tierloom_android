/// Tierloom Design Token: Spacing
///
/// All values are dp (density-independent pixels).
/// Grid base: 4 dp, with key steps at 8, 12, 16, 24, 32, 48.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
  static const double xxxl = 64;

  /// Section-level padding (horizontal page margin).
  static const double pagePadding = 16;
}

/// Tierloom Design Token: Border Radius
///
/// iOS reference: sm=8, md=14, lg=22.
/// Aligned to Material 3 shape scale.
abstract final class AppRadius {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Fully rounded pill shape.
  static const double full = 9999;
}

/// Tierloom Design Token: Elevation
///
/// Used for shadows and surface tonal overlay intensity.
abstract final class AppElevation {
  static const double none = 0;
  static const double xs = 1;
  static const double sm = 2;
  static const double md = 4;
  static const double lg = 8;
  static const double xl = 16;
}
