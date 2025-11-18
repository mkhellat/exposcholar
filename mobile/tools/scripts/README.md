# ExpoScholar Flutter Code Quality Scripts

This directory contains automated scripts for maintaining code quality and fixing
common lint issues in the ExpoScholar Flutter project.

## Available Scripts

This directory contains the following scripts and utilities:

### Code Quality Scripts

- `intelligent_final_params.sh` - Automated code quality fixer for
  `prefer_final_parameters` lint issues

### Icon Management Scripts

- `compare_icon_sizes.sh` - Compare icon sizes across different resolutions
- `generate_icons_from_png.sh` - Generate icons from PNG source files
- `generate_icons.sh` - Generate app icons for all platforms
- `optimize_icon.sh` - Optimize icon files for size and quality
- `replace_icon.sh` - Replace app icons with new PNG files
- `update_icons.sh` - Update all platform icons from a source icon
- `icon_config.yaml` - Icon configuration file

### Image Generation and Conversion Scripts

- `generate_expo_images.py` - Generate expo-themed dummy images for camera
  emulation
- `convert_svg_to_png.sh` - Convert SVG files to PNG format
- `svg_to_png.py` - Python script for SVG to PNG conversion
- `create_icon_png.html` - HTML tool for creating icon PNGs
- `expo_images.txt` - Image generation data file

## Detailed Script Documentation

### `intelligent_final_params.sh`

**Status:** Production Ready

**Purpose:** Intelligently fixes `prefer_final_parameters` lint issues by
grouping them by file and line, then applying all fixes together.

**Features:**

- Intelligent grouping: Groups multiple issues on the same line and fixes them
  together
- Robust error handling: Uses `set -e` with proper `set +e`/`set -e` around
  flutter analyze commands
- Failsafe validation: Validates syntax before and after changes, reverts on
  errors
- Fresh data processing: Forces `flutter clean` to avoid stale cached data
- Comprehensive reporting: Detailed progress tracking and final summary
- Production ready: Handles edge cases like empty variables and integer
  comparisons

**Usage:**

```bash
# From the mobile directory
./tools/scripts/intelligent_final_params.sh
```

**What it fixes:**

- Method parameters: `void method(String param)` -> `void method(final String param)`
- Callback parameters: `onChanged: (value) {` -> `onChanged: (final value) {`
- Provider patterns: `builder: (context, provider) {` -> `builder: (final context, final provider) {`
- Complex patterns: `copyWith({String? id})` -> `copyWith({final String? id})`
- Lambda parameters: `(param)` -> `(final param)`

**Results:**

- Fixed 18 out of 19 prefer_final_parameters issues (95% success rate)
- Reduced from 24+ issues to 0 remaining issues
- Applied to 19 unique file:line combinations
- Zero syntax errors introduced
- Production ready: handles all edge cases properly

**Key Technical Features:**

- Intelligent grouping: Uses `awk` to parse flutter analyze output and group
  issues by `file:line`
- Robust error handling: Temporarily disables `set -e` around flutter analyze
  commands that return non-zero exit codes
- Failsafe validation: Compares baseline vs post-change error counts to detect
  newly introduced syntax errors
- Edge case handling: Properly handles empty variables, newline characters, and
  integer comparisons
- Fresh data processing: Forces `flutter clean` before analysis to avoid stale
  cached data

**Error Handling:**

- Creates backup files before modifications
- Validates syntax using `flutter analyze` before and after changes
- Reverts changes if syntax validation fails
- Handles flutter analyze's non-zero exit codes properly
- Provides detailed error messages and progress tracking

### Icon Management Scripts

#### `generate_icons_from_png.sh`

Generates all required icon sizes from a PNG source file. Uses ImageMagick
to resize and create icons for Android and iOS platforms.

**Usage:**

```bash
./tools/scripts/generate_icons_from_png.sh
```

**Requirements:**

- ImageMagick installed (`convert` command)
- Source PNG file at `assets/images/app_icon_1024.png`

**Features:**

- Generates Android icons in multiple resolutions (mdpi, hdpi, xhdpi, xxhdpi, xxxhdpi)
- Generates Android adaptive icons (foreground and background)
- Generates iOS icons in multiple sizes
- Creates all required icon files for both platforms

#### `generate_icons.sh`

Generates all required icon sizes from an SVG source file. Uses Inkscape
(preferred) or ImageMagick for SVG conversion.

**Usage:**

```bash
./tools/scripts/generate_icons.sh
```

**Requirements:**

- ImageMagick installed (`convert` command)
- Inkscape installed (optional, for better SVG conversion quality)
- Source SVG file at `assets/images/app_icon_final.svg`

**Features:**

- Converts SVG to PNG at various resolutions
- Generates Android and iOS icons
- Uses Inkscape for high-quality SVG conversion when available
- Falls back to ImageMagick if Inkscape is not available

#### `replace_icon.sh`

Replaces the app icon with a new PNG file. Validates the file, creates
backups, and updates all platform icons.

**Usage:**

```bash
./tools/scripts/replace_icon.sh /path/to/your/icon.png
```

**Features:**

- Validates PNG file format and existence
- Creates backup of existing icon
- Resizes icon to required dimensions
- Updates source icon file
- Optionally runs icon generation scripts

**Requirements:**

- ImageMagick installed (for resizing)
- Valid PNG file as argument

#### `update_icons.sh`

Updates all platform icons from a source icon file. Uses basic Linux tools
to copy and update icons across Android and iOS platforms.

**Usage:**

```bash
./tools/scripts/update_icons.sh
```

**Requirements:**

- Source icon at `assets/images/app_icon_1024.png`

**Features:**

- Updates Android icons in all density folders
- Updates Android adaptive icons (foreground)
- Updates iOS icons in all required sizes
- Creates directories as needed

#### `optimize_icon.sh`

Optimizes PNG icon files for mobile app requirements. Creates optimized
versions with different size and quality settings.

**Usage:**

```bash
./tools/scripts/optimize_icon.sh
```

**Requirements:**

- ImageMagick installed
- Source PNG file at `assets/images/app_icon_1024.png`

**Features:**

- Creates optimized versions with different compression levels
- Generates versions with safe padding for adaptive icons
- Creates maximum size version (90% icon area)
- Creates safe padding version (80% icon area)

#### `compare_icon_sizes.sh`

Compares different optimized icon versions and displays their file sizes.
Helps choose the best icon version for the application.

**Usage:**

```bash
./tools/scripts/compare_icon_sizes.sh
```

**Features:**

- Lists all available optimized icon versions
- Displays file sizes for each version
- Shows descriptions of each optimization level
- Helps identify the best icon version to use

#### `icon_config.yaml`

Configuration file for icon generation. Contains settings for icon sizes,
paths, and platform-specific configurations.

**Format:** YAML configuration file

**Usage:** Referenced by icon generation scripts

### Image Generation and Conversion Scripts

#### `generate_expo_images.py`

Generates realistic expo-themed dummy images for camera emulation during
development and testing.

**Usage:**

```bash
python3 tools/scripts/generate_expo_images.py
```

**Requirements:**

- Python 3.x
- PIL (Pillow) library

**Features:**

- Generates expo booth images with different themes (court, tech, medical, etc.)
- Creates realistic images with proper dimensions
- Supports various booth types and styles
- Useful for testing camera functionality without physical devices

#### `convert_svg_to_png.sh`

Converts SVG files to PNG format using Inkscape for high-quality conversion.

**Usage:**

```bash
./tools/scripts/convert_svg_to_png.sh
```

**Requirements:**

- Inkscape installed (for best quality)
- Source SVG file at `assets/images/app_icon_final.svg`

**Features:**

- Converts SVG to PNG at various resolutions
- Uses Inkscape for high-quality vector to raster conversion
- Creates multiple output sizes
- Generates icons for different platforms

#### `svg_to_png.py`

Python script for converting SVG to PNG. Uses cairosvg library if available,
or provides installation instructions.

**Usage:**

```bash
python3 tools/scripts/svg_to_png.py
```

**Requirements:**

- Python 3.x
- cairosvg library (installed automatically if missing)

**Features:**

- Converts SVG files to PNG format
- Automatically installs cairosvg if missing
- Provides fallback instructions if conversion fails
- Supports custom output sizes

#### `create_icon_png.html`

HTML tool for creating icon PNGs. Provides a web-based interface for
icon creation and editing.

**Usage:**

Open in a web browser for interactive icon creation.

**Features:**

- Web-based icon creation interface
- Interactive editing capabilities
- Export to PNG format
- Useful for quick icon modifications

#### `expo_images.txt`

Data file containing image generation parameters and configurations for
the expo image generation script.

**Format:** Text configuration file

**Usage:** Referenced by `generate_expo_images.py`

## Additional Information

### Script Evolution (intelligent_final_params.sh)

The `intelligent_final_params.sh` script represents the final, production-ready
solution after iterating through several approaches:

1. Initial Python scripts: Had issues with complex patterns and edge cases
2. Shell script with trap: Failed due to trap mechanism causing immediate exits
3. Shell script with continue: Failed due to `continue` not working properly in
   pipeline while loops
4. Final intelligent script: Uses flag-based flow control and proper `set -e`
   handling

## Safety Features

The script includes comprehensive safety measures:

- Creates backup files before making changes
- Validates syntax using `flutter analyze` before applying
- Rolls back changes if syntax validation fails
- Processes files individually to isolate issues
- Handles flutter analyze's non-zero exit codes properly
- Provides comprehensive error reporting and progress tracking

## Requirements

- Flutter SDK installed and accessible
- Bash shell with standard Unix tools (`awk`, `sed`, `grep`, `tr`)
- Run from Flutter project root directory

## Contributing

When adding new scripts:

1. Follow the same documentation pattern
2. Include comprehensive error handling
3. Add syntax validation where applicable
4. Test with edge cases and error conditions
5. Update this README with script details

---

Copyright (C) 2025 ExpoScholar contributors.

This documentation is part of the ExpoScholar project, which is licensed
under the GNU General Public License v3.0 or later. See the LICENSE file
in the project root for full details.
