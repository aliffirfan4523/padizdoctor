import '../../../core/l10n/tr.dart';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A service that stores and retrieves user settings using shared_preferences.
class SettingsService {
  static const _themeKey = 'theme_mode';

  static const _languageKey = 'language';

  /// The chosen language, or else Malay on a phone set to Malay.
  Future<AppLanguage> language() async {
    String? saved;
    try {
      saved = (await SharedPreferences.getInstance()).getString(_languageKey);
    } catch (e) {
      debugPrint('Error loading language: $e');
    }
    final code = saved ?? PlatformDispatcher.instance.locale.languageCode;
    return code == 'ms' ? AppLanguage.ms : AppLanguage.en;
  }

  Future<void> updateLanguage(AppLanguage language) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_languageKey, language.name);
    } catch (e) {
      debugPrint('Error saving language: $e');
    }
  }

  /// Loads the User's preferred ThemeMode from local storage.
  Future<ThemeMode> themeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final themeString = prefs.getString(_themeKey);
      if (themeString == 'light') {
        return ThemeMode.light;
      } else if (themeString == 'dark') {
        return ThemeMode.dark;
      } else if (themeString == 'system') {
        return ThemeMode.system;
      }
    } catch (e) {
      // Fallback in case of storage read issues
      debugPrint('Error loading theme mode: $e');
    }
    return ThemeMode.system;
  }

  /// Persists the user's preferred ThemeMode to local storage.
  Future<void> updateThemeMode(ThemeMode theme) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_themeKey, theme.name);
    } catch (e) {
      debugPrint('Error saving theme mode: $e');
    }
  }
}
