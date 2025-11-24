// State provider: Sync Provider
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

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:http/http.dart' as http;
import 'package:wakelock_plus/wakelock_plus.dart';

import '../models/booth.dart';
import '../utils/database_helper.dart';
import '../utils/logger.dart';
import 'auth_provider.dart';
import 'server_config_provider.dart';

/// Progress callback for booth syncing
typedef ProgressCallback = void Function({
  required String operation,
  required double progress,
  required int bytesUploaded,
  required int totalBytes,
});

/// Provider for managing data synchronization between local database
/// and remote server.
///
/// This provider handles:
/// - Network connectivity monitoring
/// - Data synchronization for booths and items
/// - Authentication token management
/// - Sync status tracking
///
/// The provider maintains:
/// * Online/offline status ([_isOnline])
/// * Sync operation status ([_isSyncing])
/// * Pending sync counts ([_pendingBooths], [_pendingItems])
/// * Last sync timestamp ([_lastSyncTime])
///
/// The provider also handles:
/// * App lifecycle changes (background/foreground)
/// * Wake lock management (prevents automatic screen lock)
/// * Automatic sync cancellation on screen lock or app background
class SyncProvider extends ChangeNotifier with WidgetsBindingObserver {

  // 1. Constructor declaration
  /// Initializes the SyncProvider and starts connectivity monitoring.
  ///
  /// This constructor sets up the provider by initializing connectivity
  /// monitoring and checking for pending data to sync.
  /// Also registers as a lifecycle observer to handle app backgrounding.
  SyncProvider() {
    _initConnectivity();
    _checkPendingData();
    // Register lifecycle observer to detect screen lock/background
    WidgetsBinding.instance.addObserver(this);
    Logger.debug('🔔 [SYNC] Lifecycle observer registered');
  }
  
  /// Disposes the provider and cleans up resources.
  ///
  /// Unregisters lifecycle observer and releases wake lock if active.
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _releaseWakeLock();
    Logger.debug('🔔 [SYNC] Lifecycle observer unregistered');
    super.dispose();
  }

  // 2. Field declarations
  bool _isOnline = false;
  bool _isSyncing = false;
  bool _isPaused = false;
  bool _shouldCancel = false;
  String _syncStatus = 'Offline';
  int _pendingBooths = 0;
  int _pendingItems = 0;
  String? _error;
  DateTime? _lastSyncTime;
  AuthProvider? _auth;
  ServerConfigProvider? _serverConfig;
  String? _authToken;
  
  // Progress tracking
  final Stopwatch _progressStopwatch = Stopwatch();
  int _totalBoothsToSync = 0;
  int _completedBooths = 0;
  int _completedItems = 0;
  int _totalBytesUploaded = 0;
  int _totalSizeToUpload = 0; // Total size of all files to upload
  
  // File-level progress tracking
  String? _currentFileName;
  int _currentFileSize = 0;
  int _currentFileUploaded = 0;
  
  // Item sync tracking
  int _totalItemsToSync = 0;
  
  // Cancel token for aborting network requests
  CancelToken? _cancelToken;

  // 3. Getters
  /// Returns whether the device is currently online.
  bool get isOnline => _isOnline;
  
  /// Returns whether a sync operation is currently in progress.
  bool get isSyncing => _isSyncing;
  
  /// Returns whether sync is currently paused.
  bool get isPaused => _isPaused;
  
  /// Returns whether cancel was requested.
  bool get shouldCancel => _shouldCancel;
  
  /// Returns the current sync status message.
  String get syncStatus => _syncStatus;
  
  /// Returns elapsed time formatted as "M:SS".
  String get elapsedTime {
    // Always calculate based on stopwatch if it's running
    if (_progressStopwatch.isRunning || _isPaused) {
      final elapsed = _progressStopwatch.elapsed;
      final minutes = elapsed.inMinutes;
      final seconds = elapsed.inSeconds % 60;
      return '$minutes:${seconds.toString().padLeft(2, '0')}';
    }
    // Only return 0:00 if not running and not syncing
    if (!_isSyncing) return '0:00';
    // Default to stopwatch value
    final elapsed = _progressStopwatch.elapsed;
    final minutes = elapsed.inMinutes;
    final seconds = elapsed.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
  
  /// Returns estimated time to completion.
  /// 
  /// Calculates ETA based on bytes uploaded and current transfer speed.
  /// Falls back to booth-based calculation if total size is not yet known.
  String get estimatedTimeRemaining {
    if (_totalBoothsToSync == 0) return 'Done';
    
    if (!_isSyncing && !_isPaused) {
      return 'Calculating...';
    }
    
    // If we know the total size to upload, use byte-based ETA
    if (_totalSizeToUpload > 0 && _totalBytesUploaded > 0) {
      final elapsedSeconds = _progressStopwatch.elapsedMilliseconds / 1000;
      if (elapsedSeconds > 0) {
        // bytes per second
        final avgSpeed = _totalBytesUploaded / elapsedSeconds;
        final remainingBytes = _totalSizeToUpload - _totalBytesUploaded;
        final remainingSeconds = (remainingBytes / avgSpeed).round();
        
        if (remainingSeconds <= 0) return 'Done';
        
        final minutes = remainingSeconds ~/ 60;
        final seconds = remainingSeconds % 60;
        return minutes > 0 ? '~${minutes}m ${seconds}s' : '~${seconds}s';
      }
    }
    
    // Fall back to booth-based calculation
    if (_completedBooths > 0) {
      final elapsed = _progressStopwatch.elapsed;
      final avgTimePerBooth = elapsed.inSeconds / _completedBooths;
      final remaining = (
        (_totalBoothsToSync - _completedBooths) * avgTimePerBooth
      ).round();
      
      if (remaining <= 0) return 'Done';
      
      final minutes = remaining ~/ 60;
      final seconds = remaining % 60;
      return minutes > 0 ? '${minutes}m ${seconds}s' : '${seconds}s';
    }
    
    // If no booths completed yet, estimate based on time elapsed and total
    if (_progressStopwatch.elapsedMilliseconds > 0 && _totalBoothsToSync > 0) {
      // Estimate 30 seconds per booth as a fallback
      const estimatedSecondsPerBooth = 30;
      final totalEstimatedSeconds = 
          _totalBoothsToSync * estimatedSecondsPerBooth;
      final elapsedSeconds = 
          _progressStopwatch.elapsedMilliseconds ~/ 1000;
      final remaining = (totalEstimatedSeconds - elapsedSeconds).clamp(0, 3600);
      
      if (remaining <= 0) return 'Almost done...';
      
      final minutes = remaining ~/ 60;
      final seconds = remaining % 60;
      return minutes > 0 ? '~${minutes}m' : '~${seconds}s';
    }
    
    return 'Calculating...';
  }
  
  /// Returns transfer speed in Mbps.
  String get transferSpeed {
    if (!_isSyncing && !_isPaused) return '0 Mbps';
    if (_progressStopwatch.elapsedMilliseconds == 0) return '0 Mbps';
    
    final elapsedSeconds = _progressStopwatch.elapsedMilliseconds / 1000;
    final bytesPerSecond = _totalBytesUploaded / elapsedSeconds;
    final mbps = bytesPerSecond * 8 / 1000000; // Convert to Mbps
    final speed = mbps.clamp(0.0, 1000.0);
    return '${speed.toStringAsFixed(2)} Mbps';
  }
  
  /// Returns total booths to sync (for progress calculation).
  int get totalBoothsToSync => _totalBoothsToSync;
  
  /// Returns number of booths completed.
  int get completedBooths => _completedBooths;
  
  /// Returns number of items completed.
  int get completedItems => _completedItems;
  
  /// Returns total items to sync.
  int get totalItemsToSync => _totalItemsToSync;
  
  /// Returns current file being uploaded.
  String? get currentFileName => _currentFileName;
  
  /// Returns size of current file in bytes.
  int get currentFileSize => _currentFileSize;
  
  /// Returns how many bytes of current file have been uploaded.
  int get currentFileUploaded => _currentFileUploaded;
  
  /// Returns overall progress from 0.0 to 1.0.
  /// 
  /// Calculates progress based on bytes uploaded out of total bytes to upload.
  /// Falls back to booth/item-based calculation if total size is not yet known.
  double get progressValue {
    // If we know the total size to upload, use byte-based progress
    if (_totalSizeToUpload > 0 && _isSyncing) {
      final progress = _totalBytesUploaded / _totalSizeToUpload;
      return progress.clamp(0.0, 1.0);
    }
    
    // ✅ FIX: If booths are done but items are syncing, show item progress
    if (_totalBoothsToSync > 0 && _completedBooths >= _totalBoothsToSync) {
      // All booths done, now syncing items
      if (_totalItemsToSync > 0 && _isSyncing) {
        // Mix: 90% for booths (done) + 10% for items progress
        final itemProgress = _completedItems / _totalItemsToSync;
        return (0.9 + (itemProgress * 0.1)).clamp(0.0, 1.0);
      }
      // All booths done, no items to sync
      if (_totalItemsToSync == 0 || _completedItems >= _totalItemsToSync) {
        return 1;
      }
    }
    
    // Fall back to booth-based progress
    if (_totalBoothsToSync == 0) {
      // If no booths to sync, check if we're syncing items
      if (_isSyncing && _totalItemsToSync > 0) {
        // Track progress based on items completed
        final itemProgress = _totalItemsToSync > 0
            ? _completedItems / _totalItemsToSync
            : 0.0;
        return itemProgress.clamp(0.0, 1.0);
      }
      return 0;
    }
    
    // Calculate progress based on completed booths out of total booths
    // Scale to 90% max (reserving 10% for items if any)
    final boothProgress = (_completedBooths / _totalBoothsToSync) * 0.9;
    return boothProgress.clamp(0, 1);
  }
  
  /// Returns the number of booths pending sync.
  int get pendingBooths => _pendingBooths;
  
  /// Returns the number of items pending sync.
  int get pendingItems => _pendingItems;
  
  /// Returns the current error message, if any.
  String? get error => _error;
  
  /// Returns the timestamp of the last successful sync.
  DateTime? get lastSyncTime => _lastSyncTime;
  
  /// Refresh sync status by checking pending data.
  Future<void> refreshSyncStatus() async {
    Logger.debug('🔄 [SYNC] Refreshing sync status...');
    await _checkPendingData();
    if (_isOnline && !_isSyncing) {
      await _updateSyncStatusBasedOnPending();
    }
  }

  // 4. Static members
  /// Returns the base URL for the Django backend API.
  ///
  /// Uses server configuration when available, otherwise falls back
  /// to platform-specific defaults.
  String get baseUrl => _serverConfig?.baseUrl ?? _getDefaultBaseUrl();
  
  /// Returns the default base URL based on platform
  String _getDefaultBaseUrl() {
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:8000/api/v1'; // Android emulator
    } else if (Platform.isIOS) {
      return 'http://localhost:8000/api/v1'; // iOS simulator
    }
    return 'https://yourdomain.com/api/v1'; // Production fallback
  }

  // 5. Setters
  
  /// Returns the current authentication token.
  ///
  /// **Security Considerations:**
  /// - This token provides access to protected API endpoints
  /// - Should only be accessed by trusted code within the app
  /// - Never log or expose this token in production
  /// - Token is automatically refreshed when expired
  ///
  /// **Usage:**
  /// - Used internally for API authentication
  /// - Can be used for debugging in development
  /// - Should not be stored persistently outside the app
  ///
  /// **Returns:** The current JWT token, or `null` if not authenticated.
  String? get authToken => _authToken;
  
  /// Sets the authentication token.
  ///
  /// **Security Considerations:**
  /// - Only set tokens from trusted sources (AuthProvider)
  /// - Invalidates previous token when setting new one
  /// - Automatically notifies listeners of token changes
  ///
  /// **Parameters:**
  /// - [token]: The JWT token to set, or `null` to clear authentication
  set authToken(final String? token) {
    _authToken = token;
    notifyListeners();
  }

  // 6. Instance methods

  /// Creates a Dio client configured for large file uploads.
  ///
  /// Configuration mimics curl's behavior:
  /// - Long timeouts (30+ minutes for large uploads)
  /// - Keep-alive connections
  /// - No forced timeout resets
  /// - Proper streaming progress tracking
  Dio _createDioClient() {
    final dio = Dio(BaseOptions(
      connectTimeout: const Duration(minutes: 30),
      receiveTimeout: const Duration(minutes: 30),
      sendTimeout: const Duration(minutes: 30),
      followRedirects: true,
      maxRedirects: 5,
      persistentConnection: true, // Keep-alive like curl
      headers: {
        'Authorization': 'Bearer $_authToken',
      },
    ),);

    // Add interceptors for logging and retry on connection reset
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (final options, final handler) {
        Logger.debug(
          '📤 Dio request: ${options.method} ${options.uri}',
        );
        Logger.debug('📤 Headers: ${options.headers}');
        Logger.debug('📤 Data type: ${options.data.runtimeType}');
        return handler.next(options);
      },
      onResponse: (final response, final handler) {
        Logger.debug(
          '📥 Dio response: ${response.statusCode} ${response.statusMessage}',
        );
        Logger.debug('📥 Response data type: ${response.data.runtimeType}');
        return handler.next(response);
      },
      onError: (final error, final handler) {
        Logger.error(
          '❌ Dio error: ${error.message}',
          error,
          error.stackTrace,
        );
        Logger.error('❌ Error type: ${error.type}');
        Logger.error('❌ Error data: ${error.response?.data}');
        Logger.error('❌ Status code: ${error.response?.statusCode}');
        if (error.type == DioExceptionType.connectionTimeout ||
            error.type == DioExceptionType.receiveTimeout ||
            (error.message?.contains('Connection reset by peer') ?? false)) {
          Logger.warning('🔄 Connection reset detected, will retry');
        }
        return handler.next(error);
      },
    ),);

    return dio;
  }

  /// Attaches server configuration provider to this SyncProvider.
  ///
  /// This method links the server configuration provider to enable
  /// dynamic server URL management during sync operations.
  void attachServerConfig(final ServerConfigProvider serverConfigProvider) {
    if (_serverConfig == serverConfigProvider) {
      Logger.debug(
        '🔄 [SYNC DEBUG] Server config already attached, skipping...',
        );
      return;
    }

    _serverConfig = serverConfigProvider;
    Logger.debug('🔄 [SYNC DEBUG] Server config provider attached');
    
    // Defer notification to avoid build phase conflicts
    SchedulerBinding.instance.addPostFrameCallback((final _) {
      notifyListeners();
    });
  }

  /// Attaches an AuthProvider to this SyncProvider.
  ///
  /// This method links the authentication provider to enable
  /// authenticated API requests during sync operations.
  void attachAuth(final AuthProvider authProvider) {
    // Prevent multiple attachments
    if (_auth == authProvider) {
      Logger.debug('🔄 [SYNC DEBUG] Auth already attached, skipping...');
      return;
    }

    _auth = authProvider;
    _authToken = authProvider.accessToken;
    Logger.debug(
      '🔄 [SYNC DEBUG] Auth provider attached, token available: '
      '${_authToken != null}',
    );

    // Listen to auth changes to update token
    authProvider.addListener(() {
      final newToken = authProvider.accessToken;
      if (_authToken != newToken) {
        _authToken = newToken;
        Logger.debug(
          '🔄 [SYNC DEBUG] Auth token updated: ${_authToken != null}',
        );
        
        // Update sync status when authentication changes
        if (_isOnline && !_isSyncing) {
          unawaited(_updateSyncStatusBasedOnPending());
        }
        
        notifyListeners();
      }
    });
  }

  void _initConnectivity() {
    // Check initial connectivity state
    Connectivity()
        .checkConnectivity()
        .then((final List<ConnectivityResult> results) {
      _isOnline = results.isNotEmpty && 
          !results.every((final r) => r == ConnectivityResult.none);
      Logger.debug('🌐 [SYNC DEBUG] Initial connectivity check: $_isOnline');
      if (_isOnline) {
        unawaited(_updateSyncStatusBasedOnPending());
      } else {
        _syncStatus = 'Offline';
      }
      notifyListeners();
    });

    // Listen to connectivity changes
    Connectivity().onConnectivityChanged.listen(
      (final List<ConnectivityResult> results) {
        _isOnline = results.isNotEmpty && 
            !results.every((final r) => r == ConnectivityResult.none);
        Logger.debug('🌐 [SYNC DEBUG] Connectivity changed: $_isOnline');
        if (_isOnline) {
          // Update status based on authentication and pending counts
          unawaited(_updateSyncStatusBasedOnPending());
        } else {
          _syncStatus = 'Offline';
        }
        notifyListeners();
      });
  }

  Future<void> _checkPendingData() async {
    Logger.debug('📊 [SYNC DEBUG] Checking pending data...');
    final unsyncedBooths = await DatabaseHelper.instance.getUnsyncedBooths();
    final unsyncedItems = await DatabaseHelper.instance.getUnsyncedItems();

    Logger.debug('📊 [SYNC DEBUG] Unsynced booths: ${unsyncedBooths.length}');
    Logger.debug('📊 [SYNC DEBUG] Unsynced items: ${unsyncedItems.length}');

    _pendingBooths = unsyncedBooths.length;
    _pendingItems = unsyncedItems.length;

    Logger.debug(
      '📊 [SYNC DEBUG] Updated pending counts - Booths: $_pendingBooths, '
      'Items: $_pendingItems',
    );
    
    // Update sync status based on pending counts if online and not syncing
    if (_isOnline && !_isSyncing) {
      await _updateSyncStatusBasedOnPending();
    }
    
    notifyListeners();
  }

  /// Update sync status based on current pending counts
  Future<void> _updateSyncStatusBasedOnPending() async {
    // Check if user is authenticated first
    if (_auth == null || !_auth!.isAuthenticated) {
      _syncStatus = 'Not signed in';
      return;
    }
    
    // Check if there are pending items/booths
    if (_pendingBooths == 0 && _pendingItems == 0) {
      if (_lastSyncTime != null) {
        final now = DateTime.now();
        final diff = now.difference(_lastSyncTime!);
        
        String timeStr;
        if (diff.inMinutes < 1) {
          timeStr = 'just now';
        } else if (diff.inMinutes < 60) {
          timeStr = '${diff.inMinutes}m ago';
        } else if (diff.inHours < 24) {
          timeStr = '${diff.inHours}h ago';
        } else {
          timeStr = '${diff.inDays}d ago';
        }
        
        _syncStatus = 'Synced on $timeStr';
      } else {
        _syncStatus = 'Synced';
      }
    } else {
      _syncStatus = '${_pendingBooths + _pendingItems} pending';
    }
  }

  /// Fixes database schema issues by recreating the database.
  ///
  /// This is a development helper method that recreates the database
  /// to resolve schema-related issues.
  Future<void> fixDatabaseSchema() async {
    Logger.debug('🔧 [SYNC DEBUG] Fixing database schema...');
    try {
      await DatabaseHelper.instance.recreateDatabase();
      Logger.debug('✅ [SYNC DEBUG] Database schema fixed successfully');
      _syncStatus = 'Database schema fixed';
      notifyListeners();
    } catch (e) {
      Logger.debug('❌ [SYNC DEBUG] Failed to fix database schema: $e');
      _syncStatus = 'Failed to fix database schema: $e';
      notifyListeners();
    }
  }

  /// Synchronizes all data with the remote server.
  ///
  /// This method performs a complete sync of booths and items,
  /// uploading local changes and downloading server updates.
  Future<void> syncData() async {
    Logger.debug('🚀 [SYNC DEBUG] ===== STARTING SYNC PROCESS =====');
    Logger.debug('🚀 [SYNC DEBUG] Online status: $_isOnline');
    Logger.debug('🚀 [SYNC DEBUG] Currently syncing: $_isSyncing');
    Logger.debug('🚀 [SYNC DEBUG] Auth token available: ${_authToken != null}');

    // Update token from auth provider before sync
    updateTokenFromAuth();
    Logger.debug(
      '🚀 [SYNC DEBUG] Auth token after update: ${_authToken != null}',
    );

    if (!_isOnline || _isSyncing) {
      Logger.debug('❌ [SYNC DEBUG] Cannot sync - offline or already syncing');
      return;
    }
    
    if (_auth == null || !_auth!.isAuthenticated) {
      Logger.debug('❌ [SYNC DEBUG] Cannot sync - user not authenticated');
      _syncStatus = 'Not signed in';
      notifyListeners();
      return;
    }

    _isSyncing = true;
    _syncStatus = 'Syncing...';
    _resetSyncFlags();
    
    // ✅ Acquire wake lock to prevent automatic screen lock
    await _acquireWakeLock();
    
    // Get total booths to sync for progress tracking
    final boothsNeedingSync = 
        await DatabaseHelper.instance.getBoothsNeedingSync();
    
    // Calculate total size to upload for accurate progress tracking
    Logger.debug('📊 [SYNC DEBUG] Calculating total upload size...');
    _totalSizeToUpload = await _calculateTotalUploadSize(boothsNeedingSync);
    Logger.debug(
      '📊 [SYNC DEBUG] Total size to upload: '
      '${_formatBytes(_totalSizeToUpload)}',
    );
    
    _startProgressTracking(boothsNeedingSync.length);
    
    notifyListeners();

    try {
      Logger.debug('🚀 [SYNC DEBUG] Starting booth sync...');
      // Sync booths first
      await _syncBooths();
      Logger.debug('✅ [SYNC DEBUG] Booth sync completed');

      Logger.debug('🚀 [SYNC DEBUG] Starting item sync...');
      // Check for cancel before item sync
      if (_shouldCancel) {
        Logger.debug('❌ [SYNC DEBUG] Sync cancelled before item sync');
        _syncStatus = 'Cancelled';
        await _releaseWakeLock(); // Release wake lock on cancellation
        return;
      }
      
      // Then sync items
      await _syncItems();
      Logger.debug('✅ [SYNC DEBUG] Item sync completed');
      
      // ✅ FIX: Ensure items are marked as completed
      if (_totalItemsToSync > 0) {
        _completedItems = _totalItemsToSync;
      }

      // Check pending data after sync to get accurate counts
      await _checkPendingData();
      
      // Only show success if there are truly no pending items
      if (_pendingBooths == 0 && _pendingItems == 0) {
        _lastSyncTime = DateTime.now();
        await _updateSyncStatusBasedOnPending();
      Logger.debug(
        '✅ [SYNC DEBUG] ===== SYNC PROCESS COMPLETED SUCCESSFULLY =====',
      );
      } else {
        _syncStatus = '${_pendingBooths + _pendingItems} pending';
        Logger.debug(
          '⚠️ [SYNC DEBUG] ===== SYNC COMPLETED WITH PENDING ITEMS =====',
        );
        Logger.debug(
          '⚠️ [SYNC DEBUG] Still pending - Booths: $_pendingBooths, '
          'Items: $_pendingItems',
        );
      }
    } catch (e) {
      _syncStatus = 'Sync failed: $e';
      Logger.debug('❌ [SYNC DEBUG] ===== SYNC PROCESS FAILED =====');
      Logger.debug('❌ [SYNC DEBUG] Error: $e');
    } finally {
      _isSyncing = false;
      _progressStopwatch.stop();
      _stopProgressTracking();
      _resetSyncFlags();
      // ✅ Always release wake lock in finally block
      await _releaseWakeLock();
      Logger.debug(
        '🚀 [SYNC DEBUG] Final pending counts - Booths: $_pendingBooths, '
        'Items: $_pendingItems',
      );
      notifyListeners();
    }
  }

  // Helper to convert dynamic map to string map and drop nulls
  Map<String, String> _toStringFields(final Map<String, dynamic> data) {
    final Map<String, String> result = {};
    data.forEach((final key, final value) {
      if (value != null) {
        result[key] = value.toString();
      }
    });
    return result;
  }

  /// Syncs a single booth with progress tracking.
  ///
  /// This method syncs one booth independently without affecting
  /// the global sync state.
  ///
  /// **Parameters:**
  /// - [booth]: The booth to sync
  /// - [progressCallback]: Optional callback for progress updates
  /// - [forceSync]: If true, always creates a new booth (for Force Sync button)
  ///
  /// **Returns:** The server ID of the synced booth, or null if failed
  Future<String?> syncSingleBooth(
    final Booth booth,
    final ProgressCallback? progressCallback, {
    final bool forceSync = false,
  }) async {
    Logger.debug('🏢 [SYNC] Starting single booth sync...');
    Logger.debug('🏢 [SYNC] Booth: ${booth.title}');
    Logger.debug('🏢 [SYNC] Force sync: $forceSync');

    // Update token from auth provider
    updateTokenFromAuth();

    if (_authToken == null) {
      throw Exception('Not authenticated');
    }

    try {
      String url;
      String method;

      if (forceSync || booth.serverId == null) {
        // Create new booth
        url = '$baseUrl/booths/';
        method = 'POST';
        progressCallback?.call(
          operation: 'Creating new booth...',
          progress: 0,
          bytesUploaded: 0,
          totalBytes: 0,
        );
      } else {
        // Update existing booth
        url = '$baseUrl/booths/${booth.serverId}/';
        method = 'PUT';
        progressCallback?.call(
          operation: 'Updating booth...',
          progress: 0,
          bytesUploaded: 0,
          totalBytes: 0,
        );
      }

      // Calculate total size
      int totalBytes = 0;
      if (forceSync || booth.serverId == null) {
        for (final imagePath in booth.imagePaths) {
          final file = File(imagePath);
          if (await file.exists()) {
            totalBytes += await file.length();
          }
        }
        for (final videoPath in booth.videoPaths) {
          final file = File(videoPath);
          if (await file.exists()) {
            totalBytes += await file.length();
          }
        }
      } else {
        for (final imagePath in booth.newImagePaths) {
          final file = File(imagePath);
          if (await file.exists()) {
            totalBytes += await file.length();
          }
        }
        for (final videoPath in booth.newVideoPaths) {
          final file = File(videoPath);
          if (await file.exists()) {
            totalBytes += await file.length();
          }
        }
      }

      progressCallback?.call(
        operation: 'Preparing upload...',
        progress: 0.1,
        bytesUploaded: 0,
        totalBytes: totalBytes,
      );

      // Create FormData for Dio (curl-like behavior)
      final formData = FormData();
      
      // Add booth data
      booth.toJson().forEach((final key, final value) {
        if (value != null) {
          formData.fields.add(MapEntry(key, value.toString()));
        }
      });

      progressCallback?.call(
        operation: 'Adding images...',
        progress: 0.2,
        bytesUploaded: 0,
        totalBytes: totalBytes,
      );

      // Add images
      if (forceSync || booth.serverId == null) {
        for (final imagePath in booth.imagePaths) {
          final file = File(imagePath);
          if (await file.exists()) {
            formData.files.add(
              MapEntry(
                'images',
                await MultipartFile.fromFile(imagePath),
              ),
            );
          }
        }
      } else {
        for (final imagePath in booth.newImagePaths) {
          final file = File(imagePath);
          if (await file.exists()) {
            formData.files.add(
              MapEntry(
                'images',
                await MultipartFile.fromFile(imagePath),
              ),
            );
          }
        }
      }

      progressCallback?.call(
        operation: 'Adding videos...',
        progress: 0.4,
        bytesUploaded: 0,
        totalBytes: totalBytes,
      );

      // Add videos
      if (forceSync || booth.serverId == null) {
        for (final videoPath in booth.videoPaths) {
          final file = File(videoPath);
          if (await file.exists()) {
            formData.files.add(
              MapEntry(
                'videos',
                await MultipartFile.fromFile(videoPath),
              ),
            );
          }
        }
      } else {
        for (final videoPath in booth.newVideoPaths) {
          final file = File(videoPath);
          if (await file.exists()) {
            formData.files.add(
              MapEntry(
                'videos',
                await MultipartFile.fromFile(videoPath),
              ),
            );
          }
        }
      }

      progressCallback?.call(
        operation: 'Uploading to server...',
        progress: 0.6,
        bytesUploaded: 0,
        totalBytes: totalBytes,
      );

      // Use Dio with progress tracking (curl-like streaming)
      final dio = _createDioClient();
      
      try {
        final response = await dio.request(
          url,
          data: formData,
          options: Options(method: method),
          onSendProgress: (final sent, final total) {
            // Real-time progress tracking during network transfer
            final progress = sent / total;
            progressCallback?.call(
              operation: 'Uploading to server...',
              progress: progress,
              bytesUploaded: sent,
              totalBytes: total,
            );
          },
        );

        Logger.debug(
          '✅ [SYNC] Booth sync successful! Status: ${response.statusCode}',
        );

        final responseData = response.data as Map<String, dynamic>;
        final serverId = responseData['id']?.toString();
        
        Logger.debug('✅ [SYNC] Server ID: $serverId');

        // Save serverId to database
        await DatabaseHelper.instance.markBoothSynced(
          booth.localId!,
          serverId ?? '',
        );
        Logger.debug('✅ [SYNC] Booth marked as synced in database');

        // Clear new/deleted media paths after successful sync
        await DatabaseHelper.instance.clearNewMediaPaths(booth.localId!);
        await DatabaseHelper.instance.clearDeletedMediaPaths(booth.localId!);

        progressCallback?.call(
          operation: 'Syncing items...',
          progress: 0.95,
          bytesUploaded: totalBytes,
          totalBytes: totalBytes,
        );

        // Now sync all items for this booth
        Logger.debug(
          '🔄 [SYNC] Starting to sync items for booth ${booth.localId} '
          'under server booth $serverId',
        );
        await _syncItemsForBooth(booth.localId!, serverId!);
        Logger.debug('✅ [SYNC] Completed syncing items for booth');

        progressCallback?.call(
          operation: 'Completing...',
          progress: 1,
          bytesUploaded: totalBytes,
          totalBytes: totalBytes,
        );

        return serverId;
      } on DioException catch (e) {
        // Handle connection reset errors with automatic retry
        if (e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout ||
            (e.message?.contains('Connection reset by peer') ?? false)) {
          Logger.debug('🔄 Connection reset detected, will retry once...');
          
          // Retry once after a short delay
          await Future.delayed(const Duration(seconds: 2));
          
          try {
            final retryResponse = await dio.request(
              url,
              data: formData,
              options: Options(method: method),
              onSendProgress: (final sent, final total) {
                final progress = sent / total;
                progressCallback?.call(
                  operation: 'Uploading to server (retry)...',
                  progress: progress,
                  bytesUploaded: sent,
                  totalBytes: total,
                );
              },
            );

            Logger.debug('✅ [SYNC] Booth sync successful after retry!');
            
            final responseData = retryResponse.data as Map<String, dynamic>;
            final serverId = responseData['id']?.toString();
            
            // Save serverId to database
            await DatabaseHelper.instance.markBoothSynced(
              booth.localId!,
              serverId ?? '',
            );
            Logger.debug('✅ [SYNC] Booth marked as synced in database');

            // Clear new/deleted media paths after successful sync
            await DatabaseHelper.instance
                .clearNewMediaPaths(booth.localId!);
            await DatabaseHelper.instance
                .clearDeletedMediaPaths(booth.localId!);

            progressCallback?.call(
              operation: 'Syncing items...',
              progress: 0.95,
              bytesUploaded: totalBytes,
              totalBytes: totalBytes,
            );

            // Now sync all items for this booth
            await _syncItemsForBooth(booth.localId!, serverId!);

            progressCallback?.call(
              operation: 'Completing...',
              progress: 1,
              bytesUploaded: totalBytes,
              totalBytes: totalBytes,
            );

            return serverId;
          } catch (retryError) {
            Logger.debug('❌ [SYNC] Retry also failed: $retryError');
            throw Exception(
              'Failed to sync booth: Connection reset multiple times',
            );
          }
        }
        rethrow;
      } finally {
        dio.close();
      }
    } catch (e) {
      Logger.debug('❌ [SYNC] Failed to sync booth: $e');
      rethrow;
    }
  }

  /// Syncs all items for a specific booth after booth sync
  Future<void> _syncItemsForBooth(
    final String boothLocalId,
    final String boothServerId,
  ) async {
    Logger.debug('🔄 [SYNC] Starting item sync for booth $boothLocalId...');

    // Get all items for this booth
    Logger.debug('🔄 [SYNC] Getting all items for booth $boothLocalId');
    final items = await DatabaseHelper.instance.getItemsByBooth(boothLocalId);
    Logger.debug('🔄 [SYNC] Found ${items.length} total items in booth');
    
    final itemsNeedingSync = items
        .where((final item) => !item.isSynced || item.syncStatus == 'pending')
        .toList();
    
    Logger.debug(
      '🔄 [SYNC] Found ${itemsNeedingSync.length} items needing sync '
      '(out of ${items.length} total)',
    );
    
    // Debug: Log each item's status
    for (final item in items) {
      Logger.debug(
        '🔄 [SYNC] Item: ${item.title}, isSynced: ${item.isSynced}, '
        'syncStatus: ${item.syncStatus}, serverId: ${item.serverId}',
      );
    }

    if (itemsNeedingSync.isEmpty) {
      Logger.debug('✅ [SYNC] No items to sync for this booth');
      return;
    }

    final dio = _createDioClient();
    
    try {
      for (final item in itemsNeedingSync) {
        try {
          Logger.debug('🔄 [SYNC] === Syncing item: ${item.title} ===');
          Logger.debug('🔄 [SYNC] Item localId: ${item.localId}, '
              'serverId: ${item.serverId}');
          Logger.debug('🔄 [SYNC] Item has ${item.imagePaths.length} images');
          
          final itemData = _toStringFields(item.toJson());
          Logger.debug('🔄 [SYNC] Item data to send: '
              '${itemData.keys.join(", ")}');
          
          // Determine if this is a new item or an update
          String itemUrl;
          String itemMethod;
          
          if (item.serverId == null) {
            // New item -> POST
            itemUrl = '$baseUrl/booths/$boothServerId/items/';
            itemMethod = 'POST';
          } else {
            // Existing item -> PUT
            itemUrl = '$baseUrl/booths/$boothServerId/items/${item.serverId}/';
            itemMethod = 'PUT';
          }

          final itemFormData = FormData();
          itemData.forEach((final key, final value) {
            itemFormData.fields.add(MapEntry(key, value));
          });

          // Add images
          if (item.serverId == null) {
            // All images for new items
            for (final imagePath in item.imagePaths) {
              final file = File(imagePath);
              if (await file.exists()) {
                itemFormData.files.add(
                  MapEntry('images', await MultipartFile.fromFile(imagePath)),
                );
              }
            }
          } else {
            // Only new images for existing items
            for (final imagePath in item.newImagePaths) {
              final file = File(imagePath);
              if (await file.exists()) {
                itemFormData.files.add(
                  MapEntry('images', await MultipartFile.fromFile(imagePath)),
                );
              }
            }
          }

          // Send item sync request
          Logger.debug('🔄 [SYNC] Sending $itemMethod request to: $itemUrl');
          final response = await dio.request(
            itemUrl,
            data: itemFormData,
            options: Options(method: itemMethod),
          );
          
          Logger.debug('🔄 [SYNC] Server response: ${response.statusCode}');

          final responseData = response.data as Map<String, dynamic>;
          final itemServerId = responseData['id']?.toString();
          
          Logger.debug('🔄 [SYNC] Server returned item ID: $itemServerId');
          
          if (itemServerId != null) {
            // Mark item as synced
            Logger.debug(
              '🔄 [SYNC] Marking item ${item.localId} as synced with server '
              'ID: '
              '$itemServerId',
            );
            await DatabaseHelper.instance.markItemSynced(
              item.localId!,
              itemServerId,
            );
            Logger.debug('✅ [SYNC] Marked item as synced in database');
            
            await DatabaseHelper.instance
                .clearItemNewMediaPaths(item.localId!);
            await DatabaseHelper.instance
                .clearItemDeletedMediaPaths(item.localId!);
            Logger.debug('✅ [SYNC] Cleared item media paths');
            Logger.debug('✅ [SYNC] Item synced successfully: $itemServerId');
          } else {
            Logger.warning(
              '⚠️ [SYNC] Server did not return item ID in response',
            );
          }
        } catch (e) {
          Logger.debug('❌ [SYNC] Failed to sync item ${item.title}: $e');
          // Continue with next item
        }
      }
    } finally {
      dio.close();
    }
    
    Logger.debug('✅ [SYNC] Finished syncing items for booth');
  }

  Future<void> _syncBooths() async {
    Logger.debug('🏢 [SYNC DEBUG] Starting intelligent booth sync process...');

    final boothsNeedingSync = 
        await DatabaseHelper.instance.getBoothsNeedingSync();
    Logger.debug(
      '🏢 [SYNC DEBUG] Found ${boothsNeedingSync.length} booths needing sync',
    );

    if (boothsNeedingSync.isEmpty) {
      Logger.debug('✅ [SYNC DEBUG] No booths to sync');
      return;
    }
    
    // Create a new cancel token for this sync batch
    _cancelToken = CancelToken();
    
    for (int i = 0; i < boothsNeedingSync.length; i++) {
      // Check for pause/cancel before processing each booth
      if (_shouldCancel) {
        Logger.debug('❌ [SYNC DEBUG] Sync cancelled by user');
        _syncStatus = 'Cancelled';
        return;
      }
      
      // Wait if paused (only executes when _isPaused is true)
      if (_isPaused) {
        while (_isPaused && !_shouldCancel) {
          Logger.debug('⏸️ [SYNC DEBUG] Sync paused, waiting...');
          await Future.delayed(const Duration(milliseconds: 500));
        }
        
        // Check again after wait
        if (_shouldCancel) {
          Logger.debug('❌ [SYNC DEBUG] Sync cancelled during pause');
          _syncStatus = 'Cancelled';
          return;
        }
        
        // Create a new cancel token when resuming after pause
        _cancelToken = CancelToken();
        Logger.debug('▶️ [SYNC DEBUG] Resumed - created new cancel token');
      }
      
      final booth = boothsNeedingSync[i];
      
      // Update current booth being uploaded
      _currentFileName = 'Uploading booth: ${booth.title}';
      notifyListeners();
      Logger.debug(
        '🏢 [SYNC DEBUG] Processing booth ${i + 1}/${boothsNeedingSync.length}: '
        '${booth.localId}',
      );
      Logger.debug('🏢 [SYNC DEBUG] Booth title: "${booth.title}"');
      Logger.debug('🏢 [SYNC DEBUG] Booth serverId: ${booth.serverId}');

      try {
        String url;
        String method;

        if (booth.serverId == null) {
          // Case 1: New booth (never synced) -> Create new booth entry
          url = '$baseUrl/booths/';
          method = 'POST';
          Logger.debug(
            '🏢 [SYNC DEBUG] Creating new booth entry (never synced before)',
          );
        } else {
          // Case 2 & 3: Existing booth -> Update existing booth entry
          url = '$baseUrl/booths/${booth.serverId}/';
          method = 'PUT';
          Logger.debug(
            '🏢 [SYNC DEBUG] Updating existing booth entry '
            '(ID: ${booth.serverId})',
          );
        }

        Logger.debug('🏢 [SYNC DEBUG] Creating request to: $url');

        // Create Dio formData instead of http.MultipartRequest
        final formData = FormData();

        if (_authToken != null) {
          Logger.debug('🏢 [SYNC DEBUG] Added authorization header');
        } else {
          Logger.debug('❌ [SYNC DEBUG] No auth token available!');
        }

        // Add booth data
        final boothData = _toStringFields(booth.toJson());
        Logger.debug('🏢 [SYNC DEBUG] Booth data fields: $boothData');
        boothData.forEach((final key, final value) {
          formData.fields.add(MapEntry(key, value));
        });

        // Add image files
        if (booth.serverId == null) {
          // For new booths, send all images
          Logger.debug(
            '📸 [SYNC DEBUG] NEW booth - sending ALL '
            '${booth.imagePaths.length} images',
          );
          for (int i = 0; i < booth.imagePaths.length; i++) {
            final imageFile = File(booth.imagePaths[i]);
            if (await imageFile.exists()) {
              Logger.debug(
                '🏢 [SYNC DEBUG] Adding image file '
                '${i + 1}/${booth.imagePaths.length}: '
                '${booth.imagePaths[i]}',
              );
              formData.files.add(
                MapEntry(
                  'images',
                  await MultipartFile.fromFile(booth.imagePaths[i]),
                ),
              );
            } else {
              Logger.debug(
                '⚠️ [SYNC DEBUG] Image file does not exist: '
                '${booth.imagePaths[i]}',
              );
            }
          }
        } else {
          // For existing booths, only send new images
          Logger.debug(
            '📸 [SYNC DEBUG] EXISTING booth - sending only NEW '
            '${booth.newImagePaths.length} images',
          );
          for (int i = 0; i < booth.newImagePaths.length; i++) {
            final imageFile = File(booth.newImagePaths[i]);
            if (await imageFile.exists()) {
              Logger.debug(
                '🏢 [SYNC DEBUG] Adding new image file '
                '${i + 1}/${booth.newImagePaths.length}: '
                '${booth.newImagePaths[i]}',
              );
              formData.files.add(
                MapEntry(
                  'images',
                  await MultipartFile.fromFile(booth.newImagePaths[i]),
                ),
              );
            } else {
              Logger.debug(
                '⚠️ [SYNC DEBUG] New image file does not exist: '
                '${booth.newImagePaths[i]}',
              );
            }
          }
        }

        // Add video files
        if (booth.serverId == null) {
          // For new booths, send all videos
          Logger.debug(
            '🎥 [SYNC DEBUG] NEW booth - sending ALL '
            '${booth.videoPaths.length} videos',
          );
          for (int i = 0; i < booth.videoPaths.length; i++) {
            final videoFile = File(booth.videoPaths[i]);
            if (await videoFile.exists()) {
              Logger.debug(
                '🏢 [SYNC DEBUG] Adding video file ${i + 1}/${booth.videoPaths.length}: '
                '${booth.videoPaths[i]}',
              );
              final videoFile = await MultipartFile.fromFile(
                booth.videoPaths[i],
              );
              Logger.debug(
                '🏢 [SYNC DEBUG] Video file size: '
                '${videoFile.length} bytes',
              );
              formData.files.add(
                MapEntry('videos', videoFile),
              );
              Logger.debug('✅ [SYNC DEBUG] Video ${i + 1} added to request');
            } else {
              Logger.debug(
                '⚠️ [SYNC DEBUG] Video file does not exist: '
                '${booth.videoPaths[i]}',
              );
            }
          }
        } else {
          // For existing booths, only send new videos
          Logger.debug(
            '🎥 [SYNC DEBUG] EXISTING booth - sending only NEW '
            '${booth.newVideoPaths.length} videos',
          );
          for (int i = 0; i < booth.newVideoPaths.length; i++) {
            final videoFile = File(booth.newVideoPaths[i]);
            if (await videoFile.exists()) {
              Logger.debug(
                '🏢 [SYNC DEBUG] Adding new video file ${i + 1}/${booth.newVideoPaths.length}: '
                '${booth.newVideoPaths[i]}',
              );
              final videoFile = await MultipartFile.fromFile(
                booth.newVideoPaths[i],
              );
              Logger.debug(
                '🏢 [SYNC DEBUG] Video file size: '
                '${videoFile.length} bytes',
              );
              formData.files.add(
                MapEntry('videos', videoFile),
              );
              Logger.debug('✅ [SYNC DEBUG] Video ${i + 1} added to request');
            } else {
              Logger.debug(
                '⚠️ [SYNC DEBUG] New video file does not exist: '
                '${booth.newVideoPaths[i]}',
              );
            }
          }
        }
        
        Logger.debug(
          '🎥 [SYNC DEBUG] Total files in request: ${formData.files.length}',
        );

        Logger.debug(
          '🏢 [SYNC DEBUG] Total files being sent: ${formData.files.length}',
        );

        Logger.debug('🏢 [SYNC DEBUG] Sending request...');
        
        // Use Dio with progress tracking
        final dio = _createDioClient();
        int boothBytesUploaded = 0;
        // Store starting point for this booth to accumulate properly
        final int boothStartBytes = _totalBytesUploaded;
        
        try {
          final response = await dio.request(
            url,
            data: formData,
            options: Options(method: method),
            cancelToken: _cancelToken, // Enable request cancellation
            onSendProgress: (final sent, final total) {
              // Check for cancellation during progress updates
              if (_cancelToken?.isCancelled ?? false) {
                Logger.debug('⏸️ [SYNC DEBUG] Request cancelled during upload');
                return;
              }
              
              // Track bytes uploaded for this booth
              boothBytesUploaded = sent;
              // ✅ FIX: Accumulate bytes instead of resetting -
              // add to previous booths' bytes
              _totalBytesUploaded = boothStartBytes + boothBytesUploaded;
              
              // Update file-level progress
              _currentFileUploaded = sent;
              _currentFileSize = total;
              
              // Set a generic filename or use booth title
              if (formData.files.isNotEmpty) {
                final fileName = formData.files.first.key;
                final boothTitle = boothsNeedingSync[i].title;
                _currentFileName = 'Uploading $fileName ($boothTitle)';
              }
              
              notifyListeners(); // Update UI with progress
            },
          );
          
          Logger.debug(
            '🏢 [SYNC DEBUG] Response status: ${response.statusCode}',
          );
          Logger.debug('🏢 [SYNC DEBUG] Response body: ${response.data}');

          final responseData = response.data;
          final jsonResponse = responseData is Map<String, dynamic>
              ? responseData
              : json.decode(
                responseData.toString(),
              ) as Map<String, dynamic>;

          if (response.statusCode == 201 || response.statusCode == 200) {
            // Type-safe access to JSON response
            final serverId = jsonResponse['id'] as int?;
            
            Logger.debug(
              '✅ [SYNC DEBUG] Booth sync successful! Server ID: $serverId',
            );
            // Mark booth as synced
            await DatabaseHelper.instance.markBoothSynced(
              booth.localId!,
              serverId.toString(),
            );
            Logger.debug(
              '✅ [SYNC DEBUG] Booth marked as synced in local database',
            );

            // Clear new image/video paths after successful sync
            await DatabaseHelper.instance.clearNewMediaPaths(booth.localId!);
            Logger.debug('✅ [SYNC DEBUG] Cleared new media paths after sync');

            // Clear deleted image/video paths after successful sync
            await DatabaseHelper.instance
                .clearDeletedMediaPaths(booth.localId!);
            Logger.debug(
              '✅ [SYNC DEBUG] Cleared deleted media paths after sync',
            );
            
            // Increment completed booths counter for progress tracking
            _completedBooths++;
            
            // Clear current file info since booth is done
            _currentFileName = null;
            _currentFileSize = 0;
            _currentFileUploaded = 0;
            
            notifyListeners();
            Logger.debug(
              '✅ [SYNC DEBUG] Progress: $_completedBooths/'
              '$_totalBoothsToSync booths completed, '
              '$_totalBytesUploaded/$_totalSizeToUpload bytes uploaded',
            );
          } else if (response.statusCode == 401) {
            Logger.debug(
              '❌ [SYNC DEBUG] Unauthorized - attempting token refresh...',
            );
            // Try refresh once and retry the same request inline
            final refreshed = await _tryRefreshToken();
            if (refreshed) {
              Logger.debug(
                '🏢 [SYNC DEBUG] Token refreshed, retrying request...',
              );
              // Retry with Dio instead of http
              // ✅ FIX: Retry needs progress tracking too to accumulate bytes
              final retryDio = _createDioClient();
              int retryBoothBytesUploaded = 0;
              // Use same starting point (boothStartBytes is still in scope)
              try {
                final retryResponse = await retryDio.request(
                  url,
                  data: formData,
                  options: Options(method: method),
                  onSendProgress: (final sent, final total) {
                    // Track bytes uploaded during retry
                    retryBoothBytesUploaded = sent;
                    // ✅ FIX: Accumulate bytes during retry too
                    _totalBytesUploaded =
                        boothStartBytes + retryBoothBytesUploaded;
                    
                    // Update file-level progress
                    _currentFileUploaded = sent;
                    _currentFileSize = total;
                    
                    notifyListeners();
                  },
                );
                final retryData = retryResponse.data;
                final retryJson = retryData is Map<String, dynamic>
                    ? retryData
                    : json.decode(retryData.toString()) as Map<String, dynamic>;
                Logger.debug(
                  '🏢 [SYNC DEBUG] Retry response status: '
                  '${retryResponse.statusCode}',
                );
                Logger.debug('🏢 [SYNC DEBUG] Retry response body: $retryData');
                if (retryResponse.statusCode == 201 ||
                    retryResponse.statusCode == 200) {
                  // Type-safe access to retry JSON response
                  final retryId = retryJson['id'] as int?;
                  
                  await DatabaseHelper.instance.markBoothSynced(
                    booth.localId!,
                    retryId.toString(),
                  );
                  Logger.debug(
                    '✅ [SYNC DEBUG] Booth sync successful after retry!',
                  );
                  
                  // ✅ FIX: Ensure final bytes are set correctly after retry
                  // Retry completed successfully, bytes are already tracked
                  // via onSendProgress. But ensure we have the final total.
                  _totalBytesUploaded =
                      boothStartBytes + retryBoothBytesUploaded;
                  
                  // Clear current file info since booth is done
                  _currentFileName = null;
                  _currentFileSize = 0;
                  _currentFileUploaded = 0;
                  
                  // Increment completed booths
                  _completedBooths++;
                  notifyListeners();
                  
                  continue;
                }
              } finally {
                retryDio.close();
              }
            }
            _syncStatus = 'Unauthorized. Please log in.';
            throw Exception('Unauthorized');
          } else if (response.statusCode == 403) {
            // Type-safe access to JSON response
            final detail = jsonResponse['detail'] as String?;
            
            Logger.debug(
              '❌ [SYNC DEBUG] Forbidden: ${detail ?? 'Unknown error'}',
            );
            _syncStatus = detail ?? 'Forbidden';
            throw Exception('Forbidden');
          } else if (response.statusCode == 404) {
            // Booth was deleted from server
            Logger.debug(
              '❌ [SYNC DEBUG] Booth not found (404) - '
              'Deleted on server: ${booth.localId}',
            );
            await DatabaseHelper.instance
                .markBoothDeletedOnServer(booth.localId!);
            _syncStatus = 'Booth deleted on server';
            Logger.debug('✅ Marked booth as deleted on server');
            // Don't throw - this is expected behavior
            continue; // Move to next booth
          } else {
            Logger.debug(
              '❌ [SYNC DEBUG] Unexpected status code: ${response.statusCode}',
            );
            Logger.debug('❌ [SYNC DEBUG] Response: $responseData');
          }
        } finally {
          dio.close();
        }
      } catch (e) {
        // Handle cancellation gracefully
        if (e is DioException && e.type == DioExceptionType.cancel) {
          Logger.debug('⏸️ [SYNC DEBUG] Booth sync cancelled mid-upload');
          // Don't throw - this is expected when user cancels
          return;
        }
        
        Logger.debug(
          '❌ [SYNC DEBUG] Failed to sync booth ${booth.localId}: $e',
        );
        Logger.debug('❌ [SYNC DEBUG] Error type: ${e.runtimeType}');
        if (e is SocketException) {
          Logger.debug('❌ [SYNC DEBUG] Network error: ${e.message}');
        }
        
        // If cancelled, exit the sync loop
        if (_shouldCancel || (_cancelToken?.isCancelled ?? false)) {
          Logger.debug('❌ [SYNC DEBUG] Exiting booth sync due to cancellation');
          return;
        }
      }
    }

    Logger.debug('🏢 [SYNC DEBUG] Booth sync process completed');
  }

  Future<void> _syncItems() async {
    Logger.debug('🔄 [SYNC DEBUG] Starting intelligent item sync process...');

    final itemsNeedingSync = await DatabaseHelper.instance
        .getItemsNeedingSync();
    Logger.debug(
      '🔄 [SYNC DEBUG] Found ${itemsNeedingSync.length} items needing sync',
    );

    if (itemsNeedingSync.isEmpty) {
      Logger.debug('✅ [SYNC DEBUG] No items to sync');
      _syncStatus = 'Syncing items... (0 items)';
      notifyListeners();
      return;
    }

    // ✅ FIX: Track total items for progress visibility
    _totalItemsToSync = itemsNeedingSync.length;
    _completedItems = 0;
    _syncStatus = 'Syncing items... (0/$_totalItemsToSync)';
    notifyListeners();

    for (int i = 0; i < itemsNeedingSync.length; i++) {
      // Check for pause/cancel before processing each item
      if (_shouldCancel) {
        Logger.debug('❌ [SYNC DEBUG] Sync cancelled by user');
        return;
      }
      
      // Wait if paused (only executes when _isPaused is true)
      if (_isPaused) {
        while (_isPaused && !_shouldCancel) {
          Logger.debug('⏸️ [SYNC DEBUG] Sync paused, waiting...');
          await Future.delayed(const Duration(milliseconds: 500));
        }
        
        // Check again after wait
        if (_shouldCancel) {
          Logger.debug('❌ [SYNC DEBUG] Sync cancelled during pause');
          return;
        }
      }
      
      final item = itemsNeedingSync[i];
      Logger.debug(
        '🔄 [SYNC DEBUG] Processing item ${i + 1}/${itemsNeedingSync.length}: ${item.localId}',
      );
      Logger.debug('🔄 [SYNC DEBUG] Item title: "${item.title}"');
      Logger.debug('🔄 [SYNC DEBUG] Item booth local ID: ${item.boothLocalId}');

      try {
        // Get the booth's server ID
        Logger.debug(
          '🔄 [SYNC DEBUG] Looking up booth with local ID: '
          '${item.boothLocalId}',
        );
        final booth = await DatabaseHelper.instance.getBooth(item.boothLocalId);

        if (booth == null) {
          Logger.debug(
            '❌ [SYNC DEBUG] Booth not found for local ID: ${item.boothLocalId}',
          );
          continue;
        }

        Logger.debug(
          '🔄 [SYNC DEBUG] Found booth: ${booth.title} '
          '(local: ${booth.localId}, server: ${booth.serverId})',
        );

        if (booth.serverId == null) {
          Logger.debug(
            '❌ [SYNC DEBUG] Booth has no server ID - skipping item sync',
          );
          Logger.debug(
            '❌ [SYNC DEBUG] This means the booth hasn\'t been synced yet',
          );
          continue;
        }

        // Determine if this is a new item or an update
        String url;
        String method;

        if (item.serverId == null) {
          // Case 2: New item -> Add to existing booth
          url = '$baseUrl/booths/${booth.serverId}/items/';
          method = 'POST';
          Logger.debug(
            '🔄 [SYNC DEBUG] Adding new item to existing booth '
            '(ID: ${booth.serverId})',
          );
        } else {
          // Case 3: Existing item -> Update existing item
          url = '$baseUrl/booths/${booth.serverId}/items/${item.serverId}/';
          method = 'PUT';
          Logger.debug(
            '🔄 [SYNC DEBUG] Updating existing item (ID: ${item.serverId}) '
            'in booth (ID: ${booth.serverId})',
          );
        }

        Logger.debug('🔄 [SYNC DEBUG] Creating request to: $url');

        // ✅ FIX: Update status for item sync visibility
        _syncStatus = 'Syncing items... (${i + 1}/$_totalItemsToSync) - ${item.title}';
        _completedItems = i;
        notifyListeners();

        final request = http.MultipartRequest(method, Uri.parse(url));

        if (_authToken != null) {
          request.headers['Authorization'] = 'Bearer $_authToken';
          Logger.debug('🔄 [SYNC DEBUG] Added authorization header');
        } else {
          Logger.debug('❌ [SYNC DEBUG] No auth token available!');
        }

        // Add item data
        final itemData = _toStringFields(item.toJson());
        Logger.debug('🔄 [SYNC DEBUG] Item data fields: $itemData');
        request.fields.addAll(itemData);

        // Add image files
        if (item.serverId == null) {
          // For new items, send all images
          for (int i = 0; i < item.imagePaths.length; i++) {
            final imageFile = File(item.imagePaths[i]);
            if (await imageFile.exists()) {
              Logger.debug(
                '🔄 [SYNC DEBUG] Adding image file ${i + 1}: '
                '${item.imagePaths[i]}',
              );
              request.files.add(
                await http.MultipartFile.fromPath(
                  'images',
                  item.imagePaths[i],
                ),
              );
            } else {
              Logger.debug(
                '⚠️ [SYNC DEBUG] Image file does not exist: '
                '${item.imagePaths[i]}',
              );
            }
          }
        } else {
          // For existing items, only send new images
          for (int i = 0; i < item.newImagePaths.length; i++) {
            final imageFile = File(item.newImagePaths[i]);
            if (await imageFile.exists()) {
              Logger.debug(
                '🔄 [SYNC DEBUG] Adding new image file ${i + 1}: '
                '${item.newImagePaths[i]}',
              );
              request.files.add(
                await http.MultipartFile.fromPath(
                  'images',
                  item.newImagePaths[i],
                ),
              );
            } else {
              Logger.debug(
                '⚠️ [SYNC DEBUG] New image file does not exist: '
                '${item.newImagePaths[i]}',
              );
            }
          }
        }

        Logger.debug('🔄 [SYNC DEBUG] Sending request...');
        final response = await request.send();
        Logger.debug(
          '🔄 [SYNC DEBUG] Response status: ${response.statusCode}',
        );

        final responseData = await response.stream.bytesToString();
        Logger.debug(
          '🔄 [SYNC DEBUG] Response body: $responseData',
        );
        final jsonResponse = json.decode(responseData);

        if (response.statusCode == 201 ||
            response.statusCode == 200) {
          // Type-safe access to JSON response
          int? itemServerId;
          if (jsonResponse is Map<String, dynamic>) {
            itemServerId = jsonResponse['id'] as int?;
          }
          
          Logger.debug(
            '✅ [SYNC DEBUG] Item sync successful!\n'
            'Server ID: $itemServerId',
          );
          // Mark item as synced
          await DatabaseHelper.instance.markItemSynced(
            item.localId!,
            itemServerId.toString(),
          );
          Logger.debug(
            '✅ [SYNC DEBUG] Item marked as synced in local database',
          );

          // Clear new image/video paths after successful sync
          await DatabaseHelper.instance
              .clearItemNewMediaPaths(item.localId!);
          Logger.debug(
            '✅ [SYNC DEBUG] Cleared new media paths after item '
            'sync',
            );

          // Clear deleted image/video paths after successful sync
          await DatabaseHelper.instance.clearItemDeletedMediaPaths(
            item.localId!,
          );
          Logger.debug(
            '✅ [SYNC DEBUG] Cleared deleted media paths '
            'after item sync',
          );
          
          // ✅ FIX: Update completed items counter and status
          _completedItems = i + 1;
          _syncStatus = 'Syncing items... ($_completedItems/$_totalItemsToSync)';
          notifyListeners();
        } else if (response.statusCode == 401) {
          Logger.debug(
            '❌ [SYNC DEBUG] Unauthorized - '
            'attempting token refresh...',
            );
          // Try refresh once and retry the same request inline
          final refreshed = await _tryRefreshToken();
          if (refreshed) {
            Logger.debug(
              '🔄 [SYNC DEBUG] Token refreshed, retrying request...',
            );
            final retry = http.MultipartRequest(
              'POST',
              Uri.parse('$baseUrl/booths/${booth.serverId}/items/'),
            );
            if (_authToken != null) {
              retry.headers['Authorization'] = 'Bearer $_authToken';
            }
            retry.fields.addAll(_toStringFields(item.toJson()));
            if (item.imagePaths.isNotEmpty) {
              final imageFile = File(item.primaryImagePath);
              if (await imageFile.exists()) {
                retry.files.add(
                  await http.MultipartFile.fromPath(
                    'image',
                    item.primaryImagePath,
                  ),
                );
              }
            }
            final retryResponse = await retry.send();
            final retryData = await retryResponse.stream.bytesToString();
            final retryJson = json.decode(retryData);
            Logger.debug(
              '🔄 [SYNC DEBUG] Retry response status: '
              '${retryResponse.statusCode}',
            );
            Logger.debug('🔄 [SYNC DEBUG] Retry response body: $retryData');
            if (retryResponse.statusCode == 201 ||
                retryResponse.statusCode == 200) {
              // Type-safe access to retry JSON response
              int? itemRetryId;
              if (retryJson is Map<String, dynamic>) {
                itemRetryId = retryJson['id'] as int?;
              }
              
              await DatabaseHelper.instance.markItemSynced(
                item.localId!,
                itemRetryId.toString(),
              );
              Logger.debug(
                '✅ [SYNC DEBUG] Item sync successful after retry!',
                );
              continue;
            }
          }
          _syncStatus = 'Unauthorized. Please log in.';
          throw Exception('Unauthorized');
        } else if (response.statusCode == 403) {
          // Type-safe access to JSON response
          String? detail;
          if (jsonResponse is Map<String, dynamic>) {
            detail = jsonResponse['detail'] as String?;
          }          
          Logger.debug(
            '❌ [SYNC DEBUG] Forbidden: '
            '${detail ?? 'Unknown error'}',
          );
          _syncStatus = detail ?? 'Forbidden';
          throw Exception('Forbidden');
        } else if (response.statusCode == 404) {
          // Item was deleted from server
          Logger.debug(
            '❌ [SYNC DEBUG] Item not found (404) - '
            'Deleted on server: ${item.localId}',
          );
          await DatabaseHelper.instance.markItemDeletedOnServer(item.localId!);
          _syncStatus = 'Item deleted on server';
          Logger.debug('✅ Marked item as deleted on server');
          // Don't throw - this is expected behavior
          continue; // Move to next item
        } else {
          Logger.debug(
            '❌ [SYNC DEBUG] Unexpected status code: '
            '${response.statusCode}',
          );
          Logger.debug('❌ [SYNC DEBUG] Response: $responseData');
        }
      } catch (e) {
        Logger.debug(
          '❌ [SYNC DEBUG] Failed to sync item '
          '${item.localId}: $e',
          );
        Logger.debug('❌ [SYNC DEBUG] Error type: ${e.runtimeType}');
        if (e is SocketException) {
          Logger.debug('❌ [SYNC DEBUG] Network error: ${e.message}');
        }
      }
    }

    Logger.debug('🔄 [SYNC DEBUG] Item sync process completed');
  }

  /// Performs a manual sync operation.
  ///
  /// This method triggers a sync if the device is online and updates
  /// the pending data counts after completion.
  Future<void> manualSync() async {
    if (_isOnline) {
      await syncData();
      // Ensure status is updated after manual sync
      await _checkPendingData();
    }
  }

  /// Updates the pending sync counts by checking the database.
  ///
  /// This method refreshes the counts of booths and items that need
  /// to be synced with the server.
  void updatePendingCounts() {
    _checkPendingData();
  }

  /// Clears the current error message.
  ///
  /// This method removes any error state and notifies listeners
  /// of the change.
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Resets the sync status to its initial state.
  ///
  /// This method clears the sync status and notifies listeners
  /// of the change.
  void resetSyncStatus() {
    _isOnline = false;
    _isSyncing = false;
    _lastSyncTime = null;
    _pendingBooths = 0;
    _pendingItems = 0;
    _error = null;
    notifyListeners();
  }

  Future<bool> _tryRefreshToken() async {
    try {
      if (_auth != null) {
        final ok = await _auth!.refresh();
        if (ok) {
          _authToken = _auth!.accessToken;
          Logger.debug(
            '🔄 [SYNC DEBUG] Token refreshed successfully: '
            '${_authToken != null}',
          );
          return true;
        }
      }
    } catch (e) {
      Logger.debug('❌ [SYNC DEBUG] Token refresh failed: $e');
    }
    return false;
  }

  /// Manually updates the authentication token from the auth provider.
  ///
  /// This method retrieves the current access token from the attached
  /// auth provider and updates the internal token.
  void updateTokenFromAuth() {
    if (_auth != null) {
      _authToken = _auth!.accessToken;
      Logger.debug(
        '🔄 [SYNC DEBUG] Token manually updated: '
        '${_authToken != null}'
        );
      notifyListeners();
    }
  }

  /// Pauses the ongoing sync operation.
  ///
  /// This method sets a pause flag and cancels the current network request
  /// to immediately stop all network traffic.
  void pauseSync() {
    _isPaused = true;
    _syncStatus = 'Paused';
    if (_progressStopwatch.isRunning) {
      _progressStopwatch.stop();
    }
    
    // Cancel current network request to stop traffic immediately
    if (_cancelToken != null && !_cancelToken!.isCancelled) {
      Logger.debug('⏸️ [SYNC] Cancelling ongoing network request...');
      _cancelToken!.cancel('Paused by user');
    }
    
    Logger.debug('⏸️ [SYNC] Sync paused by user');
    notifyListeners();
  }

  /// Resumes the paused sync operation.
  ///
  /// This method clears the pause flag, creates a new cancel token,
  /// and restarts the stopwatch, allowing sync to continue from
  /// where it paused.
  void resumeSync() {
    _isPaused = false;
    _syncStatus = 'Resuming...';
    
    // Create a new cancel token for resumed operations
    _cancelToken = CancelToken();
    
    // Restart stopwatch
    if (!_progressStopwatch.isRunning) {
      _progressStopwatch.start();
    }
    
    Logger.debug('▶️ [SYNC] Sync resumed by user - created new cancel token');
    notifyListeners();
  }

  /// Cancels the ongoing sync operation.
  ///
  /// This method aborts all network traffic immediately and marks
  /// sync as cancelled. Also releases wake lock.
  void cancelSync() {
    _shouldCancel = true;
    _isPaused = false;
    _syncStatus = 'Cancelled';
    if (_progressStopwatch.isRunning) {
      _progressStopwatch.stop();
    }
    
    // Cancel current network request to stop traffic immediately
    if (_cancelToken != null && !_cancelToken!.isCancelled) {
      Logger.debug('⏹️ [SYNC] Aborting network request...');
      _cancelToken!.cancel('Cancelled by user');
    }
    
    _stopProgressTracking();
    // ✅ Release wake lock on cancellation
    unawaited(_releaseWakeLock());
    Logger.debug('⏹️ [SYNC] Sync cancelled by user');
    notifyListeners();
  }

  /// Resets sync control flags.
  ///
  /// This should be called after sync completes or when starting new sync.
  void _resetSyncFlags() {
    _isPaused = false;
    _shouldCancel = false;
    _cancelToken = null; // Clear cancel token
  }
  
  // 7. App Lifecycle Handling
  
  /// Handles app lifecycle state changes.
  ///
  /// This method is called automatically by Flutter when the app transitions
  /// between foreground and background states (e.g., screen lock, app switch).
  ///
  /// **Behavior:**
  /// - If sync is active and app goes to background/screen locks → Cancel sync
  /// - No pause/resume support - sync must be restarted from beginning
  ///
  /// **Requirements:**
  /// - No background execution allowed
  /// - Sync must stop when screen locks or app backgrounds
  @override
  void didChangeAppLifecycleState(final AppLifecycleState state) {
    Logger.debug('🔔 [SYNC] App lifecycle state changed: $state');
    
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        if (_isSyncing) {
          Logger.debug(
            '🛑 [SYNC] App backgrounded/screen locked during sync - '
            'cancelling',
          );
          // Cancel sync immediately - no pause/resume support
          cancelSync();
          _error = 
              'Sync cancelled - screen locked or app backgrounded. '
              'Please keep screen on during sync.';
          _syncStatus = 'Cancelled - screen locked';
          Logger.debug('🛑 [SYNC] Sync cancelled due to lifecycle change');
          notifyListeners();
        }
        break;
      case AppLifecycleState.resumed:
        // Sync was cancelled, no auto-resume
        // User must manually restart sync if needed
        Logger.debug(
          '🔔 [SYNC] App resumed - sync was cancelled, no auto-resume',
        );
        break;
      case AppLifecycleState.hidden:
        // iOS specific state - treat same as paused
        if (_isSyncing) {
          Logger.debug('🛑 [SYNC] App hidden during sync - cancelling');
          cancelSync();
          _error = 
              'Sync cancelled - app was hidden. '
              'Please keep app in foreground during sync.';
          _syncStatus = 'Cancelled - app hidden';
          notifyListeners();
        }
        break;
    }
  }
  
  // 8. Wake Lock Management
  
  /// Acquires wake lock to prevent automatic screen lock during sync.
  ///
  /// **Important:** Prevents automatic timeout-based screen lock,
  /// but cannot prevent user-initiated lock via power button.
  ///
  /// When power button is pressed:
  /// - Screen will lock anyway (hardware interrupt)
  /// - Lifecycle observer will detect lock
  /// - Sync will be cancelled automatically
  Future<void> _acquireWakeLock() async {
    try {
      await WakelockPlus.enable();
      Logger.debug('🔒 [SYNC] Wake lock acquired - screen will stay on');
    } catch (e) {
      Logger.warning('⚠️ [SYNC] Failed to acquire wake lock: $e');
      // Continue even if wake lock fails - not critical
    }
  }
  
  /// Releases wake lock when sync completes or is cancelled.
  ///
  /// This allows the screen to lock normally again.
  Future<void> _releaseWakeLock() async {
    try {
      await WakelockPlus.disable();
      Logger.debug('🔓 [SYNC] Wake lock released');
    } catch (e) {
      Logger.warning('⚠️ [SYNC] Failed to release wake lock: $e');
      // Non-critical - continue
    }
  }
  
  /// Starts progress tracking.
  void _startProgressTracking(final int totalBooths) {
    _totalBoothsToSync = totalBooths;
    _completedBooths = 0;
    _completedItems = 0;
    _totalBytesUploaded = 0;
    _totalItemsToSync = 0;
    _currentFileName = null;
    _currentFileSize = 0;
    _currentFileUploaded = 0;
    // Note: _totalSizeToUpload is set separately before calling this
    _progressStopwatch
      ..reset()
      ..start();
  }
  
  /// Stops progress tracking.
  void _stopProgressTracking() {
    _progressStopwatch.stop();
    _totalBoothsToSync = 0;
    _completedBooths = 0;
    _completedItems = 0;
    _totalBytesUploaded = 0;
    _totalSizeToUpload = 0;
    _totalItemsToSync = 0;
    _currentFileName = null;
    _currentFileSize = 0;
    _currentFileUploaded = 0;
    _cancelToken = null; // Clear cancel token
  }
  
  /// Calculates the total size of all files to upload for all booths.
  ///
  /// This method scans all booth images and videos to determine the total
  /// upload size for accurate progress tracking.
  Future<int> _calculateTotalUploadSize(final List<Booth> booths) async {
    int totalSize = 0;
    
    for (final booth in booths) {
      // For new booths, count all images
      if (booth.serverId == null) {
        for (final imagePath in booth.imagePaths) {
          final imageFile = File(imagePath);
          if (await imageFile.exists()) {
            totalSize += await imageFile.length();
          }
        }
        
        // Count all videos
        for (final videoPath in booth.videoPaths) {
          final videoFile = File(videoPath);
          if (await videoFile.exists()) {
            totalSize += await videoFile.length();
          }
        }
      } else {
        // For existing booths, only count new images
        for (final imagePath in booth.newImagePaths) {
          final imageFile = File(imagePath);
          if (await imageFile.exists()) {
            totalSize += await imageFile.length();
          }
        }
        
        // Count only new videos
        for (final videoPath in booth.newVideoPaths) {
          final videoFile = File(videoPath);
          if (await videoFile.exists()) {
            totalSize += await videoFile.length();
          }
        }
      }
    }
    
    return totalSize;
  }
  
  /// Formats bytes into human-readable string (e.g., "1.5 MB").
  String _formatBytes(final int bytes) {
    if (bytes < 1024) {
      return '${bytes}B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)}KB';
    } else {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)}MB';
    }
  }
  
  /// Dismisses the completed sync progress.
  ///
  /// This resets all progress tracking and flags.
  void dismissProgress() {
    _stopProgressTracking();
    _resetSyncFlags();
    notifyListeners();
  }
}
