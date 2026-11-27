import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Centralized Color System for Atrium
///
/// Specification:
/// - Main background: #F8F4F2 (Warm Ivory)
/// - Secondary surface: #FFFFFF (Soft White)
/// - Primary accent: #EBD5DA (Dusty Blush)
/// - Interactive accent: #B9798C (Muted Rose)
/// - Primary text: #30272D (Deep Ink)
/// - Secondary text: #75666D (Muted Mauve)
/// - Borders: #E9DFE1 (Pale Rose Grey)
/// - Premium accent: #563C46 (Deep Plum)
class AtriumColors {
  AtriumColors._();

  /// Main background - Warm Ivory (#F8F4F2)
  static const Color mainBackground = Color(0xFFF8F4F2);

  /// Secondary surface - Soft White (#FFFFFF)
  static const Color secondarySurface = Color(0xFFFFFFFF);

  /// Primary accent - Dusty Blush (#EBD5DA)
  static const Color primaryAccent = Color(0xFFEBD5DA);

  /// Interactive accent - Muted Rose (#B9798C)
  static const Color interactiveAccent = Color(0xFFB9798C);

  /// Primary text - Deep Ink (#30272D)
  static const Color primaryText = Color(0xFF30272D);

  /// Secondary text - Muted Mauve (#75666D)
  static const Color secondaryText = Color(0xFF75666D);

  /// Borders - Pale Rose Grey (#E9DFE1)
  static const Color borders = Color(0xFFE9DFE1);

  /// Premium accent - Deep Plum (#563C46)
  static const Color premiumAccent = Color(0xFF563C46);

  // Status & helper colors harmonious with Atrium Warm Ivory palette
  static const Color statusOnline = Color(0xFF2E7D32);
  static const Color statusPending = Color(0xFF75666D);
}

/// Centralized Atrium Theme & Styling Utilities
class AtriumTheme {
  AtriumTheme._();

  /// Primary action gradient: Interactive Accent -> Premium Accent
  static const LinearGradient buttonGradient = LinearGradient(
    colors: [AtriumColors.interactiveAccent, AtriumColors.premiumAccent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Subtle hero card gradient
  static LinearGradient heroGradient = LinearGradient(
    colors: [
      AtriumColors.primaryAccent.withValues(alpha: 0.35),
      AtriumColors.secondarySurface,
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Standard card decoration in Atrium
  static BoxDecoration cardDecoration({
    BorderRadius? borderRadius,
    Color? color,
    Border? border,
    List<BoxShadow>? boxShadow,
  }) {
    return BoxDecoration(
      color: color ?? AtriumColors.secondarySurface,
      borderRadius: borderRadius ?? BorderRadius.circular(16),
      border: border ?? Border.all(color: AtriumColors.borders, width: 1.0),
      boxShadow: boxShadow ??
          [
            BoxShadow(
              color: AtriumColors.primaryText.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
    );
  }

  /// Typography helpers for Atrium
  static TextStyle titleLarge = GoogleFonts.syne(
    fontSize: 26,
    fontWeight: FontWeight.w800,
    color: AtriumColors.primaryText,
    letterSpacing: -0.5,
  );

  static TextStyle titleMedium = GoogleFonts.syne(
    fontSize: 20,
    fontWeight: FontWeight.w800,
    color: AtriumColors.primaryText,
  );

  static TextStyle sectionHeader = GoogleFonts.dmSans(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 2.0,
    color: AtriumColors.secondaryText,
  );

  static TextStyle bodyPrimary = GoogleFonts.dmSans(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AtriumColors.primaryText,
  );

  static TextStyle bodySecondary = GoogleFonts.dmSans(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AtriumColors.secondaryText,
  );

  static TextStyle caption = GoogleFonts.dmSans(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AtriumColors.secondaryText,
  );
}
