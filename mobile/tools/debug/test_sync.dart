import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'lib/providers/auth_provider.dart';
import 'lib/providers/sync_provider.dart';
import 'lib/models/booth.dart';
import 'lib/models/item.dart';

/// Test script to verify mobile app sync functionality
/// This simulates the sync process between mobile app and Django backend
class SyncTester {
  static const String baseUrl = 'http://10.0.2.2:8000/api/v1';

  /// Test authentication flow
  static Future<bool> testAuthentication() async {
    print('🔐 Testing Authentication...');

    final authProvider = AuthProvider(baseAuthUrl: baseUrl);

    // Test with invalid credentials
    final invalidResult = await authProvider.login(
      email: 'invalid@test.com',
      password: 'wrongpassword',
    );

    if (invalidResult) {
      print('❌ Invalid credentials were accepted (unexpected)');
      return false;
    }
    print('✅ Invalid credentials properly rejected');

    // Test with valid credentials
    final validResult = await authProvider.login(
      email: 'mhmdmasoumi@gmail.com',
      password: 'Chkp!2345',
    );

    if (validResult) {
      print('✅ Valid credentials accepted');
      print(
        '   Access Token: ${authProvider.accessToken?.substring(0, 20)}...',
      );
      return true;
    } else {
      print('❌ Valid credentials rejected: ${authProvider.lastError}');
      return false;
    }
  }

  /// Test booth creation and sync
  static Future<bool> testBoothSync() async {
    print('\n🏢 Testing Booth Sync...');

    final authProvider = AuthProvider(baseAuthUrl: baseUrl);
    final syncProvider = SyncProvider();

    // Authenticate first
    final authResult = await authProvider.login(
      email: 'mhmdmasoumi@gmail.com',
      password: 'Chkp!2345',
    );

    if (!authResult) {
      print('❌ Authentication failed, cannot test booth sync');
      return false;
    }

    // Attach auth to sync provider
    syncProvider.attachAuth(authProvider);

    // Create a test booth
    final testBooth = Booth(
      localId: 'test_booth_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Test Booth from Mobile',
      notes: 'This is a test booth created from mobile app',
      address: '123 Mobile Test St',
      city: 'Test City',
      state: 'TS',
      postalCode: '12345',
      country: 'US',
      boothNumber: 'M1',
      hall: 'Mobile Hall',
      eventName: 'Mobile Test Event',
      eventDate: DateTime.now(),
      website: 'https://mobile-test.com',
      phone: '555-0123',
      imagePath: '/tmp/test_image.jpg', // Placeholder
      createdAt: DateTime.now(),
      isSynced: false,
    );

    print('✅ Test booth created locally');

    // Test direct API call
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/booths/'),
        headers: {
          'Authorization': 'Bearer ${authProvider.accessToken}',
          'Content-Type': 'application/json',
        },
        body: json.encode(testBooth.toJson()),
      );

      if (response.statusCode == 201) {
        final responseData = json.decode(response.body);
        print('✅ Booth created on server: ID ${responseData['id']}');
        return true;
      } else {
        print('❌ Booth creation failed: ${response.statusCode}');
        print('   Response: ${response.body}');
        return false;
      }
    } catch (e) {
      print('❌ Booth creation error: $e');
      return false;
    }
  }

  /// Test item creation and sync
  static Future<bool> testItemSync() async {
    print('\n📦 Testing Item Sync...');

    final authProvider = AuthProvider(baseAuthUrl: baseUrl);

    // Authenticate first
    final authResult = await authProvider.login(
      email: 'mhmdmasoumi@gmail.com',
      password: 'Chkp!2345',
    );

    if (!authResult) {
      print('❌ Authentication failed, cannot test item sync');
      return false;
    }

    // First, get a booth ID from the server
    try {
      final boothResponse = await http.get(
        Uri.parse('$baseUrl/booths/list/'),
        headers: {'Authorization': 'Bearer ${authProvider.accessToken}'},
      );

      if (boothResponse.statusCode != 200) {
        print('❌ Failed to get booths: ${boothResponse.statusCode}');
        return false;
      }

      final booths = json.decode(boothResponse.body) as List;
      if (booths.isEmpty) {
        print('❌ No booths found, create a booth first');
        return false;
      }

      final boothId = booths.first['id'];
      print('✅ Found booth ID: $boothId');

      // Create a test item
      final testItem = Item(
        localId: 'test_item_${DateTime.now().millisecondsSinceEpoch}',
        boothLocalId: 'test_booth_local',
        title: 'Test Item from Mobile',
        description: 'This is a test item created from mobile app',
        notes: 'Test item notes',
        unitPrice: 49.99,
        length: 12.0,
        width: 8.0,
        height: 4.0,
        volume: 384.0,
        packageVolume: 500.0,
        piecesPerBox: 5,
        weight: 1.5,
        minOrderQuantity: 1,
        imagePath: '/tmp/test_item_image.jpg', // Placeholder
        createdAt: DateTime.now(),
        isSynced: false,
      );

      print('✅ Test item created locally');

      // Test item creation
      final itemResponse = await http.post(
        Uri.parse('$baseUrl/booths/$boothId/items/'),
        headers: {
          'Authorization': 'Bearer ${authProvider.accessToken}',
          'Content-Type': 'application/json',
        },
        body: json.encode(testItem.toJson()),
      );

      if (itemResponse.statusCode == 201) {
        final responseData = json.decode(itemResponse.body);
        print('✅ Item created on server: ID ${responseData['id']}');
        return true;
      } else {
        print('❌ Item creation failed: ${itemResponse.statusCode}');
        print('   Response: ${itemResponse.body}');
        return false;
      }
    } catch (e) {
      print('❌ Item creation error: $e');
      return false;
    }
  }

  /// Test full sync process
  static Future<bool> testFullSync() async {
    print('\n🔄 Testing Full Sync Process...');

    final authProvider = AuthProvider(baseAuthUrl: baseUrl);
    final syncProvider = SyncProvider();

    // Authenticate
    final authResult = await authProvider.login(
      email: 'mhmdmasoumi@gmail.com',
      password: 'Chkp!2345',
    );

    if (!authResult) {
      print('❌ Authentication failed');
      return false;
    }

    // Attach auth to sync provider
    syncProvider.attachAuth(authProvider);

    // Test connectivity
    print('✅ Authentication successful');
    print('   Access Token: ${authProvider.accessToken?.substring(0, 20)}...');

    // Test booth listing
    try {
      final boothResponse = await http.get(
        Uri.parse('$baseUrl/booths/list/'),
        headers: {'Authorization': 'Bearer ${authProvider.accessToken}'},
      );

      if (boothResponse.statusCode == 200) {
        final booths = json.decode(boothResponse.body) as List;
        print('✅ Booth listing successful: ${booths.length} booths found');

        // Test item listing for first booth
        if (booths.isNotEmpty) {
          final boothId = booths.first['id'];
          final itemResponse = await http.get(
            Uri.parse('$baseUrl/booths/$boothId/items/list/'),
            headers: {'Authorization': 'Bearer ${authProvider.accessToken}'},
          );

          if (itemResponse.statusCode == 200) {
            final items = json.decode(itemResponse.body) as List;
            print('✅ Item listing successful: ${items.length} items found');
            return true;
          } else {
            print('❌ Item listing failed: ${itemResponse.statusCode}');
            return false;
          }
        }
      } else {
        print('❌ Booth listing failed: ${boothResponse.statusCode}');
        return false;
      }
    } catch (e) {
      print('❌ Sync test error: $e');
      return false;
    }

    return false;
  }

  /// Run all tests
  static Future<void> runAllTests() async {
    print('🚀 Starting Mobile App Sync Tests');
    print('=' * 50);

    bool allPassed = true;

    // Test 1: Authentication
    if (!await testAuthentication()) {
      allPassed = false;
    }

    // Test 2: Booth Sync
    if (!await testBoothSync()) {
      allPassed = false;
    }

    // Test 3: Item Sync
    if (!await testItemSync()) {
      allPassed = false;
    }

    // Test 4: Full Sync
    if (!await testFullSync()) {
      allPassed = false;
    }

    print('\n' + '=' * 50);
    if (allPassed) {
      print('✅ All mobile app sync tests passed!');
    } else {
      print('❌ Some tests failed. Check the output above.');
    }

    print('\nNext steps:');
    print('1. Run this test in the Flutter app');
    print('2. Test the actual sync functionality in the UI');
    print('3. Verify data appears in Django admin');
  }
}

/// Main function to run tests
void main() async {
  await SyncTester.runAllTests();
}
