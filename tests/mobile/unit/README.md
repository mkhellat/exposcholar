# Mobile Unit Tests

This directory contains unit tests for Flutter mobile application components.
Unit tests validate individual Dart classes and functions in isolation, ensuring
that models, providers, utilities, and services function correctly without
external dependencies or UI components.

## Test Files

Unit tests are organized by component type:

- `test_models.dart`: Test data models, including serialization,
  deserialization, validation, and model methods. Verifies model behavior
  and data integrity for booth, item, and other data models.

- `test_providers.dart`: Test state management providers, including state
  changes, business logic, and provider interactions. Validates Provider
  pattern implementation and state management behavior.

- `test_utils.dart`: Test utility functions and helper classes. Validates
  utility functions, helper methods, and shared functionality used across
  the application.

- `test_services.dart`: Test service classes, including API communication,
  database operations, and external service integration. Verifies service
  layer functionality and error handling.

## Running Tests

Run mobile unit tests using Flutter's test runner:

```bash
# Run all unit tests
flutter test tests/mobile/unit/

# Run specific test file
flutter test tests/mobile/unit/test_models.dart

# Run specific test group
flutter test tests/mobile/unit/test_models.dart --name "Booth Model Tests"

# Run with coverage
flutter test --coverage tests/mobile/unit/
```

**Note:** Flutter test runner may encounter WebSocket connection issues in
some environments. If you see `WebSocketException` errors:

- Dart code tests work correctly (verified with `dart_test.dart`)
- Use `flutter analyze` to verify test file compilation
- Run the test verification script: `./tools/verify_tests.sh`
- For manual verification, run the app and test functionality interactively

## Test Structure

Each test file should follow this pattern:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:exposcholar/models/booth.dart';

void main() {
  group('Booth Model Tests', () {
    setUp(() {
      // Setup test data before each test
    });

    test('should create booth with required fields', () {
      // Arrange
      final booth = Booth(
        localId: 'test-booth-1',
        title: 'Test Booth',
        // ... other fields
      );

      // Act & Assert
      expect(booth.localId, equals('test-booth-1'));
      expect(booth.title, equals('Test Booth'));
    });

    test('should serialize booth to JSON', () {
      // Test JSON serialization
    });
  });
}
```

### Test Group Organization

- Use `group()` to organize related tests
- Group tests by component or functionality
- Use descriptive group names
- Nest groups for complex test organization

### Test Method Naming

- Use descriptive test names that clearly indicate what is being tested
- Follow the pattern: `should <action> <expected_result>`
- Example: `should create booth with required fields`
- Example: `should serialize booth to JSON correctly`

### Arrange-Act-Assert Pattern

Structure tests using the Arrange-Act-Assert pattern:

- Arrange: Set up test data and conditions
- Act: Execute the code being tested
- Assert: Verify the expected results using `expect()` statements

## Best Practices

### Test Isolation

- Each test should be independent and not rely on other tests
- Use `setUp()` and `tearDown()` for test data management
- Avoid sharing mutable state between tests
- Tests should be able to run in any order

### Test Data

- Use test data factories for consistent test data creation
- Create minimal test data necessary for the test
- Use descriptive variable names for test data
- Reuse test data factories from `test_config.dart`

### Assertions

- Use appropriate matchers for clarity (`equals`, `isTrue`, `isFalse`, etc.)
- Use custom matchers from `ExpoScholarMatchers` when available
- Provide descriptive assertion messages
- Test both positive and negative cases

### Mocking

- Mock external dependencies (APIs, databases, platform channels)
- Use Mockito for complex mocking scenarios
- Mock platform channels for tests requiring platform interactions
- Use test helpers from `test_helper.dart` for environment setup

### Test Environment

- Use `initializeTestEnvironment()` for tests requiring database or platform
  channels
- Use `cleanupTestEnvironment()` for proper test cleanup
- Configure sqflite_ffi for desktop/CI test environments
- Mock platform channels for consistent test execution

## Test Coverage

Aim for comprehensive test coverage:

- Test all public methods and functions
- Test error cases and exception handling
- Test edge cases and boundary conditions
- Test validation and constraint enforcement
- Test data transformation and serialization
- Test business logic and state management

## Integration with CI/CD

Unit tests are automatically run in CI/CD pipelines:

- Tests run on every commit and pull request
- Test failures block merges
- Coverage reports are generated automatically
- Test results are reported in CI/CD logs
- WebSocket issues are handled gracefully in CI environments

## Contributing

When adding new unit tests:

1. Follow Flutter testing conventions and best practices
2. Write tests before or alongside code changes
3. Ensure tests are isolated and independent
4. Use descriptive test names and clear structure
5. Use test data factories and custom matchers
6. Update this documentation if adding new test patterns
7. Run tests locally before submitting changes
8. Maintain or improve test coverage

For general test guidelines, see `../../README.md`. For test utilities and
helpers, see `../../../mobile/test/README.md`.

---

Copyright (C) 2025 ExpoScholar contributors.

This documentation is part of the ExpoScholar project, which is licensed
under the GNU General Public License v3.0 or later. See the LICENSE file
in the project root for full details.
