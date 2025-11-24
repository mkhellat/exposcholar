// App Theme component
//    Copyright (C) 2025 ExpoScholar contributors
//
//    This program is free software; you can redistribute it and/or
//    modify it under the terms of the GNU General Public License as
//    published by the Free Software Foundation; either version 3, or
//    (at your option) any later version.
//
//    This program is distributed in the hope that it will be useful,
//    but WITHOUT ANY WARRANTY; without even the implied warranty of
//    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
//    General Public License for more details.
//
//    You should have received a copy of the GNU General Public License
//    along with this program; if not, write to the Free Software
//    Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//    02111-1307, USA.
//
//    See also https://www.gnu.org/licenses/gpl.html
//
//    IMPORTANT: This software includes additional non-commercial use
//    restrictions. See the LICENSE file for complete terms.

import 'package:flutter/material.dart';

/// Professional theme configuration for the ExpoScholar application.
///
/// This theme provides a comprehensive design system with:
/// - Professional color palette optimized for exhibitions
/// - Typography system with proper hierarchy
/// - Consistent spacing and border radius values
/// - Professional shadows and gradients
/// - Light and dark theme support
/// - Animation configurations
/// - Widget extensions for common patterns
class AppTheme {
  // Professional Color Palette
  /// Deep Professional Blue - Primary brand color
  static const Color primaryBlue = Color(0xFF1E3A8A);
  /// Professional Teal - Secondary brand color
  static const Color secondaryTeal = Color(0xFF0D9488);
  /// Exhibition Gold - Accent color for highlights
  static const Color accentGold = Color(0xFFF59E0B);
  /// Success Green - For positive actions and states
  static const Color successGreen = Color(0xFF10B981);
  /// Warning Orange - For caution and attention
  static const Color warningOrange = Color(0xFFF59E0B);
  /// Error Red - For errors and destructive actions
  static const Color errorRed = Color(0xFFEF4444);

  // Neutral Colors
  /// Light Background - Main background color for light theme
  static const Color backgroundLight = Color(0xFFF8FAFC);
  /// Dark Background - Main background color for dark theme
  static const Color backgroundDark = Color(0xFF0F172A);
  /// Light Surface - Surface color for light theme
  static const Color surfaceLight = Color(0xFFFFFFFF);
  /// Dark Surface - Surface color for dark theme
  static const Color surfaceDark = Color(0xFF1E293B);

  // Text Colors
  /// Primary Text - Main text color
  static const Color textPrimary = Color(0xFF1E293B);
  /// Secondary Text - Secondary text color
  static const Color textSecondary = Color(0xFF64748B);
  /// Tertiary Text - Tertiary text color
  static const Color textTertiary = Color(0xFF94A3B8);
  /// Inverse Text - Text color for dark backgrounds
  static const Color textInverse = Color(0xFFFFFFFF);

  // Professional Typography
  /// Font family used throughout the application
  static const String fontFamily = 'Inter'; // You can add custom fonts later

  // Text Styles
  /// Display large text style for major headings
  static const TextStyle displayLarge = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.bold,
    color: textPrimary,
    letterSpacing: -0.5,
  );

  /// Display medium text style for section headings
  static const TextStyle displayMedium = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: textPrimary,
    letterSpacing: -0.5,
  );

  /// Headline large text style for page titles
  static const TextStyle headlineLarge = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: textPrimary,
    letterSpacing: -0.25,
  );

  /// Headline medium text style for subsection titles
  static const TextStyle headlineMedium = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: textPrimary,
  );

  /// Title large text style for card titles
  static const TextStyle titleLarge = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: textPrimary,
  );

  /// Title medium text style for list item titles
  static const TextStyle titleMedium = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: textPrimary,
  );

  /// Body large text style for main content
  static const TextStyle bodyLarge = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: textPrimary,
    height: 1.5,
  );

  /// Body medium text style for secondary content
  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: textPrimary,
    height: 1.4,
  );

  /// Body small text style for captions and metadata
  static const TextStyle bodySmall = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: textSecondary,
    height: 1.3,
  );

  /// Label large text style for buttons and labels
  static const TextStyle labelLarge = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: textPrimary,
  );

  /// Label medium text style for small buttons and labels
  static const TextStyle labelMedium = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: textSecondary,
  );

  /// Label small text style for tiny labels and badges
  static const TextStyle labelSmall = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w500,
    color: textTertiary,
  );

  // Professional Gradients
  /// Primary gradient using brand colors
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryBlue, secondaryTeal],
  );

  /// Accent gradient using gold colors
  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accentGold, Color(0xFFD97706)],
  );

  /// Surface gradient for subtle backgrounds
  static const LinearGradient surfaceGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [surfaceLight, Color(0xFFF1F5F9)],
  );

  // Professional Shadows
  /// Card shadow for subtle elevation
  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.08),
      blurRadius: 20,
      offset: const Offset(0, 4),
    ),
  ];

  /// Elevated shadow for prominent elements
  static List<BoxShadow> get elevatedShadow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.12),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];

  /// Floating shadow for modal elements
  static List<BoxShadow> get floatingShadow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.16),
      blurRadius: 32,
      offset: const Offset(0, 12),
    ),
  ];

  // Professional Border Radius
  /// Small border radius for compact elements
  static const double radiusSmall = 8;
  /// Medium border radius for standard elements
  static const double radiusMedium = 12;
  /// Large border radius for prominent elements
  static const double radiusLarge = 16;
  /// Extra large border radius for special elements
  static const double radiusXLarge = 20;
  /// Double extra large border radius for unique elements
  static const double radiusXXLarge = 24;

  // Professional Spacing
  /// Extra small spacing
  static const double spacingXS = 4;
  /// Small spacing
  static const double spacingS = 8;
  /// Medium spacing
  static const double spacingM = 12;
  /// Large spacing
  static const double spacingL = 16;
  /// Extra large spacing
  static const double spacingXL = 20;
  /// Double extra large spacing
  static const double spacingXXL = 24;
  /// Triple extra large spacing
  static const double spacingXXXL = 32;

  // Professional Animation Durations
  /// Fast animation duration
  static const Duration animationFast = Duration(milliseconds: 200);
  /// Medium animation duration
  static const Duration animationMedium = Duration(milliseconds: 300);
  /// Slow animation duration
  static const Duration animationSlow = Duration(milliseconds: 500);

  // Professional Animation Curves
  /// Standard animation curve
  static const Curve animationCurve = Curves.easeOutCubic;
  /// Bounce animation curve
  static const Curve animationCurveBounce = Curves.elasticOut;

  // Light Theme
  /// Returns the light theme configuration
  // ignore: prefer_expression_function_bodies
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      brightness: Brightness.light,

      // Color Scheme
      colorScheme: const ColorScheme.light(
        primary: primaryBlue,
        secondary: secondaryTeal,
        tertiary: accentGold,
        surface: surfaceLight,
        error: errorRed,
        onPrimary: textInverse,
        onSecondary: textInverse,
        onTertiary: textInverse,
        onSurface: textPrimary,
        onError: textInverse,
      ),

      // App Bar Theme
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryBlue,
        foregroundColor: textInverse,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textInverse,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: textInverse),
      ),

      // Card Theme
      cardTheme: CardThemeData(
        color: surfaceLight,
        elevation: 0,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
        ),
      ),

      // Elevated Button Theme
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryBlue,
          foregroundColor: textInverse,
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(
            horizontal: spacingXL,
            vertical: spacingL,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
          textStyle: labelLarge,
        ),
      ),

      // Text Button Theme
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryBlue,
          padding: const EdgeInsets.symmetric(
            horizontal: spacingL,
            vertical: spacingM,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSmall),
          ),
          textStyle: labelLarge,
        ),
      ),

      // Outlined Button Theme
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryBlue,
          side: const BorderSide(color: primaryBlue, width: 1.5),
          padding: const EdgeInsets.symmetric(
            horizontal: spacingXL,
            vertical: spacingL,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
          textStyle: labelLarge,
        ),
      ),

      // Floating Action Button Theme
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: accentGold,
        foregroundColor: textInverse,
        elevation: 8,
        shape: CircleBorder(),
      ),

      // Input Decoration Theme
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: primaryBlue, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: errorRed),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: spacingL,
          vertical: spacingL,
        ),
        labelStyle: bodyMedium,
        hintStyle: bodyMedium.copyWith(color: textTertiary),
      ),

      // Bottom Navigation Bar Theme
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: surfaceLight,
        selectedItemColor: primaryBlue,
        unselectedItemColor: textTertiary,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),

      // Chip Theme
      chipTheme: ChipThemeData(
        backgroundColor: surfaceLight,
        selectedColor: primaryBlue.withValues(alpha: 0.1),
        labelStyle: labelMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
        ),
        side: BorderSide(color: Colors.grey.shade300),
      ),

      // Divider Theme
      dividerTheme: DividerThemeData(
        color: Colors.grey.shade200,
        thickness: 1,
        space: 1,
      ),

      // Icon Theme
      iconTheme: const IconThemeData(color: textSecondary, size: 24),

      // Text Theme
      textTheme: const TextTheme(
        displayLarge: displayLarge,
        displayMedium: displayMedium,
        headlineLarge: headlineLarge,
        headlineMedium: headlineMedium,
        titleLarge: titleLarge,
        titleMedium: titleMedium,
        bodyLarge: bodyLarge,
        bodyMedium: bodyMedium,
        bodySmall: bodySmall,
        labelLarge: labelLarge,
        labelMedium: labelMedium,
        labelSmall: labelSmall,
      ),
    );
  }

  // Dark Theme (for future use)
  /// Returns the dark theme configuration
  // ignore: prefer_expression_function_bodies
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      brightness: Brightness.dark,

      colorScheme: const ColorScheme.dark(
        primary: primaryBlue,
        secondary: secondaryTeal,
        tertiary: accentGold,
        surface: surfaceDark,
        error: errorRed,
        onPrimary: textInverse,
        onSecondary: textInverse,
        onTertiary: textInverse,
        onSurface: textInverse,
        onError: textInverse,
      ),

      // App Bar Theme
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryBlue,
        foregroundColor: textInverse,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textInverse,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: textInverse),
      ),

      // Card Theme
      cardTheme: CardThemeData(
        color: surfaceDark,
        elevation: 0,
        shadowColor: Colors.black.withValues(alpha: 0.2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
        ),
      ),

      // Elevated Button Theme
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: secondaryTeal,
          foregroundColor: textInverse,
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(
            horizontal: spacingXL,
            vertical: spacingL,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
          textStyle: labelLarge.copyWith(color: textInverse),
        ),
      ),

      // Text Button Theme
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: secondaryTeal,
          padding: const EdgeInsets.symmetric(
            horizontal: spacingL,
            vertical: spacingM,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSmall),
          ),
          textStyle: labelLarge.copyWith(color: secondaryTeal),
        ),
      ),

      // Outlined Button Theme
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: secondaryTeal,
          side: const BorderSide(color: secondaryTeal, width: 1.5),
          padding: const EdgeInsets.symmetric(
            horizontal: spacingXL,
            vertical: spacingL,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
          textStyle: labelLarge.copyWith(color: secondaryTeal),
        ),
      ),

      // Floating Action Button Theme
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: secondaryTeal,
        foregroundColor: textInverse,
        elevation: 4,
        shape: CircleBorder(),
      ),

      // Input Decoration Theme
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: Colors.grey),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: Colors.grey),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: secondaryTeal, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: errorRed),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: spacingL,
          vertical: spacingL,
        ),
        labelStyle: bodyMedium.copyWith(color: textInverse),
        hintStyle: bodyMedium.copyWith(color: Colors.grey),
      ),

      // Bottom Navigation Bar Theme
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: surfaceDark,
        selectedItemColor: secondaryTeal,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),

      // Chip Theme
      chipTheme: ChipThemeData(
        backgroundColor: surfaceDark,
        selectedColor: secondaryTeal.withValues(alpha: 0.2),
        labelStyle: labelMedium.copyWith(color: textInverse),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
        ),
        side: const BorderSide(color: Colors.grey),
      ),

      // Divider Theme
      dividerTheme: const DividerThemeData(
        color: Colors.grey,
        thickness: 1,
        space: 1,
      ),

      // Icon Theme
      iconTheme: const IconThemeData(color: Colors.grey, size: 24),

      // Text Theme
      textTheme: TextTheme(
        displayLarge: displayLarge.copyWith(color: textInverse),
        displayMedium: displayMedium.copyWith(color: textInverse),
        headlineLarge: headlineLarge.copyWith(color: textInverse),
        headlineMedium: headlineMedium.copyWith(color: textInverse),
        titleLarge: titleLarge.copyWith(color: textInverse),
        titleMedium: titleMedium.copyWith(color: textInverse),
        bodyLarge: bodyLarge.copyWith(color: textInverse),
        bodyMedium: bodyMedium.copyWith(color: textInverse),
        bodySmall: bodySmall.copyWith(color: Colors.grey),
        labelLarge: labelLarge.copyWith(color: textInverse),
        labelMedium: labelMedium.copyWith(color: Colors.grey),
        labelSmall: labelSmall.copyWith(color: Colors.grey),
      ),
    );
  }
}

/// Professional Animation Extensions for AnimationController
extension AnimationExtensions on AnimationController {
  /// Fades in the animation
  // ignore: prefer_expression_function_bodies
  void fadeIn() {
    forward();
  }

  /// Fades out the animation
  // ignore: prefer_expression_function_bodies
  void fadeOut() {
    reverse();
  }
}

/// Professional Widget Extensions for common styling patterns
extension WidgetExtensions on Widget {
  /// Wraps widget with card styling
  Widget withCard({
    final EdgeInsets? padding,
    final List<BoxShadow>? shadow,
  }) =>
      Container(
        padding: padding ?? const EdgeInsets.all(AppTheme.spacingL),
        decoration: BoxDecoration(
          color: AppTheme.surfaceLight,
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
          boxShadow: shadow ?? AppTheme.cardShadow,
        ),
        child: this,
      );

  /// Wraps widget with gradient background
  Widget withGradient({
    required final Gradient gradient,
    final EdgeInsets? padding,
  }) =>
      Container(
        padding: padding ?? const EdgeInsets.all(AppTheme.spacingL),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        ),
        child: this,
      );
}
