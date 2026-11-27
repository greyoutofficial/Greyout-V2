import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greyoutapp/theme/atrium_colors.dart';

/// Helper to calculate relative luminance according to WCAG 2.1
double calculateLuminance(Color color) {
  double transform(double channel) {
    return channel <= 0.03928
        ? channel / 12.92
        : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  }

  final r = transform(color.r);
  final g = transform(color.g);
  final b = transform(color.b);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

/// Calculate contrast ratio between two colors: (L1 + 0.05) / (L2 + 0.05)
double calculateContrastRatio(Color foreground, Color background) {
  final l1 = calculateLuminance(foreground);
  final l2 = calculateLuminance(background);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('Phase 3: Atrium Visual Identity & Exact Palette Tests', () {
    test('Exact 8-Color Palette Specification Compliance', () {
      // Main background: #F8F4F2
      expect(AtriumColors.mainBackground, const Color(0xFFF8F4F2));

      // Secondary surface: #FFFFFF
      expect(AtriumColors.secondarySurface, const Color(0xFFFFFFFF));

      // Primary accent: #EBD5DA
      expect(AtriumColors.primaryAccent, const Color(0xFFEBD5DA));

      // Interactive accent: #B9798C
      expect(AtriumColors.interactiveAccent, const Color(0xFFB9798C));

      // Primary text: #30272D
      expect(AtriumColors.primaryText, const Color(0xFF30272D));

      // Secondary text: #75666D
      expect(AtriumColors.secondaryText, const Color(0xFF75666D));

      // Borders: #E9DFE1
      expect(AtriumColors.borders, const Color(0xFFE9DFE1));

      // Premium accent: #563C46
      expect(AtriumColors.premiumAccent, const Color(0xFF563C46));
    });

    test('Atrium Contrast & Readability Verification (WCAG 2.1 Standards)', () {
      // Primary Text on Main Background
      final primaryOnBg = calculateContrastRatio(
        AtriumColors.primaryText,
        AtriumColors.mainBackground,
      );
      // AAA requires >= 7.0 for normal text
      expect(
        primaryOnBg,
        greaterThan(10.0),
        reason: 'Primary text on main background must have exceptional contrast',
      );

      // Primary Text on Secondary Surface
      final primaryOnSurface = calculateContrastRatio(
        AtriumColors.primaryText,
        AtriumColors.secondarySurface,
      );
      expect(
        primaryOnSurface,
        greaterThan(12.0),
        reason: 'Primary text on soft white surface must exceed AAA standard',
      );

      // Secondary Text on Main Background
      final secondaryOnBg = calculateContrastRatio(
        AtriumColors.secondaryText,
        AtriumColors.mainBackground,
      );
      // AA requires >= 4.5
      expect(
        secondaryOnBg,
        greaterThan(4.5),
        reason: 'Secondary text on main background must satisfy WCAG AA',
      );

      // Premium Accent on Main Background
      final premiumOnBg = calculateContrastRatio(
        AtriumColors.premiumAccent,
        AtriumColors.mainBackground,
      );
      expect(
        premiumOnBg,
        greaterThan(7.0),
        reason: 'Premium accent on main background must satisfy WCAG AAA',
      );

      // White text on Interactive Accent buttons
      final whiteOnInteractive = calculateContrastRatio(
        Colors.white,
        AtriumColors.interactiveAccent,
      );
      expect(
        whiteOnInteractive,
        greaterThan(3.0),
        reason: 'White text on buttons must meet large/bold contrast guidelines',
      );
    });

    test('Atrium Theme & Decoration Constants Integrity', () {
      final decor = AtriumTheme.cardDecoration();
      expect(decor.color, AtriumColors.secondarySurface);
      expect((decor.border as Border).top.color, AtriumColors.borders);

      expect(AtriumTheme.buttonGradient.colors.first, AtriumColors.interactiveAccent);
      expect(AtriumTheme.buttonGradient.colors.last, AtriumColors.premiumAccent);
    });
  });
}
