// Test helper utilities for ExpoScholar tests
//
// This file provides common setup and utilities for tests,
// including database initialization for desktop/CI environments.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Initialize the test environment
///
/// This should be called at the beginning of test files that:
/// - Use the database (DatabaseHelper)
/// - Use platform channels (connectivity, device_info, etc.)
/// - Need widget bindings
void initializeTestEnvironment() {
  // Initialize Flutter bindings
  TestWidgetsFlutterBinding.ensureInitialized();

  // Initialize sqflite_ffi for desktop/CI environments
  if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  // Setup default method call handlers for platform channels
  _setupPlatformChannelMocks();
}

/// Setup mock handlers for common platform channels
void _setupPlatformChannelMocks() {
  final TestDefaultBinaryMessengerBinding binding =
      TestDefaultBinaryMessengerBinding.instance;

  // Mock connectivity_plus
  // Note: connectivity_plus v7+ returns List<ConnectivityResult>
  // The method channel expects a List of connectivity type strings
  binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('dev.fluttercommunity.plus/connectivity'),
    (final MethodCall methodCall) async {
      if (methodCall.method == 'check') {
        // Return List<String> as connectivity_plus v7+ expects List
        // Format: ['wifi', 'mobile', 'ethernet', etc.]
        return ['wifi'];
      }
      if (methodCall.method == 'onConnectivityChanged') {
        // Return Stream of connectivity results
        return null;
      }
      return null;
    },
  );

  // Mock device_info_plus
  binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('dev.fluttercommunity.plus/device_info'),
    (final MethodCall methodCall) async {
      if (methodCall.method == 'getDeviceInfo') {
        return <String, dynamic>{
          'isPhysicalDevice': false,
          'model': 'Test Device',
        };
      }
      return null;
    },
  );

  // Mock path_provider
  binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (final MethodCall methodCall) async {
      if (methodCall.method == 'getApplicationDocumentsDirectory') {
        return '/tmp/test_app_docs';
      }
      return null;
    },
  );
}

/// Clean up test environment after tests
void cleanupTestEnvironment() {
  // Reset database factory
  if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
    databaseFactory = databaseFactoryFfi;
  }
}
