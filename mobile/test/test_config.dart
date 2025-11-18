/// Test configuration and utilities for ExpoScholar app tests
library test_config;

import 'package:flutter_test/flutter_test.dart';
import 'package:exposcholar/models/booth.dart';
import 'package:exposcholar/models/item.dart';

/// Test data factory for creating test objects
class TestDataFactory {
  /// Creates a test booth with default values
  static Booth createTestBooth({
    String? localId,
    String? title,
    List<String>? imagePaths,
    DateTime? createdAt,
  }) {
    final now = DateTime.now();
    return Booth(
      localId: localId ?? 'test-booth-${now.millisecondsSinceEpoch}',
      title: title ?? 'Test Booth',
      imagePaths: imagePaths ?? ['/test/path/image.jpg'],
      videoPaths: const [],
      createdAt: createdAt ?? now,
      lastModified: createdAt ?? now,
      notes: 'Test notes',
      address: '123 Test Street',
      city: 'Test City',
      country: 'Test Country',
    );
  }

  /// Creates a test item with default values
  static Item createTestItem({
    String? localId,
    String? boothLocalId,
    String? title,
    List<String>? imagePaths,
    DateTime? createdAt,
  }) {
    final now = DateTime.now();
    return Item(
      localId: localId ?? 'test-item-${now.millisecondsSinceEpoch}',
      boothLocalId: boothLocalId ?? 'test-booth-1',
      title: title ?? 'Test Item',
      imagePaths: imagePaths ?? ['/test/path/item.jpg'],
      createdAt: createdAt ?? now,
      lastModified: createdAt ?? now,
      description: 'Test item description',
      unitPrice: 99.99,
    );
  }

  /// Creates a list of test booths
  static List<Booth> createTestBooths(int count) {
    return List.generate(
      count,
      (index) => createTestBooth(
        localId: 'test-booth-$index',
        title: 'Test Booth $index',
      ),
    );
  }

  /// Creates a list of test items for a booth
  static List<Item> createTestItems(String boothLocalId, int count) {
    return List.generate(
      count,
      (index) => createTestItem(
        localId: 'test-item-$index',
        boothLocalId: boothLocalId,
        title: 'Test Item $index',
      ),
    );
  }
}

/// Common test matchers for ExpoScholar app
class ExpoScholarMatchers {
  /// Matches a booth with specific properties
  static Matcher isBoothWith({String? localId, String? title, bool? isSynced}) {
    return predicate<Booth>((booth) {
      if (localId != null && booth.localId != localId) return false;
      if (title != null && booth.title != title) return false;
      if (isSynced != null && booth.isSynced != isSynced) return false;
      return true;
    });
  }

  /// Matches an item with specific properties
  static Matcher isItemWith({
    String? localId,
    String? boothLocalId,
    String? title,
    double? unitPrice,
  }) {
    return predicate<Item>((item) {
      if (localId != null && item.localId != localId) return false;
      if (boothLocalId != null && item.boothLocalId != boothLocalId)
        return false;
      if (title != null && item.title != title) return false;
      if (unitPrice != null && item.unitPrice != unitPrice) return false;
      return true;
    });
  }
}

/// Test constants
class TestConstants {
  static const String testBoothId = 'test-booth-123';
  static const String testItemId = 'test-item-456';
  static const String testImagePath = '/test/path/image.jpg';
  static const String testTitle = 'Test Booth Title';
  static const String testItemTitle = 'Test Item Title';
  static const double testPrice = 99.99;
}
