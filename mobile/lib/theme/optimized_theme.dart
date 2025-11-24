// Optimized Theme component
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

/// A performance-optimized theme for the ExpoScholar application.
///
/// This theme provides simplified styling options that prioritize performance
/// over visual complexity. It includes:
/// - Basic color scheme with primary and secondary colors
/// - Simple shadows that don't cause performance issues
/// - Responsive padding and font sizing utilities
/// - Optimized button and card themes
class OptimizedTheme {
  /// Primary color used throughout the application.
  static const Color primaryColor = Color(0xFF1E3A8A);

  /// Secondary color used for accents and highlights.
  static const Color secondaryColor = Color(0xFF0D9488);

  /// Basic shadow that won't cause performance issues.
  static const BoxShadow simpleShadow = BoxShadow(
    color: Colors.black12,
    offset: Offset(0, 2),
    blurRadius: 4,
  );

  /// Returns a performance-optimized theme configuration.
  ///
  /// This theme uses simplified styling to ensure good performance on
  /// lower-end devices while maintaining a clean, professional appearance.
  static ThemeData get theme => ThemeData(
    primaryColor: primaryColor,
    colorScheme: const ColorScheme.light(
      primary: primaryColor,
      secondary: secondaryColor,
    ),
    appBarTheme: const AppBarTheme(backgroundColor: primaryColor, elevation: 2),
    cardTheme: CardThemeData(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    // Simplified button theme
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    ),
    // Ensure text is always contained within bounds
    textTheme:
        const TextTheme(
          headlineLarge: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          headlineMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          bodyLarge: TextStyle(fontSize: 16),
          bodyMedium: TextStyle(fontSize: 14),
        ).apply(
          fontFamily: 'Roboto', // Using system font instead of custom font
        ),
  );

  /// Simple container decoration without gradient for better performance.
  static BoxDecoration get containerDecoration => BoxDecoration(
    color: primaryColor,
    borderRadius: BorderRadius.circular(8),
  );

  /// Calculates responsive padding based on screen width.
  ///
  /// Returns padding that scales with screen size while maintaining
  /// reasonable minimum and maximum values for usability.
  static EdgeInsets getResponsivePadding(final BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final basePadding = width * 0.04; // 4% of screen width
    return EdgeInsets.all(basePadding.clamp(8, 20));
  }

  /// Calculates responsive font size based on screen width.
  ///
  /// Scales the base font size according to screen dimensions while
  /// maintaining readability limits.
  static double getResponsiveFontSize(
    final BuildContext context,
    final double baseSize,
  ) {
    final width = MediaQuery.of(context).size.width;
    final scaleFactor = width / 400; // Base width reference
    return (baseSize * scaleFactor).clamp(baseSize * 0.8, baseSize * 1.2);
  }
}
