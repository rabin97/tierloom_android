import 'package:flutter/material.dart';

/// Manages the app-wide [ThemeMode] with live change notifications.
///
/// Default is [ThemeMode.system], which automatically follows the device's
/// light / dark appearance setting. Call [setThemeMode] to override at runtime
/// — the change takes effect immediately without restarting the app.
///
/// Usage:
/// ```dart
/// // Declare a single global (or inject via InheritedWidget / DI):
/// final themeProvider = ThemeProvider();
///
/// // In MaterialApp:
/// ListenableBuilder(
///   listenable: themeProvider,
///   builder: (context, _) => MaterialApp(
///     theme:      AppTheme.light,
///     darkTheme:  AppTheme.dark,
///     themeMode:  themeProvider.themeMode,
///   ),
/// );
///
/// // Anywhere in the widget tree:
/// themeProvider.useDarkTheme();
/// themeProvider.useSystemTheme();
/// ```
class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;

  // ── Getters ────────────────────────────────────────────────────────────

  ThemeMode get themeMode => _themeMode;

  bool get isSystem => _themeMode == ThemeMode.system;
  bool get isLight => _themeMode == ThemeMode.light;
  bool get isDark => _themeMode == ThemeMode.dark;

  // ── Setters ────────────────────────────────────────────────────────────

  /// Set an explicit [ThemeMode]. No-op if already the same.
  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
  }

  /// Revert to following the device appearance setting.
  void useSystemTheme() => setThemeMode(ThemeMode.system);

  /// Force light mode regardless of device setting.
  void useLightTheme() => setThemeMode(ThemeMode.light);

  /// Force dark mode regardless of device setting.
  void useDarkTheme() => setThemeMode(ThemeMode.dark);

  /// Toggle between light and dark (exits system mode).
  void toggle() {
    setThemeMode(
      _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
    );
  }

  /// Returns the resolved [Brightness] given a [BuildContext].
  ///
  /// Useful when you need the actual brightness when [themeMode] is
  /// [ThemeMode.system].
  Brightness resolvedBrightness(BuildContext context) {
    switch (_themeMode) {
      case ThemeMode.light:
        return Brightness.light;
      case ThemeMode.dark:
        return Brightness.dark;
      case ThemeMode.system:
        return MediaQuery.platformBrightnessOf(context);
    }
  }
}
