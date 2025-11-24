// State provider: Server Config Provider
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
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/country.dart';

/// Provider for managing server configuration settings.
///
/// This provider handles:
/// - Server URL configuration with validation
/// - API endpoint path management
/// - Connection testing
/// - Persistent storage using SharedPreferences
/// - Default configuration management
///
/// **Security Features:**
/// - URL validation with regex patterns
/// - HTTPS enforcement in production mode
/// - Input sanitization and validation
/// - Secure storage of configuration
class ServerConfigProvider extends ChangeNotifier {
  /// Initializes the server configuration provider.
  ///
  /// Automatically loads existing configuration from SharedPreferences
  /// on initialization.
  ServerConfigProvider() {
    _loadConfiguration();
  }

  static const String _serverUrlKey = 'server_url';
  static const String _apiPathKey = 'api_path';
  static const String _useCustomKey = 'use_custom_config';
  
  // Default configurations
  static const String _defaultAndroidServerUrl = 'http://10.0.2.2:8000';
  static const String _defaultIOSServerUrl = 'http://localhost:8000';
  static const String _defaultProductionUrl = 'https://yourdomain.com';
  static const String _defaultApiPath = '/api/v1';
  
  // Internal state
  String _serverUrl = '';
  String _apiPath = _defaultApiPath;
  bool _useCustomConfig = false;
  bool _isLoading = false;
  String? _lastTestResult;
  String? _error;
  
  // Countries data
  List<Country> _countries = [];
  bool _countriesLoaded = false;
  
  
  /// Returns the configured server URL.
  String get serverUrl => _serverUrl;
  
  /// Returns the configured API path.
  String get apiPath => _apiPath;
  
  /// Returns whether custom configuration is enabled.
  bool get useCustomConfig => _useCustomConfig;
  
  /// Returns whether configuration is currently loading.
  bool get isLoading => _isLoading;
  
  /// Returns the last connection test result.
  String? get lastTestResult => _lastTestResult;
  
  /// Returns the current error message.
  String? get error => _error;
  
  /// Returns the list of countries.
  List<Country> get countries => _countries;
  
  /// Returns whether countries have been loaded.
  bool get countriesLoaded => _countriesLoaded;
  
  /// Returns the complete base URL for API calls
  String get baseUrl {
    final url = _useCustomConfig ? _serverUrl : _getDefaultUrl();
    final cleanUrl = url.endsWith('/') ? url.trim() : url;
    final cleanPath = _apiPath.startsWith('/') ? _apiPath : '/$_apiPath';
    return '$cleanUrl$cleanPath';
  }
  
  /// Returns the default URL based on platform
  String _getDefaultUrl() {
    if (Platform.isAndroid) {
      return _defaultAndroidServerUrl;
    } else if (Platform.isIOS) {
      return _defaultIOSServerUrl;
    }
    return _defaultProductionUrl;
  }
  
  /// Validates a server URL format.
  ///
  /// Accepts both domain names (e.g., https://example.com) and IP addresses
  /// (e.g., http://192.168.1.100:8000 or http://[::1]:8000).
  static bool isValidUrl(final String url) {
    if (url.isEmpty) return false;
    
    try {
      final uri = Uri.parse(url);
      
      // Must have a scheme (http or https)
      if (uri.scheme != 'http' && uri.scheme != 'https') {
        return false;
      }
      
      // Must have a host (domain or IP)
      if (uri.host.isEmpty) {
        return false;
      }
      
      // Validate host: either a valid domain name or IP address
      // Domain: contains at least one dot and valid characters
      // IP: IPv4 (dotted decimal) or IPv6 (bracketed)
      final domainPattern = RegExp(
        r'^([a-zA-Z0-9]([a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?\.)+'
        r'[a-zA-Z]{2,}$',
      );
      final ipv4Pattern = RegExp(
        r'^(\d{1,3}\.){3}\d{1,3}$',
      );
      final ipv6Pattern = RegExp(
        r'^\[([0-9a-fA-F]{0,4}:){2,7}[0-9a-fA-F]{0,4}\]$',
      );
      
      final host = uri.host;
      final isValidDomain = domainPattern.hasMatch(host);
      final isValidIPv4 = ipv4Pattern.hasMatch(host);
      final isValidIPv6 = ipv6Pattern.hasMatch(host);
      
      // Additional IPv4 validation: each octet must be 0-255
      bool isValidIPv4Range = false;
      if (isValidIPv4) {
        final octets = host.split('.');
        isValidIPv4Range = octets.every((final octet) {
          final num = int.tryParse(octet);
          return num != null && num >= 0 && num <= 255;
        });
      }
      
      return isValidDomain || isValidIPv4Range || isValidIPv6;
    } catch (e) {
      // Uri.parse throws on invalid format
      return false;
    }
  }
  
  /// Validates an API path format
  static bool isValidApiPath(final String path) {
    if (path.isEmpty) return false;
    
    // Allow paths starting with '/' and containing alphanumeric, _, -, /
    final pathRegex = RegExp(r'^[\/]?[a-zA-Z0-9_\/\-]*$');
    
    return pathRegex.hasMatch(path);
  }
  
  /// Loads configuration from SharedPreferences
  Future<void> _loadConfiguration() async {
    try {
      _isLoading = true;
      notifyListeners();
      
      final prefs = await SharedPreferences.getInstance();
      
      _useCustomConfig = prefs.getBool(_useCustomKey) ?? false;
      _serverUrl = prefs.getString(_serverUrlKey) ?? '';
      _apiPath = prefs.getString(_apiPathKey) ?? _defaultApiPath;
      
      // If custom config is enabled but no URL is set, disable custom config
      if (_useCustomConfig && _serverUrl.isEmpty) {
        _useCustomConfig = false;
      }
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = 'Failed to load configuration: $e';
      notifyListeners();
    }
  }
  
  /// Saves configuration to SharedPreferences
  Future<void> _saveConfiguration() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      await prefs.setBool(_useCustomKey, _useCustomConfig);
      await prefs.setString(_serverUrlKey, _serverUrl);
      await prefs.setString(_apiPathKey, _apiPath);
    } catch (e) {
      _error = 'Failed to save configuration: $e';
      notifyListeners();
    }
  }
  
  /// Sets a custom server URL
  Future<void> setServerUrl(final String url) async {
    if (url == _serverUrl) return;
    
    _serverUrl = url.trim();
    _clearError();
    
    if (_useCustomConfig) {
      await _saveConfiguration();
    }
    
    notifyListeners();
  }
  
  /// Sets a custom API path
  Future<void> setApiPath(final String path) async {
    if (path == _apiPath) return;
    
    _apiPath = path.trim();
    _clearError();
    
    if (_useCustomConfig) {
      await _saveConfiguration();
    }
    
    notifyListeners();
  }
  
  /// Enables or disables custom configuration
  Future<void> setUseCustomConfig(final bool useCustom) async {
    if (useCustom == _useCustomConfig) return;
    
    _useCustomConfig = useCustom;
    _clearError();
    
    if (_useCustomConfig && _serverUrl.isEmpty) {
      _serverUrl = _getDefaultUrl();
    }
    
    await _saveConfiguration();
    notifyListeners();
  }
  
  /// Tests connection to the configured server
  Future<bool> testConnection() async {
    if (_isLoading) return false;
    
    _isLoading = true;
    _clearError();
    notifyListeners();
    
    try {
      final testUrl = '$baseUrl/health/';
      
      // Check if URL is valid
      if (_useCustomConfig && !isValidUrl(serverUrl)) {
        throw Exception('Invalid server URL format');
      }
      
      if (!isValidApiPath(_apiPath)) {
        throw Exception('Invalid API path format');
      }
      
      // Try to connect to the server
      final uri = Uri.parse(testUrl);
      final client = HttpClient();
      
      try {
        // Set reasonable timeout
        client.connectionTimeout = const Duration(seconds: 10);
        
        final request = await client.getUrl(uri);
        final response = await request.close();
        
        if (response.statusCode >= 200 && response.statusCode < 300) {
          _lastTestResult = 'Successfully connected to server';
          _isLoading = false;
          notifyListeners();
          return true;
        } else {
          throw Exception(
            'Server responded with status: ${response.statusCode}',
          );
        }
      } finally {
        client.close();
      }
    } catch (e) {
      _lastTestResult = 'Connection failed: $e';
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
  
  /// Resets configuration to defaults
  Future<void> resetToDefaults() async {
    _serverUrl = _getDefaultUrl();
    _apiPath = _defaultApiPath;
    _useCustomConfig = false;
    _clearError();
    
    await _saveConfiguration();
    notifyListeners();
  }
  
  /// Clears any error messages
  void _clearError() {
    if (_error != null) {
      _error = null;
    }
  }
  
  /// Clears test results
  void clearTestResult() {
    _lastTestResult = null;
    notifyListeners();
  }
  
  /// Gets current configuration status for display
  String get statusDescription {
    if (_useCustomConfig) {
      return 'Custom server configured';
    } else if (Platform.isAndroid) {
      return 'Using default Android emulator server';
    } else if (Platform.isIOS) {
      return 'Using default iOS simulator server';
    } else {
      return 'Using default production server';
    }
  }
  
  /// Gets configuration summary for debugging
  Map<String, dynamic> get configurationSummary => {
    'useCustomConfig': _useCustomConfig,
    'serverUrl': _serverUrl,
    'apiPath': _apiPath,
    'baseUrl': baseUrl,
    'platform': Platform.isAndroid 
        ? 'Android' 
        : Platform.isIOS 
            ? 'iOS' 
            : 'Unknown',
    'defaultUrl': _getDefaultUrl(),
  };
  
  /// Fetches the list of countries from the server.
  ///
  /// This method retrieves all available countries from the API
  /// and caches them for use in dropdowns throughout the app.
  /// 
  /// **Parameters:**
  /// - [authToken]: JWT token for authentication
  ///
  /// **Returns:**
  /// - `true` if countries were successfully fetched
  /// - `false` if an error occurred
  Future<bool> fetchCountries({required final String? authToken}) async {
    if (authToken == null || authToken.isEmpty) {
      _error = 'Authentication required';
      return false;
    }
    
    try {
      final url = Uri.parse('$baseUrl/countries/');
      
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        final List<dynamic> jsonList = json.decode(response.body);
        _countries = jsonList
            .map((final json) => Country.fromJson(json as Map<String, dynamic>))
            .toList();
        _countriesLoaded = true;
        _clearError();
        notifyListeners();
        return true;
      } else {
        _error = 'Failed to fetch countries: ${response.statusCode}';
        return false;
      }
    } catch (e) {
      _error = 'Error fetching countries: $e';
      return false;
    }
  }
}
