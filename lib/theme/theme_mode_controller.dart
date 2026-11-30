import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_colors.dart';

class ThemeModeController extends ValueNotifier<ThemeMode> {
  ThemeModeController._() : super(ThemeMode.system) {
    AppColors.updateThemeMode(ThemeMode.system);
    _loadTheme();
  }

  static final ThemeModeController instance = ThemeModeController._();

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final themeStr = prefs.getString('theme_mode_v2');
    if (themeStr != null) {
      final mode = ThemeMode.values.firstWhere(
        (e) => e.name == themeStr,
        orElse: () => ThemeMode.system,
      );
      value = mode;
      AppColors.updateThemeMode(mode);
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    value = mode;
    AppColors.updateThemeMode(mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_mode_v2', mode.name);
  }
}
