// State provider: App Provider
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
