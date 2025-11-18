import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:media_kit/media_kit.dart';
import 'package:provider/provider.dart';

import 'providers/app_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/booth_provider.dart';
import 'providers/item_provider.dart';
import 'providers/server_config_provider.dart';
import 'providers/sync_provider.dart';
import 'screens/home_screen_optimized.dart';
import 'theme/app_theme.dart';
import 'utils/database_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize MediaKit (required for video playback)
  MediaKit.ensureInitialized();

  // Initialize database
  await DatabaseHelper.instance.database;

  runApp(const ExpoScholarApp());
}

/// Main application widget for ExpoScholar.
class ExpoScholarApp extends StatefulWidget {
  /// Creates the main application widget.
  const ExpoScholarApp({super.key});

  @override
  State<ExpoScholarApp> createState() => _ExpoScholarAppState();
}

/// State class for the main application widget.
class _ExpoScholarAppState extends State<ExpoScholarApp> {
  bool _providersAttached = false;

  @override
  Widget build(final BuildContext context) => MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (final _) => AppProvider()),
        ChangeNotifierProvider(create: (final _) => BoothProvider()),
        ChangeNotifierProvider(create: (final _) => ItemProvider()),
        ChangeNotifierProvider(create: (final _) => ServerConfigProvider()),
        ChangeNotifierProvider(create: (final _) => SyncProvider()),
        ChangeNotifierProvider(create: (final _) => AuthProvider()),
      ],
      child: Consumer4<
          AppProvider, AuthProvider, SyncProvider, ServerConfigProvider>(
        builder: (
          final context,
          final appProvider,
          final auth,
          final sync,
          final serverConfig,
          final _,
        ) {
          // Attach providers only once after MultiProvider is built
          if (!_providersAttached) {
            SchedulerBinding.instance.addPostFrameCallback((final _) {
              auth.attachServerConfig(serverConfig);
              sync
                ..attachAuth(auth)
                ..attachServerConfig(serverConfig);
              _providersAttached = true;
            });
          }

          return MaterialApp(
            title: 'ExpoScholar',
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: appProvider.isDarkMode
                ? ThemeMode.dark
                : ThemeMode.light,
            home: const HomeScreenOptimized(),
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
}
