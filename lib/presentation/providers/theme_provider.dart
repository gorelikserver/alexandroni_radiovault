import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'device_provider.dart' show sharedPreferencesProvider;

const String _themePreferenceKey = 'app_theme_mode';

/// Theme mode notifier that persists theme preference
class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  static const String _key = _themePreferenceKey;
  final SharedPreferences _prefs;

  ThemeModeNotifier(this._prefs) : super(_loadThemeMode(_prefs));

  /// Load theme mode from preferences
  static ThemeMode _loadThemeMode(SharedPreferences prefs) {
    final themeIndex = prefs.getInt(_key);
    if (themeIndex == null) return ThemeMode.system;
    return ThemeMode.values[themeIndex];
  }

  /// Set theme mode and persist to preferences
  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await _prefs.setInt(_key, mode.index);
  }

  /// Toggle between light and dark mode
  Future<void> toggleTheme() async {
    if (state == ThemeMode.light) {
      await setThemeMode(ThemeMode.dark);
    } else {
      await setThemeMode(ThemeMode.light);
    }
  }

  /// Check if dark mode is active
  bool get isDarkMode => state == ThemeMode.dark;

  /// Check if light mode is active
  bool get isLightMode => state == ThemeMode.light;

  /// Check if system mode is active
  bool get isSystemMode => state == ThemeMode.system;
}

/// Theme mode provider
final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  // Get SharedPreferences instance from device_provider
  final prefs = ref.watch(sharedPreferencesProvider);
  return ThemeModeNotifier(prefs);
});

/// Helper provider to check if dark mode is active
final isDarkModeProvider = Provider<bool>((ref) {
  final themeMode = ref.watch(themeModeProvider);
  return themeMode == ThemeMode.dark;
});

/// Helper provider to check if light mode is active
final isLightModeProvider = Provider<bool>((ref) {
  final themeMode = ref.watch(themeModeProvider);
  return themeMode == ThemeMode.light;
});
