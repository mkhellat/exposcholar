# ExpoScholar Mobile Application

**Status:** active development  
**License:** GNU GPLv3-or-later (see repository root)

ExpoScholar Mobile is a Flutter-based cross-platform application that
provides offline-capable exhibition booth and item management for the
ExpoScholar platform. It integrates with the ExpoScholar Django server
to synchronize data when connectivity is available while maintaining
full functionality in offline mode.

---

## Table of Contents

1. [Project Goals](#project-goals)
2. [Architecture Overview](#architecture-overview)
3. [Directory Layout](#directory-layout)
4. [System Requirements](#system-requirements)
5. [Quick Start](#quick-start)
6. [Configuration](#configuration)
7. [Core Components](#core-components)
8. [State Management](#state-management)
9. [Data Persistence](#data-persistence)
10. [Synchronization](#synchronization)
11. [Media Handling](#media-handling)
12. [Build System](#build-system)
13. [Testing](#testing)
14. [Deployment](#deployment)
15. [Security](#security)
16. [Troubleshooting](#troubleshooting)
17. [Contributing](#contributing)

---

## Project Goals

ExpoScholar Mobile enables field workers to capture exhibition booth
and item data in offline environments, with automatic synchronization
when network connectivity is restored. The application prioritizes:

- **Offline-First Architecture**: Full functionality without network
  connectivity
- **Data Integrity**: Reliable synchronization with conflict resolution
- **Media Management**: Efficient photo and video capture with
  compression
- **Cross-Platform Compatibility**: Consistent behavior on Android
  and iOS
- **Code Quality**: Zero analyzer issues, comprehensive linting,
  enterprise-grade standards

---

## Architecture Overview

The application follows a layered architecture pattern:

```
┌─────────────────────────────────────────┐
│         Presentation Layer              │
│  (Screens, Widgets, Theme)              │
└─────────────────────────────────────────┘
                    │
┌─────────────────────────────────────────┐
│      State Management Layer             │
│  (Providers: App, Auth, Booth, Item,    │
│   Sync, ServerConfig)                   │
└─────────────────────────────────────────┘
                    │
┌─────────────────────────────────────────┐
│         Business Logic Layer            │
│  (Models, Services, Utilities)          │
└─────────────────────────────────────────┘
                    │
┌─────────────────────────────────────────┐
│         Data Access Layer               │
│  (DatabaseHelper, Network Clients)      │
└─────────────────────────────────────────┘
```

### Key Design Principles

- **Provider Pattern**: State management using Flutter's Provider
  package for reactive UI updates
- **Repository Pattern**: Data access abstraction through
  DatabaseHelper
- **Offline-First**: Local SQLite database as source of truth
- **Progressive Sync**: Incremental synchronization with progress
  tracking
- **Type Safety**: Strong typing throughout with null safety

---

## Directory Layout

```
mobile/
├── lib/                          # Application source code
│   ├── main.dart                 # Application entry point
│   ├── models/                   # Data models
│   │   ├── booth.dart            # Booth entity model
│   │   ├── item.dart             # Item entity model
│   │   └── country.dart          # Country model
│   ├── providers/                # State management
│   │   ├── app_provider.dart     # Global app state
│   │   ├── auth_provider.dart    # Authentication state
│   │   ├── booth_provider.dart   # Booth operations
│   │   ├── item_provider.dart    # Item operations
│   │   ├── sync_provider.dart    # Synchronization logic
│   │   └── server_config_provider.dart  # Server configuration
│   ├── screens/                  # UI screens
│   │   ├── home_screen_optimized.dart   # Main navigation
│   │   ├── booth_list_screen.dart       # Booth gallery
│   │   ├── booth_form_screen.dart      # Booth creation
│   │   ├── booth_edit_screen.dart       # Booth editing
│   │   ├── booth_detail_screen.dart     # Booth details
│   │   ├── item_form_screen.dart       # Item creation
│   │   ├── item_edit_screen.dart        # Item editing
│   │   ├── item_detail_screen.dart     # Item details
│   │   ├── capture_screen.dart         # Media capture
│   │   ├── image_gallery_screen.dart    # Image gallery
│   │   ├── video_player_screen.dart    # Video playback
│   │   └── settings_screen.dart        # App settings
│   ├── widgets/                  # Reusable widgets
│   │   ├── booth_sync_dialog.dart      # Booth sync dialog
│   │   ├── global_sync_dialog.dart     # Global sync dialog
│   │   ├── video_compression_dialog.dart  # Video compression UI
│   │   ├── responsive_status.dart      # Status indicators
│   │   └── debug_log_screen.dart       # Debug logging UI
│   ├── utils/                    # Utility functions
│   │   ├── database_helper.dart        # SQLite operations
│   │   ├── logger.dart                 # Logging utility
│   │   ├── jwt_decoder.dart            # JWT token decoding
│   │   ├── device_utils.dart           # Device capabilities
│   │   ├── camera_emulation.dart       # Camera emulation
│   │   ├── video_compression_helper.dart  # Video compression
│   │   ├── video_info_helper.dart      # Video metadata
│   │   ├── video_thumbnail_helper.dart  # Video thumbnails
│   │   ├── data_export_helper.dart     # Data export
│   │   ├── data_import_helper.dart     # Data import
│   │   └── data_cleanup_helper.dart    # Data cleanup
│   ├── theme/                    # Theming
│   │   ├── app_theme.dart              # Main theme
│   │   └── optimized_theme.dart        # Optimized theme
│   └── constants/                # Constants
│       └── countries.dart             # Country list
├── android/                      # Android platform code
│   ├── app/                      # Android application
│   │   ├── build.gradle.kts     # App build configuration
│   │   └── src/main/             # Android source
│   ├── build.gradle.kts          # Project build config
│   ├── settings.gradle.kts       # Gradle settings
│   └── gradle/                   # Gradle wrapper
├── ios/                          # iOS platform code
│   ├── Runner/                   # iOS application
│   ├── Runner.xcodeproj/         # Xcode project
│   └── Runner.xcworkspace/       # Xcode workspace
├── assets/                       # Static assets
│   ├── images/                   # Image assets
│   └── fonts/                    # Font files
├── test/                         # Test suite
├── tools/                        # Development tools
├── pubspec.yaml                  # Dart dependencies
├── analysis_options.yaml         # Linter configuration
└── README.md                     # This file
```

---

## System Requirements

### Development Environment

- **Flutter SDK**: 3.38.3 or later
- **Dart SDK**: 3.0.0 or later (bundled with Flutter)
- **Java Development Kit**: OpenJDK 17 (LTS)
- **Android SDK**: 36 (Android 14)
- **Android NDK**: 27.0.12077973
- **Android Studio**: Latest stable (for Android development)
- **Xcode**: Latest stable (for iOS development, macOS only)
- **Gradle**: 8.14.3 (managed via wrapper)

### Target Platforms

- **Android**: Minimum SDK 24 (Android 7.0), Target SDK 36
- **iOS**: iOS 12.0 or later

### Hardware Requirements (for testing)

- Physical device or emulator/simulator
- Camera (for photo/video capture)
- Network connectivity (for synchronization)

---

## Quick Start

### 1. Prerequisites Installation

Install Flutter SDK following the official documentation:
https://flutter.dev/docs/get-started/install

Verify installation:
```bash
flutter doctor
```

### 2. Clone and Setup

```bash
cd mobile
flutter pub get
```

### 3. Configure Server Connection

The application supports user-configurable server URLs through the
Settings screen. For development, default URLs are:

- **Android Emulator**: `http://10.0.2.2:8000`
- **iOS Simulator**: `http://localhost:8000`
- **Physical Device**: Use your development machine's IP address

Configuration can be changed in-app via Settings → Server
Configuration.

### 4. Run the Application

```bash
# Debug mode
flutter run

# Release mode (Android)
flutter run --release

# Specific device
flutter run -d <device-id>
```

---

## Configuration

### Server Configuration

Server URL and API path can be configured through the application
settings interface. The configuration is persisted using
SharedPreferences and validated before use.

**Configuration Options:**
- Server base URL (supports HTTP/HTTPS, domain names, IPv4/IPv6)
- API path (default: `/api/v1`)
- Connection testing before save

**Programmatic Configuration:**
See `lib/providers/server_config_provider.dart` for default values
and validation logic.

### Build Configuration

**Android** (`android/app/build.gradle.kts`):
- `compileSdk`: 36
- `minSdk`: 24 (required by FFmpeg Kit)
- `targetSdk`: Flutter default
- `ndkVersion`: 27.0.12077973
- Java compatibility: 17

**iOS** (`ios/Runner.xcodeproj`):
- Minimum deployment: iOS 12.0
- Swift version: As per Flutter requirements

### Code Analysis

Linting rules are defined in `analysis_options.yaml` with 80+
comprehensive rules covering:
- Performance optimizations
- Security best practices
- Code quality standards
- Style consistency

Run analysis:
```bash
flutter analyze
```

Enhanced analysis script:
```bash
./tools/analyze_enhanced.sh comprehensive
```

---

## Core Components

### Data Models

**Booth Model** (`lib/models/booth.dart`):
- Exhibition booth entity with location, event, and contact
  information
- Supports multiple images and videos with primary selection
- Tracks sync status and pending operations
- Contact information fields matching Django backend

**Item Model** (`lib/models/item.dart`):
- Product/item entity associated with booths
- Dimensions, pricing, and packaging information
- Multiple images with primary selection
- Sync status tracking

**Country Model** (`lib/models/country.dart`):
- Country reference data from server
- Used for dropdown selections

### State Management Providers

**AppProvider** (`lib/providers/app_provider.dart`):
- Global application state
- Navigation index management
- Theme mode (light/dark)

**AuthProvider** (`lib/providers/auth_provider.dart`):
- JWT token management
- Login/logout operations
- Token refresh handling
- Expiration tracking

**BoothProvider** (`lib/providers/booth_provider.dart`):
- Booth CRUD operations
- Camera integration for photos/videos
- Gallery image selection
- Media file management

**ItemProvider** (`lib/providers/item_provider.dart`):
- Item CRUD operations
- Camera integration for item photos
- Booth-item relationship management

**SyncProvider** (`lib/providers/sync_provider.dart`):
- Data synchronization with server
- Connectivity monitoring
- Progress tracking
- Wake lock management
- Lifecycle-aware sync cancellation

**ServerConfigProvider** (`lib/providers/server_config_provider.dart`):
- Server URL configuration
- API path management
- Connection testing
- Persistent storage

---

## State Management

The application uses the Provider pattern for state management,
following Flutter best practices:

### Provider Hierarchy

```
MultiProvider
├── AppProvider          # Global app state
├── AuthProvider         # Authentication
├── BoothProvider       # Booth operations
├── ItemProvider        # Item operations
├── ServerConfigProvider # Server configuration
└── SyncProvider        # Synchronization
```

### State Flow

1. **User Action** → Provider method call
2. **Provider** → Updates internal state
3. **Provider** → Calls `notifyListeners()`
4. **Consumer Widgets** → Rebuild with new state

### Provider Dependencies

- `SyncProvider` depends on `AuthProvider` and
  `ServerConfigProvider`
- Providers are attached post-initialization to avoid circular
  dependencies

---

## Data Persistence

### SQLite Database

The application uses SQLite via the `sqflite` package for local
data storage.

**Database Schema:**
- `booths` table: Booth information and metadata
- `items` table: Item data with foreign key to booths
- Both tables track sync status, timestamps, and media paths

**Database Helper** (`lib/utils/database_helper.dart`):
- Singleton pattern for database access
- Schema versioning with migration support
- CRUD operations for booths and items
- Sync status tracking methods
- Media path management

**Database Location:**
- Android: `app_data_dir/databases/exposcholar.db`
- iOS: `Documents/exposcholar.db`

### Media Storage

**Storage Locations:**
- Booth images: `app_data_dir/booth_images/`
- Booth videos: `app_data_dir/booth_videos/`
- Item images: `app_data_dir/item_images/`

**Media Management:**
- Files are copied to app-specific directories
- Unique filenames using timestamps
- Media paths stored as comma-separated strings in database
- Cleanup handled by `DataCleanupHelper`

### SharedPreferences

Used for:
- Server configuration persistence
- User preferences
- App settings

---

## Synchronization

### Sync Architecture

Synchronization follows an offline-first approach:

1. **Local Changes**: Stored immediately in SQLite
2. **Connectivity Detection**: Monitored via `connectivity_plus`
3. **Automatic Sync**: Triggered when online and authenticated
4. **Manual Sync**: User-initiated via sync button
5. **Progress Tracking**: Real-time progress with byte-level tracking

### Sync Process

**Booth Synchronization:**
1. Identify booths needing sync (unsynced or with pending changes)
2. For new booths: Send all media files
3. For existing booths: Send only new/deleted media
4. Upload booth data and media via multipart/form-data
5. Receive server ID and update local database
6. Sync associated items

**Item Synchronization:**
1. Identify items needing sync
2. Upload item data and new images
3. Receive server ID and update local database

### Sync Features

- **Progress Tracking**: File-level and overall progress
- **Wake Lock**: Prevents screen lock during sync
- **Lifecycle Awareness**: Cancels sync on app background
- **Retry Logic**: Automatic retry on connection errors
- **Token Refresh**: Automatic JWT refresh on 401 errors
- **Conflict Resolution**: Server-side conflict handling

### Sync Status

Possible states:
- `pending`: Changes waiting to sync
- `synced`: Successfully synchronized
- `error`: Sync failed
- `deleted_on_server`: Entity deleted on server

---

## Media Handling

### Photo Capture

- **Camera Integration**: Native camera via `image_picker`
- **Gallery Selection**: Multiple image selection
- **Image Processing**: Automatic resizing (max 1200x800 for booths,
  800x800 for items)
- **Compression**: 85% quality JPEG
- **Storage**: App-specific directories

### Video Capture

- **Camera Recording**: Native video capture
- **Duration Limit**: 5 minutes maximum
- **Compression**: FFmpeg-based compression (80-90% size reduction)
- **Quality Presets**: High, medium, balanced, spaceSaver
- **Resolution**: Scaled to 720p maintaining aspect ratio
- **Playback**: MediaKit (VLC-based) player

### Video Compression

**Compression Helper** (`lib/utils/video_compression_helper.dart`):
- Uses `ffmpeg_kit_flutter_new` package
- Adaptive compression based on preset
- Progress callbacks during compression
- Metadata extraction (duration, resolution, bitrate)

**Compression Presets:**
- `high`: Maximum quality, larger file size
- `medium`: Balanced quality/size
- `balanced`: Good quality, moderate compression
- `spaceSaver`: Maximum compression, acceptable quality

---

## Build System

### Flutter Build Commands

```bash
# Debug build (Android)
flutter build apk --debug

# Release build (Android)
flutter build apk --release

# App Bundle (Android)
flutter build appbundle --release

# iOS build
flutter build ios --release
```

### Gradle Configuration

**Project-level** (`android/build.gradle.kts`):
- Custom build directory configuration
- Repository definitions

**App-level** (`android/app/build.gradle.kts`):
- Android application configuration
- Signing configuration
- Flutter plugin integration

### Build Variants

The application supports standard Android build variants:
- `debug`: Development builds with debugging enabled
- `release`: Production builds with optimizations

### Code Obfuscation

Production builds support code obfuscation for security:

```bash
flutter build apk --release --obfuscate --split-debug-info=<directory>
```

Debug symbols are stored separately for crash analysis while
protecting source code in production.

---

## Testing

### Test Structure

```
test/
├── unit/              # Unit tests
├── widget/            # Widget tests
└── integration/        # Integration tests
```

### Running Tests

```bash
# All tests
flutter test

# Specific test file
flutter test test/unit/booth_provider_test.dart

# With coverage
flutter test --coverage
```

### Test Coverage

The test suite covers:
- Provider state management
- Database operations
- Model serialization
- Utility functions

---

## Deployment

### Android Deployment

1. **Configure Signing**:
   - Create `android/key.properties` (see
     `key.properties.example`)
   - Add keystore file path and credentials

2. **Build Release APK**:
   ```bash
   flutter build apk --release
   ```

3. **Build App Bundle**:
   ```bash
   flutter build appbundle --release
   ```

4. **Upload to Play Store**: Use Google Play Console

### iOS Deployment

1. **Configure Signing**: Set up in Xcode
2. **Build Archive**: Use Xcode or `flutter build ios`
3. **Upload to App Store**: Use Xcode Organizer or
   `altool`

### Debug Symbols

For production builds with obfuscation, debug symbols are stored
separately. Ensure symbols are archived for crash analysis.

---

## Security

### Authentication

- **JWT Tokens**: Secure token-based authentication
- **Token Storage**: In-memory only (not persisted)
- **Token Refresh**: Automatic refresh before expiration
- **Token Validation**: Expiration checking and warnings

### Data Protection

- **Local Database**: SQLite with app-specific storage
- **Media Files**: Stored in app-specific directories
- **SharedPreferences**: Used only for non-sensitive configuration

### Network Security

- **HTTPS Support**: Validated server URLs support HTTPS
- **Certificate Validation**: Standard TLS certificate validation
- **Input Validation**: Server URL and API path validation

### Code Security

- **Obfuscation**: Production builds support code obfuscation
- **Debug Symbols**: Separated from production builds
- **No Hardcoded Secrets**: All sensitive data from configuration

---

## Troubleshooting

### Common Issues

**1. Build Failures**

```bash
# Clean build artifacts
flutter clean
flutter pub get
flutter run
```

**2. Java Version Conflicts**

Ensure Java 17 is installed and configured:
```bash
java --version  # Should show Java 17
```

**3. Android SDK Issues**

Verify Android SDK and NDK are properly installed:
```bash
flutter doctor -v
```

**4. Camera Permissions**

- Android: Check app permissions in device settings
- iOS: Verify Info.plist includes camera usage description

**5. Sync Failures**

- Verify server URL configuration
- Check network connectivity
- Review server logs for errors
- Ensure authentication token is valid

**6. Database Migration Issues**

If schema changes cause issues:
```bash
# Clear app data and reinstall
# Or implement database migration in DatabaseHelper
```

### Debug Logging

Enable debug logging:
```bash
flutter run --debug
```

Logs are output via `Logger` utility with categorized prefixes
for easy filtering.

---

## Contributing

### Code Standards

1. **Follow Flutter Style Guide**: Use `dart format`
2. **Run Analysis**: Ensure `flutter analyze` passes
3. **Write Tests**: Add tests for new functionality
4. **Update Documentation**: Keep README and code comments
   current
5. **Cross-Platform Testing**: Test on both Android and iOS

### Development Workflow

1. Create feature branch
2. Implement changes
3. Run enhanced analysis: `./tools/analyze_enhanced.sh comprehensive`
4. Write/update tests
5. Update documentation
6. Submit pull request

### Enhanced Analysis

The project includes an enhanced analysis script with
comprehensive checks:

```bash
./tools/analyze_enhanced.sh comprehensive  # Full analysis
./tools/analyze_enhanced.sh performance    # Performance focus
./tools/analyze_enhanced.sh security       # Security focus
./tools/analyze_enhanced.sh fix           # Auto-fix issues
```

---

## License

Copyright (C) 2025 ExpoScholar contributors

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program.  If not, see <https://www.gnu.org/licenses/>.

**IMPORTANT: Additional Restrictions**

This software includes additional restrictions beyond standard GPLv3.
These restrictions limit usage to non-commercial educational purposes
and prohibit redistribution. See the LICENSE file for the complete
"ADDITIONAL RESTRICTIONS - NON-COMMERCIAL USE" section.

This license does NOT qualify as an open source license under the
Open Source Definition due to the non-commercial restrictions.

---

## Additional Resources

### Project Documentation

- **Server Integration**: See `../server/README.md` for Django
  server documentation
- **API Documentation**: See `../docs/api/` for API integration
  guides
- **Development Guides**: See `../docs/development/` for
  development documentation

### External Resources

- **Flutter Documentation**: https://flutter.dev/docs
- **Dart Language Tour**: https://dart.dev/guides/language/language-tour
- **Provider Package**: https://pub.dev/packages/provider
- **SQLite (sqflite)**: https://pub.dev/packages/sqflite

---

## Support

For technical support, bug reports, or feature requests, please
refer to the main ExpoScholar project documentation or contact
the project maintainers through the repository issue tracker.
