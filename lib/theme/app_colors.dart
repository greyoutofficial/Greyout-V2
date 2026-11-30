import 'dart:ui';

import 'package:flutter/material.dart';

/// App color palette with coordinated light and dark variants.
class AppColors {
  AppColors._();

  static Brightness get _platformBrightness =>
      PlatformDispatcher.instance.platformBrightness;
  static ThemeMode _themeMode = ThemeMode.system;

  static Brightness get currentBrightness {
    if (_themeMode == ThemeMode.system) {
      return _platformBrightness;
    }
    return _themeMode == ThemeMode.dark ? Brightness.dark : Brightness.light;
  }

  static bool get _isDarkMode => currentBrightness == Brightness.dark;

  static void updateThemeMode(ThemeMode themeMode) {
    _themeMode = themeMode;
  }

  static const Color _darkBackground = Color(0xFF131318);
  static const Color _darkSurface = Color(0xFF0E0E13);
  static const Color _darkSurfaceLight = Color(0xFF1F1F24);
  static const Color _darkCard = Color(0xFF181820);
  static const Color _darkCardElevated = Color(0xFF2A292F);

  static const Color _lightBackground = Color(0xFFFFFDF5);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _lightSurfaceLight = Color(0xFFF5F3EA);
  static const Color _lightCard = Color(0xFFFFFFFF);
  static const Color _lightCardElevated = Color(0xFFECE4FF);

  static const Color _darkPrimary = Color(0xFF7C3AED);
  static const Color _darkPrimaryLight = Color(0xFFD2BBFF);
  static const Color _darkPrimaryDark = Color(0xFF5A00C6);
  static const Color _darkSecondary = Color(0xFFFF2E93);
  static const Color _darkSecondaryLight = Color(0xFFFFB0C9);
  static const Color _darkAccent = Color(0xFFE0FE10);

  static const Color _lightPrimary = Color(0xFF7C3AED);
  static const Color _lightPrimaryLight = Color(0xFF9D7BFF);
  static const Color _lightPrimaryDark = Color(0xFF5B21B6);
  static const Color _lightSecondary = Color(0xFFFF2E93);
  static const Color _lightSecondaryLight = Color(0xFFFFD9E3);
  static const Color _lightAccent = Color(0xFF2563EB);

  static const Color _darkTextPrimary = Color(0xFFE4E1E9);
  static const Color _darkTextSecondary = Color(0xFFCCC3D8);
  static const Color _darkTextHint = Color(0xFF958DA1);
  static const Color _darkTextAccent = Color(0xFFD2BBFF);

  static const Color _lightTextPrimary = Color(0xFF0F0F14);
  static const Color _lightTextSecondary = Color(0xFF5A5068);
  static const Color _lightTextHint = Color(0xFF9286A7);
  static const Color _lightTextAccent = Color(0xFF7C3AED);

  static const Color _success = Color(0xFF10B981);
  static const Color _error = Color(0xFFFFB4AB);
  static const Color _warning = Color(0xFFE0FE10);
  static const Color _info = Color(0xFF2563EB);

  static const Color _darkBorder = Color(0xFF4A4455);
  static const Color _darkDivider = Color(0xFF2A292F);
  static const Color _lightBorder = Color(0xFFC5C1D8);
  static const Color _lightDivider = Color(0xFFF9F8FD);

  static const Color _heartRed = Color(0xFFFF3E65);
  static const Color _ventBlue = Color(0xFF4ECDC4);
  static const Color _brandLogo = Color(0xFF36266A);
  static const Color _notificationBadge = Color(0xFFFF4B63);
  static const Color _reactionHeartBg = Color(0xFFF8ECF9);
  static const Color _reactionHeartIcon = Color(0xFFF03E65);
  static const Color _reactionLaughBg = Color(0xFFF4EEFD);
  static const Color _reactionCommentBg = Color(0xFFF4F0FC);
  static const Color _tagStudyingBg = Color(0xFFEAF5EA);
  static const Color _tagStudyingText = Color(0xFF558A55);
  static const Color _tagFeelingLowBg = Color(0xFFF0F5E8);
  static const Color _tagFeelingLowText = Color(0xFF6E9545);

  static const LinearGradient _darkPrimaryGradient = LinearGradient(
    colors: [_darkPrimary, _darkSecondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient _lightPrimaryGradient = LinearGradient(
    colors: [Color(0xFF516BF0), Color(0xFF694AD5)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient _darkScaffoldGradient = LinearGradient(
    colors: [_darkBackground, _darkSurface],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient _lightScaffoldGradient = LinearGradient(
    colors: [_lightBackground, Color(0xFFEDE6FF)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient _darkCardGradient = LinearGradient(
    colors: [_darkCard, _darkCardElevated],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient _lightCardGradient = LinearGradient(
    colors: [_lightCard, _lightCardElevated],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static Color backgroundFor(Brightness brightness) =>
      brightness == Brightness.dark ? _darkBackground : _lightBackground;

  static Color surfaceFor(Brightness brightness) =>
      brightness == Brightness.dark ? _darkSurface : _lightSurface;

  static Color surfaceLightFor(Brightness brightness) =>
      brightness == Brightness.dark ? _darkSurfaceLight : _lightSurfaceLight;

  static Color cardFor(Brightness brightness) =>
      brightness == Brightness.dark ? _darkCard : _lightCard;

  static Color cardElevatedFor(Brightness brightness) =>
      brightness == Brightness.dark ? _darkCardElevated : _lightCardElevated;

  static Color primaryFor(Brightness brightness) =>
      brightness == Brightness.dark ? _darkPrimary : _lightPrimary;

  static Color primaryLightFor(Brightness brightness) =>
      brightness == Brightness.dark ? _darkPrimaryLight : _lightPrimaryLight;

  static Color primaryDarkFor(Brightness brightness) =>
      brightness == Brightness.dark ? _darkPrimaryDark : _lightPrimaryDark;

  static Color secondaryFor(Brightness brightness) =>
      brightness == Brightness.dark ? _darkSecondary : _lightSecondary;

  static Color secondaryLightFor(Brightness brightness) => brightness ==
          Brightness.dark
      ? _darkSecondaryLight
      : _lightSecondaryLight;

  static Color accentFor(Brightness brightness) =>
      brightness == Brightness.dark ? _darkAccent : _lightAccent;

  static Color textPrimaryFor(Brightness brightness) => brightness ==
          Brightness.dark
      ? _darkTextPrimary
      : _lightTextPrimary;

  static Color textSecondaryFor(Brightness brightness) => brightness ==
          Brightness.dark
      ? _darkTextSecondary
      : _lightTextSecondary;

  static Color textHintFor(Brightness brightness) =>
      brightness == Brightness.dark ? _darkTextHint : _lightTextHint;

  static Color textAccentFor(Brightness brightness) => brightness ==
          Brightness.dark
      ? _darkTextAccent
      : _lightTextAccent;

  static Color borderFor(Brightness brightness) =>
      brightness == Brightness.dark ? _darkBorder : _lightBorder;

  static Color dividerFor(Brightness brightness) =>
      brightness == Brightness.dark ? _darkDivider : _lightDivider;

  static LinearGradient primaryGradientFor(Brightness brightness) =>
      brightness == Brightness.dark
          ? _darkPrimaryGradient
          : _lightPrimaryGradient;

  static LinearGradient scaffoldGradientFor(Brightness brightness) =>
      brightness == Brightness.dark
          ? _darkScaffoldGradient
          : _lightScaffoldGradient;

  static LinearGradient cardGradientFor(Brightness brightness) =>
      brightness == Brightness.dark ? _darkCardGradient : _lightCardGradient;

  static Color get background => backgroundFor(currentBrightness);
  static Color get surface => surfaceFor(currentBrightness);
  static Color get surfaceLight => surfaceLightFor(currentBrightness);
  static Color get card => cardFor(currentBrightness);
  static Color get cardElevated => cardElevatedFor(currentBrightness);

  static Color get primary => primaryFor(currentBrightness);
  static Color get primaryLight => primaryLightFor(currentBrightness);
  static Color get primaryDark => primaryDarkFor(currentBrightness);
  static Color get secondary => secondaryFor(currentBrightness);
  static Color get secondaryLight => secondaryLightFor(currentBrightness);
  static Color get accent => accentFor(currentBrightness);

  static LinearGradient get primaryGradient =>
      primaryGradientFor(currentBrightness);
  static LinearGradient get darkGradient =>
      scaffoldGradientFor(currentBrightness);
  static LinearGradient get cardGradient => cardGradientFor(currentBrightness);

  static Color get textPrimary => textPrimaryFor(currentBrightness);
  static Color get textSecondary => textSecondaryFor(currentBrightness);
  static Color get textHint => textHintFor(currentBrightness);
  static Color get textAccent => textAccentFor(currentBrightness);

  static Color get success => _success;
  static Color get error => _error;
  static Color get warning => _warning;
  static Color get info => _info;

  static Color get border => borderFor(currentBrightness);
  static Color get divider => dividerFor(currentBrightness);

  static Color get heartRed => _heartRed;
  static Color get ventBlue => _ventBlue;
  static Color get brandLogo => _brandLogo;
  static Color get notificationBadge => _notificationBadge;
  static Color get reactionHeartBg => _reactionHeartBg;
  static Color get reactionHeartIcon => _reactionHeartIcon;
  static Color get reactionLaughBg => _reactionLaughBg;
  static Color get reactionCommentBg => _reactionCommentBg;
  static Color get tagStudyingBg => _tagStudyingBg;
  static Color get tagStudyingText => _tagStudyingText;
  static Color get tagFeelingLowBg => _tagFeelingLowBg;
  static Color get tagFeelingLowText => _tagFeelingLowText;
  static LinearGradient get bottomNavCenterGradient => _lightPrimaryGradient;
  static Color get primaryContainer => _lightPrimaryLight;
  static Color get onPrimaryContainer => Color(0xFF5A45A3);

  static bool get isDarkMode => _isDarkMode;
}
