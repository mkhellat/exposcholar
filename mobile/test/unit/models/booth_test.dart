import 'package:flutter_test/flutter_test.dart';
import 'package:exposcholar/models/booth.dart';

void main() {
  group('Booth Model Tests', () {
    test('should create booth with required fields', () {
      // Arrange
      final now = DateTime(2024, 1, 1);
      final booth = Booth(
        localId: 'test-booth-1',
        title: 'Test Booth',
        imagePaths: const ['/path/to/image.jpg'],
        videoPaths: const [],
        createdAt: now,
        lastModified: now,
      );

      // Assert
      expect(booth.localId, equals('test-booth-1'));
      expect(booth.title, equals('Test Booth'));
      expect(booth.imagePaths, equals(['/path/to/image.jpg']));
      expect(booth.videoPaths, equals([]));
      expect(booth.isSynced, isFalse);
    });

    test('should convert booth to JSON correctly', () {
      // Arrange
      final now = DateTime(2024, 1, 1);
      final booth = Booth(
        localId: 'test-booth-1',
        title: 'Test Booth',
        imagePaths: const ['/path/to/image.jpg'],
        videoPaths: const [],
        createdAt: now,
        lastModified: now,
        notes: 'Test notes',
        address: '123 Test St',
        city: 'Test City',
        country: 'Test Country',
      );

      // Act
      final json = booth.toJson();

      // Assert
      expect(json['title'], equals('Test Booth'));
      expect(json['notes'], equals('Test notes'));
      expect(json['address'], equals('123 Test St'));
      expect(json['city'], equals('Test City'));
      expect(json['booth_number'], isNull);
      expect(json['hall'], isNull);
      expect(json['event_name'], isNull);
      expect(json['website'], isNull);
      expect(json['phone'], isNull);
    });

    test('should convert booth to map correctly', () {
      // Arrange
      final now = DateTime(2024, 1, 1);
      final booth = Booth(
        localId: 'test-booth-1',
        title: 'Test Booth',
        imagePaths: const ['/path/to/image.jpg'],
        videoPaths: const [],
        createdAt: now,
        lastModified: now,
        notes: 'Test notes',
        address: '123 Test St',
        city: 'Test City',
        country: 'Test Country',
      );

      // Act
      final map = booth.toMap();

      // Assert
      expect(map['localId'], equals('test-booth-1'));
      expect(map['title'], equals('Test Booth'));
      expect(map['imagePaths'], equals('/path/to/image.jpg'));
      expect(map['videoPaths'], equals(''));
      expect(map['notes'], equals('Test notes'));
      expect(map['address'], equals('123 Test St'));
      expect(map['city'], equals('Test City'));
      expect(map['country'], equals('Test Country'));
      expect(map['isSynced'], equals(0));
    });

    test('should create booth from map correctly', () {
      // Arrange
      final map = {
        'localId': 'test-booth-1',
        'title': 'Test Booth',
        'imagePaths': '/path/to/image.jpg',
        'videoPaths': '',
        'createdAt': '2024-01-01T00:00:00.000Z',
        'lastModified': '2024-01-01T00:00:00.000Z',
        'notes': 'Test notes',
        'address': '123 Test St',
        'city': 'Test City',
        'country': 'Test Country',
        'isSynced': 0,
      };

      // Act
      final booth = Booth.fromMap(map);

      // Assert
      expect(booth.localId, equals('test-booth-1'));
      expect(booth.title, equals('Test Booth'));
      expect(booth.imagePaths, equals(['/path/to/image.jpg']));
      expect(booth.videoPaths, equals([]));
      expect(booth.notes, equals('Test notes'));
      expect(booth.address, equals('123 Test St'));
      expect(booth.city, equals('Test City'));
      expect(booth.country, equals('Test Country'));
      expect(booth.isSynced, isFalse);
    });

    test('should handle empty image and video paths', () {
      // Arrange
      final now = DateTime(2024, 1, 1);
      final booth = Booth(
        localId: 'test-booth-1',
        title: 'Test Booth',
        imagePaths: const [],
        videoPaths: const [],
        createdAt: now,
        lastModified: now,
      );

      // Assert
      expect(booth.imagePaths, isEmpty);
      expect(booth.videoPaths, isEmpty);
      expect(booth.primaryImagePath, equals(''));
      expect(booth.primaryVideoPath, equals(''));
    });

    test('should handle primary image and video indices', () {
      // Arrange
      final now = DateTime(2024, 1, 1);
      final booth = Booth(
        localId: 'test-booth-1',
        title: 'Test Booth',
        imagePaths: const ['/path/to/image1.jpg', '/path/to/image2.jpg'],
        videoPaths: const ['/path/to/video1.mp4', '/path/to/video2.mp4'],
        primaryImageIndex: 1,
        primaryVideoIndex: 0,
        createdAt: now,
        lastModified: now,
      );

      // Assert
      expect(booth.primaryImagePath, equals('/path/to/image2.jpg'));
      expect(booth.primaryVideoPath, equals('/path/to/video1.mp4'));
    });

    test('should copy booth with new values', () {
      // Arrange
      final now = DateTime(2024, 1, 1);
      final originalBooth = Booth(
        localId: 'test-booth-1',
        title: 'Original Title',
        imagePaths: const ['/path/to/image.jpg'],
        videoPaths: const [],
        createdAt: now,
        lastModified: now,
      );

      // Act
      final updatedBooth = originalBooth.copyWith(
        title: 'Updated Title',
        notes: 'Updated notes',
      );

      // Assert
      expect(updatedBooth.localId, equals('test-booth-1'));
      expect(updatedBooth.title, equals('Updated Title'));
      expect(updatedBooth.notes, equals('Updated notes'));
      expect(updatedBooth.imagePaths, equals(['/path/to/image.jpg']));
    });
  });
}