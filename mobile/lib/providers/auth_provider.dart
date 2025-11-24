// State provider: Auth Provider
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

import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../utils/jwt_decoder.dart';
import 'server_config_provider.dart';

/// Provider for managing user authentication state and operations.
class AuthProvider extends ChangeNotifier {
  /// Creates an AuthProvider with server configuration support.
  AuthProvider();
  
  /// Threshold in minutes for warning about token expiration
  static const int tokenExpirationWarningMinutes = 30;

  String? _accessToken;
  String? _refreshToken;
  String? _lastError;
  bool _isLoading = false;
  ServerConfigProvider? _serverConfig;

  /// Current access token for API requests.
  String? get accessToken => _accessToken;
  
  /// Current refresh token for token renewal.
  String? get refreshToken => _refreshToken;
  
  /// Last authentication error message.
  String? get lastError => _lastError;
  
  /// Whether an authentication operation is in progress.
  bool get isLoading => _isLoading;
  
  /// Whether the user is currently authenticated.
  bool get isAuthenticated => _accessToken != null;
  
  /// Gets the expiration time of the current access token.
  /// Returns null if not authenticated or token is invalid.
  DateTime? get tokenExpiration {
    if (_accessToken == null) return null;
    return getTokenExpiration(_accessToken!);
  }
  
  /// Calculates the time remaining until the access token expires.
  /// Returns null if not authenticated or token is invalid.
  /// Returns Duration.zero if token is already expired.
  Duration? get timeRemaining {
    if (_accessToken == null) return null;
    
    try {
      final remaining = getTokenTimeRemaining(_accessToken!);
      return remaining;
    } catch (e) {
      return null;
    }
  }
  
  /// Checks if the current token will expire soon 
  /// (within configured threshold).
  /// Returns false if not authenticated or token is invalid.
  bool get tokenWillExpireSoon {
    if (_accessToken == null) return false;
    return isTokenExpiringSoon(
      _accessToken!,
      minutes: tokenExpirationWarningMinutes,
    );
  }
  
  /// Checks if the current token is expired or will expire soon.
  /// Useful for determining if user should be warned or prompted to refresh.
  bool get shouldWarnAboutTokenExpiration {
    final remaining = timeRemaining;
    if (remaining == null) return false;
    // Warn if less than configured threshold minutes remaining
    return remaining.inMinutes < tokenExpirationWarningMinutes;
  }

  /// Returns the base URL for authentication endpoints.
  /// Uses server configuration when available, otherwise falls back to 
  /// platform defaults.
  String get baseAuthUrl => _serverConfig?.baseUrl ?? _getDefaultBaseUrl();
  
  /// Returns the default base URL based on platform
  String _getDefaultBaseUrl() {
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:8000/api/v1'; // Android emulator
    } else if (Platform.isIOS) {
      return 'http://localhost:8000/api/v1'; // iOS simulator
    }
    return 'https://yourdomain.com/api/v1'; // Production fallback
  }
  
  /// Attaches the server configuration provider
  void attachServerConfig(final ServerConfigProvider serverConfig) {
    _serverConfig = serverConfig;
    // Listen to server config changes to update auth URLs
    _serverConfig!.addListener(notifyListeners);
  }
  
  /// Attempts to log in with the provided credentials.
  Future<bool> login({
    required final String email,
    required final String password,
  }) async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();

    try {
      final uri = Uri.parse('$baseAuthUrl/token/');
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': email, 'password': password}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        _accessToken = data['access'] as String?;
        _refreshToken = data['refresh'] as String?;
        
        // Note: Token decode debug removed for production readiness
        
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _lastError = 'Invalid credentials';
      }
    } catch (e) {
      _lastError = e.toString();
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  /// Refreshes the access token using the current refresh token.
  ///
  /// Returns true if the refresh was successful, false otherwise.
  /// Updates the access token if successful.
  Future<bool> refresh() async {
    if (_refreshToken == null) return false;
    _isLoading = true;
    _lastError = null;
    notifyListeners();

    try {
      final uri = Uri.parse('$baseAuthUrl/token/refresh/');
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'refresh': _refreshToken}),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        _accessToken = data['access'] as String?;
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _lastError = 'Session expired';
      }
    } catch (e) {
      _lastError = e.toString();
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  /// Logs out the current user by clearing all authentication tokens.
  ///
  /// This method clears both access and refresh tokens and notifies
  /// listeners of the state change.
  void logout() {
    _accessToken = null;
    _refreshToken = null;
    notifyListeners();
  }
}
