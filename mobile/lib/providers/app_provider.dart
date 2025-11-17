import 'package:flutter/material.dart';

/// Provider for managing global app state including navigation and theme.
class AppProvider extends ChangeNotifier {
  int _currentIndex = 0;
  bool _isDarkMode = false;

  /// Current navigation index.
  int get currentIndex => _currentIndex;
  
  /// Whether dark mode is enabled.
  bool get isDarkMode => _isDarkMode;

  /// Sets the current navigation index.
  void setCurrentIndex(final int index) {
    _currentIndex = index;
    notifyListeners();
  }

  /// Toggles between light and dark mode.
  void toggleDarkMode() {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
  }
}
