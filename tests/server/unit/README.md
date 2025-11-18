# Server Unit Tests

This directory contains unit tests for Django server components. Unit tests
validate individual components in isolation, ensuring that models, views, forms,
utilities, and serializers function correctly without external dependencies.

## Test Files

Unit tests are organized by component type:

- `test_models.py`: Test Django models, including model methods, validation,
  relationships, and database operations. Verifies model behavior and data
  integrity.

- `test_views.py`: Test Django views, including request handling, response
  generation, authentication, and authorization. Validates view logic and
  HTTP response behavior.

- `test_forms.py`: Test Django forms, including form validation, field
  behavior, and form submission. Verifies form data processing and error
  handling.

- `test_utils.py`: Test utility functions and helper classes. Validates
  utility functions, helper methods, and shared functionality.

- `test_serializers.py`: Test Django REST Framework serializers, including
  data serialization, deserialization, validation, and field behavior.
  Verifies API data transformation.

## Running Tests

Run server unit tests using Django's test runner:

```bash
# Run all unit tests
python manage.py test tests.server.unit

# Run specific test file
python manage.py test tests.server.unit.test_models

# Run specific test class
python manage.py test tests.server.unit.test_models.UserModelTest

# Run specific test method
python manage.py test tests.server.unit.test_models.UserModelTest.test_user_creation

# Run with coverage
python manage.py test tests.server.unit --coverage
```

**Note:** Ensure the Django virtual environment is activated before running
tests. Activate with: `source .venv/bin/activate` (or equivalent for your
environment).

## Test Structure

Each test file should follow this pattern:

```python
from django.test import TestCase
from apps.accounts.models import User, SubscriptionPlan

class UserModelTest(TestCase):
    def setUp(self):
        """Set up test data before each test method."""
        # Setup test data
        pass
    
    def test_user_creation(self):
        """Test user creation with valid data."""
        # Test user creation
        pass
    
    def test_user_str_representation(self):
        """Test string representation of user object."""
        # Test string representation
        pass
```

### Test Class Organization

- Use descriptive class names that indicate what is being tested
- Group related tests in the same test class
- Use `setUp()` method for common test data setup
- Use `tearDown()` method if cleanup is required
- Follow Django TestCase conventions

### Test Method Naming

- Use descriptive method names starting with `test_`
- Method names should clearly indicate what is being tested
- Follow the pattern: `test_<component>_<action>_<expected_result>`
- Example: `test_user_creation_with_valid_email`

## Best Practices

### Test Isolation

- Each test should be independent and not rely on other tests
- Use `setUp()` to create fresh test data for each test
- Avoid sharing state between tests
- Tests should be able to run in any order

### Test Data

- Use factories or fixtures for consistent test data
- Create minimal test data necessary for the test
- Use descriptive variable names for test data
- Avoid hardcoding values that may change

### Assertions

- Use appropriate assertion methods for clarity
- Provide descriptive assertion messages
- Test both positive and negative cases
- Verify edge cases and boundary conditions

### Mocking

- Mock external dependencies (APIs, file systems, etc.)
- Use Django's test client for HTTP requests
- Mock database queries when testing business logic
- Avoid mocking the code under test

## Test Coverage

Aim for comprehensive test coverage:

- Test all public methods and functions
- Test error cases and exception handling
- Test edge cases and boundary conditions
- Test validation and constraint enforcement
- Test data transformation and serialization

## Integration with CI/CD

Unit tests are automatically run in CI/CD pipelines:

- Tests run on every commit and pull request
- Test failures block merges
- Coverage reports are generated automatically
- Test results are reported in CI/CD logs

## Contributing

When adding new unit tests:

1. Follow Django testing conventions and best practices
2. Write tests before or alongside code changes
3. Ensure tests are isolated and independent
4. Use descriptive test names and clear structure
5. Update this documentation if adding new test patterns
6. Run tests locally before submitting changes
7. Maintain or improve test coverage

For general test guidelines, see `../../README.md`.

---

Copyright (C) 2025 ExpoScholar contributors.

This documentation is part of the ExpoScholar project, which is licensed
under the GNU General Public License v3.0 or later. See the LICENSE file
in the project root for full details.
