import 'package:flutter/material.dart';

/// Single, theme-aware colour palette shared by every screen.
///
/// Previously each screen had its own private copy of this class with
/// hard-coded LIGHT colours, so dark mode never changed anything.
/// [isDark] is refreshed by [sync] (called from MaterialApp.builder in
/// main.dart and from each screen's build) whenever the theme changes.
class NewPalette {
  NewPalette._();

  static bool isDark = false;

  /// Sets the palette explicitly. Useful for widgets whose [Theme] is captured
  /// at push time (e.g. modal bottom sheets) and therefore does not rebuild
  /// when the app theme changes.
  static void setDark(bool value) {
    isDark = value;
  }

  static void sync(BuildContext context) {
    setDark(Theme.of(context).brightness == Brightness.dark);
  }

  static Color _c(Color light, Color dark) => isDark ? dark : light;

  // Accent / interactive colour (button backgrounds, active states).
  // Light: near-black.  Dark: slate-indigo that keeps white labels readable.
  static Color get primary =>
      _c(const Color(0xFF1C1C1F), const Color(0xFF6B7BA8));

  // Page background.
  static Color get background =>
      _c(const Color(0xFFFFFFFF), const Color(0xFF0A0A12));

  // Main text / icon colour (named "white" historically).
  static Color get white =>
      _c(const Color(0xFF1C1C1F), const Color(0xFFE8E8F4));

  // Secondary + muted text.
  static Color get surfaceMuted =>
      _c(const Color(0xFF6B7280), const Color(0xFF9CA3AF));
  static Color get textMuted =>
      _c(const Color(0xFF9CA3AF), const Color(0xFF6B7280));

  // Surfaces.
  static Color get cardBg =>
      _c(const Color(0xFFFFFFFF), const Color(0xFF14141F));
  static Color get primarySoft =>
      _c(const Color(0xFFF3F4F6), const Color(0xFF1C1C2A));
  static Color get buttonBg =>
      _c(const Color(0xFFF9FAFB), const Color(0xFF1C1C2A));

  // Borders / dividers.
  static Color get border =>
      _c(const Color(0xFFE5E7EB), const Color(0xFF2A2A3E));
  static Color get glassBorder => border;

  // Destructive.
  static Color get danger =>
      _c(const Color(0xFFDC2626), const Color(0xFFF87171));
}
