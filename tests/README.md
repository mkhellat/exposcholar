# Tests Directory

This directory contains all test files for the ExpoScholar project, organized by
component and test type. The test suite provides comprehensive coverage for
server components, mobile application, and integration scenarios.

## Directory Structure

```
tests/
├── server/              # Django server tests
│   ├── unit/            # Unit tests
│   ├── integration/     # Integration tests
│   ├── api/             # API endpoint tests
│   └── fixtures/        # Test fixtures and data
├── mobile/             # Flutter mobile tests
│   ├── unit/            # Unit tests
│   ├── widget/          # Widget tests
│   ├── integration/     # Integration tests
│   └── fixtures/        # Test fixtures and data
├── integration/          # End-to-end tests
│   ├── api/             # API integration tests
│   ├── mobile/          # Mobile app integration tests
│   └── web/             # Web interface integration tests
└── README.md            # This file
```

## Test Types

### Server Tests

Server tests validate Django server components and functionality:

- Unit Tests: Test individual Django models, views, utilities, and serializers
  in isolation. Verify model methods, view logic, form validation, and utility
  functions.

- Integration Tests: Test Django app interactions and database operations.
  Validate component integration, data flow, and system behavior.

- API Tests: Test REST API endpoints and serializers. Validate request/response
  handling, authentication, authorization, and data serialization.

- Fixtures: Test data and mock objects for consistent test execution. Provide
  reusable test data for various test scenarios.

### Mobile Tests

Mobile tests validate Flutter mobile application components:

- Unit Tests: Test individual Dart classes and functions. Verify model
  serialization, provider logic, utility functions, and service classes.

- Widget Tests: Test Flutter UI components. Validate widget rendering, user
  interactions, and UI behavior.

- Integration Tests: Test app flows and user interactions. Validate complete
  workflows, navigation, and end-to-end user scenarios.

- Fixtures: Test data and mock objects for mobile tests. Provide consistent
  test data and mock implementations.

### Integration Tests

Integration tests validate cross-component and end-to-end functionality:

- API Integration: Test server-mobile API communication. Validate API
  endpoints, data synchronization, and communication protocols.

- Mobile Integration: Test mobile app with real server. Validate complete
  mobile-server workflows and real-world scenarios.

- Web Integration: Test web interface functionality. Validate web UI
  components, user interactions, and web-specific features.

## Running Tests

### Server Tests

Run Django server tests using the following commands:

```bash
# Run all server tests
make test-server

# Run specific test file
cd server && source .venv/bin/activate
python manage.py test apps.accounts.tests

# Run with coverage
python manage.py test --coverage
```

For detailed server test documentation, see `server/unit/README.md`.

### Mobile Tests

Run Flutter mobile tests using the following commands:

```bash
# Run all mobile tests
make test-mobile

# Run specific test file
cd mobile
flutter test test/unit/booth_test.dart

# Run with coverage
flutter test --coverage
```

**Note:** Flutter test runner may encounter WebSocket connection issues in
some environments. If you see `WebSocketException` errors:

- Dart code tests work correctly (verified with `dart_test.dart`)
- Flutter widget tests may need manual verification
- To test Flutter widgets manually:
  1. Run the app: `flutter run`
  2. Navigate through the UI to verify functionality
  3. Check for runtime errors in the console

For detailed mobile test documentation, see `mobile/unit/README.md`.

### Integration Tests

Run integration tests using the following commands:

```bash
# Run API integration tests
cd tests/integration/api
python test_api_integration.py

# Run mobile integration tests
cd tests/integration/mobile
flutter test integration_test/
```

## Test Data

### Fixtures

Test fixtures provide consistent test data across test executions:

- Server: Use Django fixtures for consistent test data. Fixtures are stored
  in `server/fixtures/` and loaded using Django's fixture loading mechanism.

- Mobile: Use mock data and test doubles. Mock objects and test data factories
  are provided in test utilities.

- Integration: Use real data or realistic test data. Integration tests may
  use actual database records or realistic test scenarios.

### Test Database

Test databases are isolated from production data:

- Server: Uses separate test database. Django automatically creates and
  destroys test databases for each test run.

- Mobile: Uses in-memory database for tests. SQLite in-memory databases
  provide fast, isolated test execution.

- Integration: Uses dedicated test environment. Integration tests use
  separate test databases and test configurations.

## Best Practices

Follow these best practices when writing and maintaining tests:

1. Test Isolation: Each test should be independent and not rely on other
   tests. Tests should be able to run in any order without affecting each
   other.

2. Clear Naming: Use descriptive test names that clearly indicate what is
   being tested. Test names should follow the pattern: `test_<what>_<condition>_<expected_result>`.

3. Arrange-Act-Assert: Structure tests clearly with three phases:
   - Arrange: Set up test data and conditions
   - Act: Execute the code being tested
   - Assert: Verify the expected results

4. Mock External Dependencies: Don't rely on external services or network
   connections in unit tests. Use mocks and stubs to isolate the code under
   test.

5. Test Edge Cases: Include boundary conditions, error cases, and edge
   cases in test coverage. Test both positive and negative scenarios.

6. Maintain Test Data: Keep fixtures up to date with schema changes and
   application updates. Ensure test data reflects realistic scenarios.

7. Fast Execution: Keep tests fast and efficient. Avoid unnecessary setup,
   use appropriate test doubles, and optimize test execution time.

## Test Automation

Tests can be run automatically using the project's build system:

- Server: Django test suite integrated with project Makefile. Run with
  `make test-server` or directly with Django's test runner.

- Mobile: Flutter test suite integrated with project Makefile. Run with
  `make test-mobile` or directly with Flutter's test runner.

- Integration: End-to-end test suite for cross-component testing. Run
  integration tests separately from unit tests.

- Coverage: Code coverage reporting available for both server and mobile
  tests. Generate coverage reports to identify untested code.

- Quality Gates: Minimum coverage requirements enforced in CI/CD pipelines.
  Maintain high test coverage to ensure code quality.

## Contributing

When adding new tests:

1. Follow GNU coding standards and project conventions
2. Write tests before or alongside code changes
3. Ensure tests are isolated and independent
4. Use descriptive test names and clear structure
5. Update relevant documentation
6. Maintain test fixtures and test data
7. Run tests locally before submitting changes

For test-specific guidelines, see the README files in respective test
directories (`server/unit/README.md`, `mobile/unit/README.md`).

---

Copyright (C) 2025 ExpoScholar contributors.

This documentation is part of the ExpoScholar project, which is licensed
under the GNU General Public License v3.0 or later. See the LICENSE file
in the project root for full details.
