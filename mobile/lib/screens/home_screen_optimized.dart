// UI screen: Home Screen Optimized
//    Copyright (C) 2025 ExpoScholar contributors
//
//    This program is free software; you can redistribute it and/or
//    modify it under the terms of the GNU General Public License as
//    published by the Free Software Foundation; either version 3, or
//    (at your option) any later version.
//
//    This program is distributed in the hope that it will be useful,
//    but WITHOUT ANY WARRANTY; without even the implied warranty of
//    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
//    General Public License for more details.
//
//    You should have received a copy of the GNU General Public License
//    along with this program; if not, write to the Free Software
//    Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//    02111-1307, USA.
//
//    See also https://www.gnu.org/licenses/gpl.html
//
//    IMPORTANT: This software includes additional non-commercial use
//    restrictions. See the LICENSE file for complete terms.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../providers/booth_provider.dart';
import '../providers/item_provider.dart';
import '../providers/sync_provider.dart';
import '../theme/optimized_theme.dart';
// ignore: unused_import
import '../widgets/global_sync_dialog.dart';
import '../widgets/responsive_status.dart';
import 'booth_list_screen.dart';
import 'capture_screen.dart';
import 'settings_screen.dart';

/// Optimized home screen for the ExpoScholar application.
///
/// This screen provides the main navigation interface with:
/// - Bottom navigation bar for switching between main screens
/// - Sync status indicator in the app bar
/// - Manual sync functionality
/// - Responsive design optimizations
/// - Performance-optimized theme usage
class HomeScreenOptimized extends StatefulWidget {
  /// Creates a new [HomeScreenOptimized].
  const HomeScreenOptimized({super.key});

  @override
  State<HomeScreenOptimized> createState() => _HomeScreenOptimizedState();
}

class _HomeScreenOptimizedState extends State<HomeScreenOptimized> {
  final List<Widget> _screens = [
    const BoothListScreen(),
    const CaptureScreen(),
    const SettingsScreen(),
  ];

  @override
  // ignore: prefer_expression_function_bodies
  Widget build(final BuildContext context) {
    return Consumer2<AppProvider, SyncProvider>(
      builder: (
        final context,
        final appProvider,
        final syncProvider,
        final child,
      )
      // ignore: prefer_expression_function_bodies
      {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              'ExpoScholar',
              style: TextStyle(
                fontSize: OptimizedTheme.getResponsiveFontSize(context, 20),
                color: Colors.white,
              ),
            ),
            actions: [
              // Sync status indicator with responsive sizing
              ResponsiveStatus(
                isOnline: syncProvider.isOnline,
                status: syncProvider.syncStatus,
                compact: true,
              ),
              // Manual sync button with pending items indication
              if (syncProvider.isOnline)
                LayoutBuilder(
                  // ignore: prefer_expression_function_bodies
                  builder: (final context, final constraints) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: IconButton(
                        icon: const Icon(Icons.sync, size: 22),
                        onPressed: syncProvider.isSyncing
                            ? null
                            : () async {
                                // Show sync dialog
                                if (context.mounted) {
                                  // ignore: unawaited_futures
                                  showDialog(
                                    context: context,
                                    barrierDismissible: false,
                                    builder: (final context) =>
                                        GlobalSyncDialog(
                                      onSyncComplete: () async {
                                        // Reload booths and items after sync
                                        if (context.mounted) {
                                          await context
                                              .read<BoothProvider>()
                                              .loadBooths();
                                          // ignore: use_build_context_synchronously
                                          await context
                                              .read<ItemProvider>()
                                              .loadItems();
                                        }
                                      },
                                    ),
                                  );
                                }
                              },
                        tooltip: 'Sync Data',
                        padding: const EdgeInsets.all(8),
                        visualDensity: VisualDensity.compact,
                      ),
                    );
                  },
                ),
            ],
          ),
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: _screens[appProvider.currentIndex],
          ),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: appProvider.currentIndex,
            onTap: appProvider.setCurrentIndex,
            type: BottomNavigationBarType.fixed,
            backgroundColor: Theme.of(context).cardColor,
            selectedItemColor: OptimizedTheme.primaryColor,
            unselectedItemColor: Colors.grey,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.photo_library),
                label: 'Booths',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.camera_alt, semanticLabel: 'Capture'),
                label: 'Capture',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.settings),
                label: 'Settings',
              ),
            ],
          ),
        );
      },
    );
  }
}
