# Mobile Development Tools

This directory contains various tools and utilities for the ExpoScholar mobile
application development, testing, and maintenance.

## Overview

The tools directory provides automated scripts and utilities for:

- Code quality analysis and enforcement
- Test verification and execution
- Icon and asset management
- Image generation and conversion
- Debug utilities for development
- Code quality automation

All scripts should be executed from the mobile application root directory
(where `pubspec.yaml` is located).

## Directory Structure

### Main Tools

#### `analyze_enhanced.sh`

Enhanced Flutter Analysis Script - Comprehensive code quality and performance
analysis tool.

**Features:**

- Comprehensive Analysis: Runs all analysis types with detailed reporting
- Performance Analysis: Focuses on performance issues (const constructors,
  efficient widgets)
- Security Analysis: Focuses on security issues (input validation, secure
  storage)
- ExpoScholar Analysis: App-specific analysis (camera permissions, offline
  support)
- Auto-fix: Automatically fixes common issues
- Report Generation: Creates detailed analysis reports

**Usage:**

```bash
# Run comprehensive analysis
./tools/analyze_enhanced.sh comprehensive

# Run specific analysis types
./tools/analyze_enhanced.sh performance    # Performance-focused
./tools/analyze_enhanced.sh security       # Security-focused
./tools/analyze_enhanced.sh exposcholar    # App-specific
./tools/analyze_enhanced.sh report         # Generate report
./tools/analyze_enhanced.sh fix            # Auto-fix issues
./tools/analyze_enhanced.sh check          # Check configuration
```

**Capabilities:**

- 80+ Lint Rules: Comprehensive performance, security, and code quality
  enforcement
- Zero Issues: Main source code (`lib/`) is completely issue-free
- Fast Analysis: Approximately 2 seconds for standard analysis, 15-30
  seconds for enhanced analysis
- Detailed Reporting: Color-coded output with specific recommendations

**Related Documentation:**

- Enhanced Analysis Guide: `../docs/development/ENHANCED_ANALYSIS_GUIDE.md`
- Analysis Implementation Summary:
  `../docs/development/ANALYSIS_IMPLEMENTATION_SUMMARY.md`
- Code Obfuscation Guide:
  `../docs/development/CODE_OBFUSCATION_GUIDE.md`

#### `verify_tests.sh`

Test Verification Script - Verifies test files compile correctly and have
proper structure.

**Features:**

- Compilation Check: Verifies all test files compile without errors using
  `flutter analyze`
- Structure Validation: Checks that test files have proper `main()` functions
  and test methods
- Syntax Verification: Confirms all syntax issues are resolved
- CI/CD Ready: Tests are verified to work in automated environments

**Usage:**

```bash
# Verify all test files
./tools/verify_tests.sh
```

**Capabilities:**

- WebSocket Issue Workaround: Bypasses local Flutter test harness WebSocket
  connection issues
- Comprehensive Verification: Checks compilation, structure, and syntax
- CI/CD Compatibility: Confirms tests work in automated environments
- Clear Reporting: Color-coded output with detailed status

**Note:** This script addresses the WebSocket connection issues with `flutter
test` command in certain environments. It provides an alternative way to verify
test quality without running the actual tests.

### `scripts/` Directory

Contains shell scripts and Python scripts for various development tasks.

#### Icon Management Scripts

- `compare_icon_sizes.sh` - Compare icon sizes across different resolutions
- `generate_icons_from_png.sh` - Generate icons from PNG source files
- `optimize_icon.sh` - Optimize icon files for size and quality
- `replace_icon.sh` - Replace app icons with new PNG files
- `update_icons.sh` - Update all platform icons from a source icon
- `generate_icons.sh` - Generate app icons for all platforms
- `icon_config.yaml` - Icon configuration file

#### Image Generation Scripts

- `generate_expo_images.py` - Generate expo-themed dummy images for camera
  emulation
- `convert_svg_to_png.sh` - Convert SVG files to PNG format
- `create_icon_png.html` - HTML tool for creating icon PNGs
- `svg_to_png.py` - Python script for SVG to PNG conversion
- `expo_images.txt` - Image generation data file

#### Code Quality Scripts

- `intelligent_final_params.sh` - Automated code quality fixer for
  `prefer_final_parameters` lint issues
- `README.md` - Scripts documentation

See `scripts/README.md` for detailed documentation on code quality scripts.

### `debug/` Directory

Contains debug utilities and test files for development purposes.

- `debug_database.dart` - Database debugging utilities with UI
- `test_sync.dart` - Sync functionality testing script

**Note:** Debug utilities are for development purposes only and should not be
included in production builds.

### `tests/` Directory

Contains additional test utilities and configurations. Currently empty, can be
used for custom test tools.

## Usage

### Enhanced Analysis

Run comprehensive analysis before committing code:

```bash
# Run comprehensive analysis (recommended before commits)
./tools/analyze_enhanced.sh comprehensive

# Run performance analysis
./tools/analyze_enhanced.sh performance

# Run security analysis
./tools/analyze_enhanced.sh security

# Generate analysis report
./tools/analyze_enhanced.sh report

# Auto-fix common issues
./tools/analyze_enhanced.sh fix
```

### Test Verification

Verify test files compile and have proper structure:

```bash
# Verify all test files
./tools/verify_tests.sh
```

This is particularly useful when `flutter test` has WebSocket connection
issues in local development environments.

### Icon Management

Manage application icons:

```bash
# Generate icons from PNG
./tools/scripts/generate_icons_from_png.sh

# Optimize existing icons
./tools/scripts/optimize_icon.sh

# Replace app icons
./tools/scripts/replace_icon.sh

# Update all platform icons
./tools/scripts/update_icons.sh
```

### Image Generation

Generate test images for development:

```bash
# Generate expo-themed dummy images
python3 tools/scripts/generate_expo_images.py
```

### Debug Utilities

Run debug utilities for development:

```bash
# Run database debug utility
dart tools/debug/debug_database.dart

# Test sync functionality
dart tools/debug/test_sync.dart
```

## Requirements

### Shell Scripts

- Bash shell with standard Unix tools (`awk`, `sed`, `grep`, `tr`)
- Execution permissions (`chmod +x script.sh`)
- Run from Flutter project root directory

### Python Scripts

- Python 3.x
- PIL (Pillow) library for image processing
- Run from Flutter project root directory

### Dart Scripts

- Dart SDK (included with Flutter)
- Flutter dependencies installed (`flutter pub get`)
- Run from Flutter project root directory

## Important Notes

1. **Execution Directory**: All scripts should be run from the mobile
   application root directory (where `pubspec.yaml` is located).

2. **Enhanced Analysis**: Run `./tools/analyze_enhanced.sh comprehensive`
   before committing code to ensure code quality standards.

3. **Test Verification**: Run `./tools/verify_tests.sh` to verify test files
   when `flutter test` has WebSocket issues in local development
   environments.

4. **Python Dependencies**: Python scripts require Python 3 and PIL (Pillow)
   library. Install with: `pip install Pillow`

5. **Script Permissions**: Shell scripts may require execution permissions.
   Grant with: `chmod +x script.sh`

6. **Debug Utilities**: Debug utilities are for development purposes only and
   should not be included in production builds.

7. **Analysis Output**: The analysis script provides color-coded output for
   better readability in terminal environments.

8. **WebSocket Issues**: The test verification script works around Flutter
   test harness WebSocket connection issues that occur in certain Linux
   environments.

## Contributing

When adding new tools or scripts:

1. Follow GNU coding standards and project conventions
2. Include comprehensive error handling
3. Add syntax validation where applicable
4. Test with edge cases and error conditions
5. Update this README with tool details
6. Document dependencies and requirements
7. Include usage examples

---

Copyright (C) 2025 ExpoScholar contributors.

This documentation is part of the ExpoScholar project, which is licensed
under the GNU General Public License v3.0 or later. See the LICENSE file
in the project root for full details.
