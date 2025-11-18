import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Simple Tests', () {
    test('basic math test', () {
      expect(1 + 1, equals(2));
    });

    test('string test', () {
      expect('hello', equals('hello'));
    });

    test('list test', () {
      final list = [1, 2, 3];
      expect(list.length, equals(3));
      expect(list.first, equals(1));
    });
  });
}
