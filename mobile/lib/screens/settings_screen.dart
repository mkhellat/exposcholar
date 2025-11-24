// UI screen: Settings Screen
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

import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/booth_provider.dart';
import '../providers/item_provider.dart';
import '../providers/server_config_provider.dart';
import '../providers/sync_provider.dart';
import '../utils/data_cleanup_helper.dart';
import '../utils/data_export_helper.dart';
import '../utils/data_import_helper.dart';
import '../utils/logger.dart';
import '../widgets/debug_log_screen.dart';

/// A screen for managing app settings and preferences.
///
/// This screen provides:
/// - Account authentication (login/logout)
/// - Data synchronization controls
/// - App settings (dark mode, etc.)
/// - Data management (clear all data)
/// - App information
class SettingsScreen extends StatefulWidget {
  /// Creates a new [SettingsScreen].
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    // Refresh sync status when settings screen is opened
    WidgetsBinding.instance.addPostFrameCallback((final _) async {
      final syncProvider = Provider.of<SyncProvider>(context, listen: false);
      await syncProvider.refreshSyncStatus();
    });
  }

  @override
  Widget build(final BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          // Account Section
          _buildSectionHeader('Account'),
          Consumer2<AuthProvider, SyncProvider>(
            builder: (final context, final auth, final sync, final _) {
              final isLoggedIn = auth.accessToken != null;
              
              // Build session info if logged in
              String subtitle = isLoggedIn ? 'Tap to sign out' : 
              'Authenticate to sync data';
              
              if (isLoggedIn) {
                // Try to get time remaining from token
                final remaining = auth.timeRemaining;
                
                if (remaining != null) {
                  // Token expiration parsed successfully
                  if (remaining.inSeconds > 0) {
                    // Show time remaining
                    if (remaining.inDays > 0) {
                      subtitle = 'Session expires in '
                          '${remaining.inDays}d ${remaining.inHours % 24}h';
                    } else if (remaining.inHours > 0) {
                      subtitle = 'Session expires in '
                      '${remaining.inHours}h ${remaining.inMinutes % 60}m';
                    } else if (remaining.inMinutes > 0) {
                      subtitle = 'Session expires in ${remaining.inMinutes}m';
                    } else {
                      subtitle = 'Session expires in less than 1 minute';
                    }
                  } else {
                    // Token expired
                    subtitle = 'Session expired - please sign in again';
                  }
                } else {
                  // Token parsing failed or no expiration info
                  // Show when user signed in (last sync time) as fallback
                  final lastSync = sync.lastSyncTime;
                  if (lastSync != null) {
                    final timeAgo = DateTime.now().difference(lastSync);
                    if (timeAgo.inDays > 0) {
                      subtitle = 'Last sync ${timeAgo.inDays} days ago';
                    } else if (timeAgo.inHours > 0) {
                      subtitle = 'Last sync ${timeAgo.inHours} hours ago';
                    } else if (timeAgo.inMinutes > 0) {
                      subtitle = 'Last sync ${timeAgo.inMinutes} minutes ago';
                    } else {
                      subtitle = 'Signed in - active';
                    }
                  } else {
                    subtitle = 'Signed in - session active';
                  }
                }
              }
              
              return ListTile(
                leading: Icon(
                  isLoggedIn 
                    ? (auth.tokenWillExpireSoon ? Icons.warning : Icons.person)
                    : Icons.login,
                  color: isLoggedIn && auth.tokenWillExpireSoon 
                      ? Colors.orange 
                      : null,
                ),
                title: Text(isLoggedIn ? 'Logged In' : 'Sign In'),
                subtitle: Text(subtitle),
                onTap: () async {
                  if (isLoggedIn) {
                    // Show confirmation dialog before logout
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (final context) => AlertDialog(
                        title: const Text('Confirm Sign Out'),
                        content: const Text(
                          'Are you sure you want to sign out? This will '
                          'disconnect you from the server and you will need to '
                          'sign in again to sync your data.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.red,
                            ),
                            child: const Text('Sign Out'),
                          ),
                        ],
                      ),
                    );
                    
                    if (confirmed ?? false) {
                      auth.logout();
                      sync.authToken = null;
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Logged out')),
                        );
                      }
                    }
                  } else {
                    await _showLoginDialog(context);
                  }
                },
                trailing: isLoggedIn
                    ? const Icon(Icons.logout)
                    : const Icon(Icons.arrow_forward_ios, size: 16),
                  );
            },
          ),
          
          // Session Warning (if expiring soon)
          Consumer<AuthProvider>(
            builder: (final context, final auth, final _) {
              if (auth.accessToken != null && 
                  auth.shouldWarnAboutTokenExpiration) {
                final remaining = auth.timeRemaining;
                if (remaining != null) {
                  return Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.orange.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning,
                          color: Colors.orange,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            remaining.inDays > 0
                              ? 'Session expires in '
                                  '${remaining.inDays}d '
                                  '${remaining.inHours % 24}h. '
                                  'Consider signing in again before starting '
                                  'a long sync.'
                              : remaining.inHours > 0
                                ? 'Session expires in '
                                    '${remaining.inHours}h '
                                    '${remaining.inMinutes % 60}m. '
                                    'Consider signing in again before a '
                                    'long sync.'
                                : 'Session expires in ${remaining.inMinutes}m. '
                                    'Sign in again before starting a sync.',
                            style: TextStyle(
                              color: Colors.orange.shade700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }
              }
              return const SizedBox.shrink();
            },
          ),

          // Sync Section
          _buildSectionHeader('Data Synchronization'),

          Consumer<SyncProvider>(
            builder: (final context, final syncProvider, final child) =>
                Column(
                children: [
                  // Connection status
                  ListTile(
                    leading: Icon(
                      syncProvider.isOnline ? Icons.wifi : Icons.wifi_off,
                      color: syncProvider.isOnline ? Colors.green : Colors.grey,
                    ),
                    title: const Text('Connection Status'),
                    subtitle: Text(syncProvider.syncStatus),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: syncProvider.isOnline
                            ? Colors.green
                            : Colors.grey,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        syncProvider.isOnline ? 'Online' : 'Offline',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),

                  // Expandable Sync Status widget
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _ExpandableSyncStatus(
                      syncProvider: syncProvider,
                      onSync: () async {
                        await syncProvider.manualSync();
                        if (context.mounted) {
                          await context.read<BoothProvider>().loadBooths();
                          // ignore: use_build_context_synchronously
                          await context.read<ItemProvider>().loadItems();
                        }
                      },
                    ),
                  ),
                ],
              ),
          ),

          const Divider(),

          // Server Configuration Section
          _buildSectionHeader('Server Configuration'),
          
          const ServerConfigurationWidget(),

          const Divider(),

          // App Settings Section
          _buildSectionHeader('App Settings'),

          Consumer<AppProvider>(
            builder: (final context, final appProvider, final child) =>
                Column(
                children: [
                  // Dark mode toggle
                  SwitchListTile(
                    title: const Text('Dark Mode'),
                    subtitle: const Text('Use dark theme'),
                    value: appProvider.isDarkMode,
                    onChanged: (final value) => appProvider.toggleDarkMode(),
                    secondary: const Icon(Icons.dark_mode),
                  ),
                ],
              ),
          ),

          const Divider(),

          // Debug Section (only in debug mode)
          if (kDebugMode) ...[
            _buildSectionHeader('Debug Tools'),
            ListTile(
              leading: const Icon(Icons.bug_report, color: Colors.purple),
              title: const Text('View Debug Logs'),
              subtitle: const Text('View detailed application logs'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (final _) => const DebugLogScreen(),
                  ),
                );
              },
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            ),
            const Divider(),
          ],

          // About Section
          _buildSectionHeader('About'),

          FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (final context, final snapshot) => ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Version'),
              subtitle: Text(
                snapshot.hasData 
                    ? '${snapshot.data!.version}+${snapshot.data!.buildNumber}'
                    : 'Loading...',
              ),
            ),
          ),

          const ListTile(
            leading: Icon(Icons.description_outlined),
            title: Text('Description'),
            subtitle: Text(
              'Professional exhibition booth and item management '
              'with offline capabilities',
            ),
          ),

          const SizedBox(height: 32),

          // Data Management
          _buildSectionHeader('Data Management'),

          // Export Data
          ListTile(
            leading: const Icon(Icons.file_download, color: Colors.blue),
            title: const Text('Export All Data'),
            subtitle: const Text('Create backup ZIP (choose location)'),
            onTap: () => _showExportDialog(context),
          ),

          // Import Data
          ListTile(
            leading: const Icon(Icons.file_upload, color: Colors.green),
            title: const Text('Import Data'),
            subtitle: const Text('Restore from backup ZIP (erases existing)'),
            onTap: () => _showImportDialog(context),
          ),

          ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.red),
            title: const Text('Clear All Data'),
            subtitle: const Text('Delete all local data (cannot be undone)'),
            onTap: () => _showClearDataDialog(context),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );

  Widget _buildSectionHeader(final String title) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.blue,
        ),
      ),
    );

  Future<void> _showExportDialog(final BuildContext context) async {
    // Choose destination directory
    final targetPath = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Choose export destination',
    );
    if (targetPath == null) return;

    final targetDir = Directory(targetPath);

    // Show progress dialog
    if (!context.mounted) return;
    // ignore: unawaited_futures
    showDialog(
      context: context,
      barrierDismissible: false,
      // ignore: prefer_expression_function_bodies
      builder: (final BuildContext dialogContext) {
        return _ExportProgressDialog(
          targetDir: targetDir,
          onComplete: (final File? file, final String? error) {
            if (!dialogContext.mounted) return;
            Navigator.pop(dialogContext);
            if (!context.mounted) return;
            if (error != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Export failed: $error'),
                  backgroundColor: Colors.red,
                ),
              );
            } else if (file != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Exported to ${file.path}'),
                ),
              );
            }
          },
        );
      },
    );
  }

  Future<void> _showImportDialog(final BuildContext context) async {
    final zip = await DataImportHelper.pickBackupZip();
    if (zip == null) return;

    // Validate backup and show summary
    try {
      final info = await DataImportHelper.validateBackupZip(zipFile: zip);
      if (!context.mounted) return;
      final manifest = info['manifest'] as Map<String, dynamic>;
      final boothCount = manifest['boothCount'] ?? '?';
      final itemCount = manifest['itemCount'] ?? '?';
      final exportDate = manifest['exportDate'] ?? '';

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (final BuildContext dialogContext) => AlertDialog(
          title: const Text('Import Data'),
          content: Text(
            'This will ERASE existing local data and restore from backup.\n\n'
            'Backup details:\n'
            '- Booths: $boothCount\n'
            '- Items: $itemCount\n'
            '- Date: $exportDate\n\n'
            'Proceed?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Erase & Import'),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;

      // Progress dialog
      // ignore: unawaited_futures
      showDialog(
        context: context,
        barrierDismissible: false,
        // ignore: prefer_expression_function_bodies
        builder: (final BuildContext dialogContext) {
          return _ImportProgressDialog(
            zipFile: zip,
            onComplete: (final String? error) {
              if (!dialogContext.mounted) return;
              Navigator.pop(dialogContext);
              if (!context.mounted) return;
              if (error != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Import failed: $error'),
                    backgroundColor: Colors.red,
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Import completed')),
                );
              }
            },
          );
        },
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Invalid backup: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showClearDataDialog(final BuildContext context) {
    showDialog(
      context: context,
      builder: (final context) => AlertDialog(
        title: const Text('Clear All Data'),
        content: const Text(
          'This will permanently delete:\n'
          '• All booths and items from database\n'
          '• All images and videos from storage\n'
          '• All app cache files\n'
          '• All app settings and preferences\n\n'
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _clearAllData(context);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Clear All Data'),
          ),
        ],
      ),
    );
  }

  Future<void> _clearAllData(final BuildContext context) async {
    // Show loading indicator with proper context management
    if (!context.mounted) return;
    
    Logger.debug('🗑️ [CLEAR DATA] Starting clear all data process...');
    
    // ✅ FIX: Progress dialog with step indicators
    final ValueNotifier<String> stepNotifier =
        ValueNotifier<String>('Preparing...');
    
    // Store original context for error handling
    final BuildContext originalContext = context;
    
    // Use a completer to track when dialog is shown and get its context
    final Completer<BuildContext> dialogContextCompleter =
        Completer<BuildContext>();
    
    // Show dialog asynchronously
    unawaited(showDialog(
      context: context,
      barrierDismissible: false,
      builder: (final dialogCtx) {
        Logger.debug('🗑️ [CLEAR DATA] Dialog builder called, context stored');
        // Complete the completer with the dialog context
        if (!dialogContextCompleter.isCompleted) {
          dialogContextCompleter.complete(dialogCtx);
        }
        return ValueListenableBuilder<String>(
          valueListenable: stepNotifier,
          builder: (final context, final step, final _) => AlertDialog(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 24),
                Text(
                  step,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      },
    ),);
    
    // Wait for dialog context to be available (dialog must be shown)
    final BuildContext dialogContext =
        await dialogContextCompleter.future;
    Logger.debug(
      '🗑️ [CLEAR DATA] Dialog context received, waiting for frame...',
    );
    
    // Wait for dialog to be fully rendered (next frame)
    await SchedulerBinding.instance.endOfFrame;
    Logger.debug('🗑️ [CLEAR DATA] Dialog should be fully rendered now');

    int deletedCount = 0;
    bool hasError = false;
    String? errorMessage;

    try {
      Logger.debug('🗑️ [CLEAR DATA] Getting providers...');
      // Get providers - check context is still valid after async gap
      if (!originalContext.mounted) {
        Logger.debug('⚠️ [CLEAR DATA] Context no longer mounted, aborting');
        return;
      }
      final boothProvider =
          Provider.of<BoothProvider>(originalContext, listen: false);
      final itemProvider =
          Provider.of<ItemProvider>(originalContext, listen: false);
      final syncProvider =
          Provider.of<SyncProvider>(originalContext, listen: false);

      // Step 1: Clear database records
      Logger.debug('🗑️ [CLEAR DATA] Step 1: Clearing database records...');
      if (originalContext.mounted) {
        try {
          stepNotifier.value = 'Clearing booths from database...';
          Logger.debug('🗑️ [CLEAR DATA] Clearing booths...');
          await boothProvider.clearAllBooths();
          Logger.debug('🗑️ [CLEAR DATA] Booths cleared successfully');
        } catch (e) {
          Logger.debug('❌ [CLEAR DATA] Error clearing booths: $e');
          hasError = true;
          errorMessage = 'Failed to clear booths: $e';
          rethrow;
        }
      }
      
      if (originalContext.mounted) {
        try {
          stepNotifier.value = 'Clearing items from database...';
          Logger.debug('🗑️ [CLEAR DATA] Clearing items...');
          await itemProvider.clearAllItems();
          Logger.debug('🗑️ [CLEAR DATA] Items cleared successfully');
        } catch (e) {
          Logger.debug('❌ [CLEAR DATA] Error clearing items: $e');
          hasError = true;
          errorMessage = 'Failed to clear items: $e';
          rethrow;
        }
      }
      
      if (originalContext.mounted) {
        try {
          stepNotifier.value = 'Resetting sync status...';
          Logger.debug('🗑️ [CLEAR DATA] Resetting sync status...');
          syncProvider.resetSyncStatus();
          Logger.debug('🗑️ [CLEAR DATA] Sync status reset successfully');
        } catch (e) {
          Logger.debug('❌ [CLEAR DATA] Error resetting sync status: $e');
          // Non-critical, continue
        }
      }

      // Step 2: Perform comprehensive file cleanup with progress updates
      Logger.debug('🗑️ [CLEAR DATA] Step 2: Deleting media files...');
      if (originalContext.mounted) {
        stepNotifier.value = 'Deleting media files...';
      }
      
      // Delete media files with progress
      try {
        final Directory appDir = await getApplicationDocumentsDirectory();
        Logger.debug('🗑️ [CLEAR DATA] App directory: ${appDir.path}');
        final directoriesToDelete = [
          '${appDir.path}/booth_images',
          '${appDir.path}/booth_videos',
          '${appDir.path}/item_images',
        ];
        
        for (final dirPath in directoriesToDelete) {
          if (!originalContext.mounted) {
            Logger.debug(
              '🗑️ [CLEAR DATA] Context no longer mounted, stopping',
            );
            break;
          }
          Logger.debug('🗑️ [CLEAR DATA] Processing directory: $dirPath');
          final Directory dir = Directory(dirPath);
          if (await dir.exists()) {
            Logger.debug('🗑️ [CLEAR DATA] Directory exists, listing files...');
            await for (final entity in dir.list(recursive: true)) {
              if (!originalContext.mounted) break;
              if (entity is File) {
                try {
                  await entity.delete();
                  deletedCount++;
                  Logger.debug(
                    '🗑️ [CLEAR DATA] Deleted file #$deletedCount: '
                    '${entity.path}',
                  );
                  // Update step message every 10 files for feedback
                  if (deletedCount % 10 == 0 && originalContext.mounted) {
                    stepNotifier.value =
                        'Deleting media files... ($deletedCount files)';
                  }
                } catch (e) {
                  Logger.debug(
                    '⚠️ [CLEAR DATA] Error deleting file ${entity.path}: $e',
                  );
                  // Continue with other files
                }
              }
            }
            try {
              await dir.delete(recursive: true);
              Logger.debug('🗑️ [CLEAR DATA] Deleted directory: $dirPath');
            } catch (e) {
              Logger.debug(
                '⚠️ [CLEAR DATA] Error deleting directory $dirPath: $e',
              );
              // Directory might not be empty, continue
            }
          } else {
            Logger.debug(
              '🗑️ [CLEAR DATA] Directory does not exist: $dirPath',
            );
          }
        }
        Logger.debug(
          '🗑️ [CLEAR DATA] Media deletion complete: $deletedCount files',
        );
      } catch (e) {
        Logger.debug('❌ [CLEAR DATA] Error deleting media files: $e');
        hasError = true;
        errorMessage = 'Failed to delete media files: $e';
        rethrow;
      }
      
      if (originalContext.mounted) {
        stepNotifier.value = 'Clearing cache...';
        Logger.debug('🗑️ [CLEAR DATA] Clearing cache...');
      }
      try {
        await DataCleanupHelper.clearCache();
        Logger.debug('🗑️ [CLEAR DATA] Cache cleared successfully');
      } catch (e) {
        Logger.debug('❌ [CLEAR DATA] Error clearing cache: $e');
        hasError = true;
        errorMessage = 'Failed to clear cache: $e';
        // Continue - cache clearing is not critical
      }
      
      if (originalContext.mounted) {
        stepNotifier.value = 'Clearing preferences...';
        Logger.debug('🗑️ [CLEAR DATA] Clearing preferences...');
      }
      try {
        await DataCleanupHelper.clearSharedPreferences();
        Logger.debug('🗑️ [CLEAR DATA] Preferences cleared successfully');
      } catch (e) {
        Logger.debug('❌ [CLEAR DATA] Error clearing preferences: $e');
        hasError = true;
        errorMessage = 'Failed to clear preferences: $e';
        // Continue - preferences clearing is not critical
      }
      
      if (originalContext.mounted) {
        stepNotifier.value = 'Finishing...';
        Logger.debug('🗑️ [CLEAR DATA] Finishing cleanup...');
        // Small delay to show "Finishing..." message
        await Future.delayed(const Duration(milliseconds: 300));
      }

      Logger.debug('🗑️ [CLEAR DATA] All steps completed, closing dialog...');
      Logger.debug(
        '🗑️ [CLEAR DATA] originalContext.mounted: ${originalContext.mounted}',
      );
      Logger.debug(
        '🗑️ [CLEAR DATA] dialogContext.mounted: ${dialogContext.mounted}',
      );
      
      // ✅ FIX: Close dialog on next frame to ensure it's rendered
      await SchedulerBinding.instance.endOfFrame;
      
      // ✅ FIX: Close dialog using the dialog context
      // (it's independent of originalContext)
      bool dialogClosed = false;
      if (dialogContext.mounted) {
        Logger.debug(
          '🗑️ [CLEAR DATA] Attempting to close dialog via dialogContext...',
        );
        try {
          Navigator.of(dialogContext).pop();
          dialogClosed = true;
          Logger.debug(
            '🗑️ [CLEAR DATA] Dialog closed successfully via dialogContext',
          );
        } catch (e) {
          Logger.debug('⚠️ [CLEAR DATA] Error closing via dialogContext: $e');
        }
      } else {
        Logger.debug('⚠️ [CLEAR DATA] dialogContext is not mounted');
      }
      
      // Fallback: try to close via original context (if it's still mounted)
      if (!dialogClosed && originalContext.mounted) {
        Logger.debug(
          '🗑️ [CLEAR DATA] Dialog context failed, trying original context...',
        );
        try {
          Navigator.of(originalContext).pop();
          dialogClosed = true;
          Logger.debug(
            '🗑️ [CLEAR DATA] Dialog closed successfully via original context',
          );
        } catch (e) {
          Logger.debug(
            '⚠️ [CLEAR DATA] Could not close dialog via original context: $e',
          );
          // Last resort: pop until first route
          try {
            Navigator.of(originalContext).popUntil(
              (final route) => route.isFirst,
            );
            dialogClosed = true;
            Logger.debug('🗑️ [CLEAR DATA] Dialog closed via popUntil');
          } catch (popError) {
            Logger.debug(
              '⚠️ [CLEAR DATA] Could not close dialog via popUntil: $popError',
            );
          }
        }
      } else if (!dialogClosed && !originalContext.mounted) {
        Logger.debug(
          '⚠️ [CLEAR DATA] Neither context is mounted, cannot close dialog',
        );
      }
      
      // Clean up notifier AFTER dialog is closed (or attempted)
      stepNotifier.dispose();
      Logger.debug('🗑️ [CLEAR DATA] Notifier disposed');

      // Show success or partial success message
      if (originalContext.mounted) {
        final message = hasError
            ? 'Data cleared with warnings: $errorMessage'
            : 'All data cleared successfully';
        
        String details = '';
        if (deletedCount > 0) {
          details = ' ($deletedCount files deleted)';
        }
        details += ', cache cleared, preferences cleared';
        
        ScaffoldMessenger.of(originalContext).showSnackBar(
          SnackBar(
            content: Text('$message$details'),
            backgroundColor: hasError ? Colors.orange : Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
        Logger.debug('🗑️ [CLEAR DATA] Success message shown');
      }
    } catch (e, stackTrace) {
      Logger.debug('❌ [CLEAR DATA] ===== CLEAR DATA FAILED =====');
      Logger.debug('❌ [CLEAR DATA] Error: $e');
      Logger.debug('❌ [CLEAR DATA] Stack trace: $stackTrace');
      
      // ✅ FIX: Ensure dialog is closed even on error
      bool dialogClosed = false;
      try {
        final BuildContext dialogCtx = await dialogContextCompleter.future;
        if (originalContext.mounted && dialogCtx.mounted) {
          Logger.debug(
            '🗑️ [CLEAR DATA] Attempting to close dialog on error...',
          );
          try {
            Navigator.of(dialogCtx).pop();
            dialogClosed = true;
            Logger.debug(
              '🗑️ [CLEAR DATA] Dialog closed on error via dialogContext',
            );
          } catch (e) {
            Logger.debug('⚠️ [CLEAR DATA] Error closing via dialogContext: $e');
          }
        }
      } catch (_) {
        // Dialog context not available yet, continue with fallback
      }
      
      // Fallback: try to close via original context
      if (!dialogClosed && originalContext.mounted) {
        Logger.debug(
          '🗑️ [CLEAR DATA] Dialog context failed on error, trying original '
          'context...',
        );
        try {
          Navigator.of(originalContext).pop();
          dialogClosed = true;
          Logger.debug(
            '🗑️ [CLEAR DATA] Dialog closed on error via original context',
          );
        } catch (popError) {
          Logger.debug(
            '⚠️ [CLEAR DATA] Could not close dialog on error: $popError',
          );
          // Last resort: pop until first route
          try {
            Navigator.of(originalContext).popUntil(
              (final route) => route.isFirst,
            );
            dialogClosed = true;
            Logger.debug(
              '🗑️ [CLEAR DATA] Dialog closed on error via popUntil',
            );
          } catch (_) {
            // If all else fails, log and continue
            Logger.debug(
              '⚠️ [CLEAR DATA] Could not close dialog, giving up',
            );
          }
        }
      } else if (!originalContext.mounted) {
        Logger.debug('⚠️ [CLEAR DATA] originalContext not mounted on error');
      }

      // Clean up notifier
      stepNotifier.dispose();
      Logger.debug('🗑️ [CLEAR DATA] Notifier disposed on error');

      // Show error message
      if (originalContext.mounted) {
        ScaffoldMessenger.of(originalContext).showSnackBar(
          SnackBar(
            content: Text('Failed to clear data: ${errorMessage ?? e}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
        Logger.debug('🗑️ [CLEAR DATA] Error message shown to user');
      }
    }
    
    Logger.debug('🗑️ [CLEAR DATA] ===== CLEAR DATA PROCESS COMPLETED =====');
  }

  Future<void> _showLoginDialog(final BuildContext context) async {
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    final sync = Provider.of<SyncProvider>(context, listen: false);

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (final context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.8,
          ),
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
              // Header with icon
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.login,
                  size: 32,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(height: 16),
              
              // Title
              const Text(
                'Sign In to ExpoScholar',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              
              // Subtitle
              Text(
                'Connect to sync your data',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 24),
              
              // Email field
              TextField(
                controller: emailController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Email Address',
                  hintText: 'your.email@example.com',
                  prefixIcon: const Icon(Icons.email_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              
              // Password field
              Consumer<AuthProvider>(
                builder: (final context, final auth, final _) => TextField(
                  controller: passwordController,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    hintText: 'Enter your password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: Icon(
                      auth.isLoading ? Icons.refresh : null,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: auth.isLoading
                      ? null
                      : (final _) async {
                          final ok = await auth.login(
                            email: emailController.text.trim(),
                            password: passwordController.text,
                          );
                          if (ok) {
                            sync.authToken = auth.accessToken;
                            if (context.mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Successfully logged in'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          }
                        },
                ),
              ),
              const SizedBox(height: 16),
              
              // Error message
              Consumer<AuthProvider>(
                builder: (final context, final auth, final _) {
                  if (auth.lastError != null) {
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.red.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Colors.red,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              auth.lastError!,
                              style: const TextStyle(
                                color: Colors.red,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
              const SizedBox(height: 24),
              
              // Action buttons
              Consumer<AuthProvider>(
                builder: (final context, final auth, final _) => Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: auth.isLoading
                            ? null
                            : () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: auth.isLoading
                            ? null
                            : () async {
                                final ok = await auth.login(
                                  email: emailController.text.trim(),
                                  password: passwordController.text,
                                );
                                if (ok) {
                                  sync.authToken = auth.accessToken;
                                  if (context.mounted) {
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Successfully logged in'),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                  }
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 2,
                        ),
                        child: auth.isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.login, size: 18),
                                  SizedBox(width: 8),
                                  Text('Sign In'),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }

}

/// Expandable sync status widget.
/// Shows sync controls, progress, and stats in an expandable container.
class _ExpandableSyncStatus extends StatefulWidget {
  /// Creates a new [_ExpandableSyncStatus].
  const _ExpandableSyncStatus({
    required this.syncProvider,
    required this.onSync,
  });

  final SyncProvider syncProvider;
  final Future<void> Function() onSync;

  @override
  State<_ExpandableSyncStatus> createState() => _ExpandableSyncStatusState();
}

class _ExpandableSyncStatusState extends State<_ExpandableSyncStatus> {
  bool _isExpanded = false;

  @override
  Widget build(final BuildContext context) {
    final sync = widget.syncProvider;
    final hasProgress =
        sync.isSyncing || sync.isPaused || sync.progressValue > 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header button - "Sync Status"
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.sync, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Sync Status',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          hasProgress
                              ? '${sync.completedBooths}/${sync.totalBoothsToSync} booths, '
                                  '${sync.completedItems} items'
                              : '${sync.pendingBooths} booths, '
                                  '${sync.pendingItems} items pending',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.expand_less,
                    size: 28,
                  ),
                ],
              ),
            ),
          ),
          // Expandable content
          if (_isExpanded)
            Container(
              padding: const EdgeInsets.all(16),
                          decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(12),
                ),
              ),
              child: Column(
                children: [
                  // Control buttons (Start/Pause and Stop)
                  Row(
                    children: [
                      Expanded(
                        child: sync.isPaused
                            ? ElevatedButton.icon(
                                onPressed: sync.resumeSync,
                                icon: const Icon(Icons.play_arrow),
                                label: const Text('Resume'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                ),
                              )
                            : ElevatedButton.icon(
                                onPressed:
                                    sync.isSyncing ? null : widget.onSync,
                                icon: const Icon(Icons.play_arrow),
                                label: Text(
                                    sync.isSyncing ? 'Syncing...' : 'Start',),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed:
                              sync.isSyncing || sync.isPaused
                                  ? sync.cancelSync
                                  : null,
                          icon: const Icon(Icons.stop),
                          label: const Text('Stop'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // File-level progress if available
                  if (sync.currentFileName != null &&
                      sync.currentFileSize > 0) ...[
                    Text(
                      sync.currentFileName!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_formatBytes(sync.currentFileUploaded)} / '
                      '${_formatBytes(sync.currentFileSize)}',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[600],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    // Per-file progress bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: sync.currentFileSize > 0
                            ? sync.currentFileUploaded / sync.currentFileSize
                            : 0,
                        minHeight: 3,
                        backgroundColor: Colors.grey[300],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  // Overall progress bar
                  if (hasProgress) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: sync.progressValue,
                        minHeight: 8,
                        backgroundColor: Colors.grey[200],
                        valueColor: AlwaysStoppedAnimation<Color>(
                          sync.progressValue >= 1.0
                              ? Colors.green
                              : (sync.isPaused ? Colors.orange : Colors.blue),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Stats row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStat('Elapsed', sync.elapsedTime),
                        _buildStat('ETA', sync.estimatedTimeRemaining),
                        _buildStat('Speed', sync.transferSpeed),
                      ],
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStat(final String label, final String value) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
        ],
      );

  String _formatBytes(final int bytes) {
    if (bytes < 1024) {
      return '${bytes}B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)}KB';
    } else {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)}MB';
    }
  }
}

/// Export progress dialog widget.
class _ExportProgressDialog extends StatefulWidget {
  const _ExportProgressDialog({
    required this.targetDir,
    required this.onComplete,
  });

  final Directory targetDir;
  final void Function(File?, String?) onComplete;

  @override
  State<_ExportProgressDialog> createState() => _ExportProgressDialogState();
}

class _ExportProgressDialogState extends State<_ExportProgressDialog> {
  double _progress = 0;
  String _message = 'Starting…';
  int? _current;
  int? _total;

  @override
  void initState() {
    super.initState();
    _startExport();
  }

  Future<void> _startExport() async {
    try {
      final file = await DataExportHelper.exportAllData(
        targetDir: widget.targetDir,
        onProgress: (final ExportProgress update) {
          setState(() {
            _progress = update.progress;
            _message = update.message;
            _current = update.current;
            _total = update.total;
          });
        },
      );
      if (mounted) {
        widget.onComplete(file, null);
      }
    } catch (e) {
      if (mounted) {
        widget.onComplete(null, e.toString());
      }
    }
  }

  @override
  Widget build(final BuildContext context) => AlertDialog(
        title: const Text('Exporting…'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_message),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: _progress.clamp(0.0, 1.0),
            ),
            if (_current != null && _total != null) ...[
              const SizedBox(height: 8),
              Text('$_current / $_total'),
            ],
          ],
        ),
      );
}

/// Import progress dialog widget.
class _ImportProgressDialog extends StatefulWidget {
  const _ImportProgressDialog({
    required this.zipFile,
    required this.onComplete,
  });

  final File zipFile;
  final void Function(String?) onComplete;

  @override
  State<_ImportProgressDialog> createState() => _ImportProgressDialogState();
}

class _ImportProgressDialogState extends State<_ImportProgressDialog> {
  double _progress = 0;
  String _message = 'Starting…';
  int? _current;
  int? _total;

  @override
  void initState() {
    super.initState();
    _startImport();
  }

  Future<void> _startImport() async {
    try {
      await DataImportHelper.restoreFromZip(
        zipFile: widget.zipFile,
        onProgress: (final ImportProgress update) {
          setState(() {
            _progress = update.progress;
            _message = update.message;
            _current = update.current;
            _total = update.total;
          });
        },
      );
      if (mounted) {
        widget.onComplete(null);
      }
    } catch (e) {
      if (mounted) {
        widget.onComplete(e.toString());
      }
    }
  }

  @override
  Widget build(final BuildContext context) => AlertDialog(
        title: const Text('Importing…'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_message),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: _progress.clamp(0.0, 1.0),
            ),
            if (_current != null && _total != null) ...[
              const SizedBox(height: 8),
              Text('$_current / $_total'),
            ],
          ],
        ),
      );
}

/// Widget for configuring server connection settings.
///
/// Provides UI for entering and testing server URL configuration.
class ServerConfigurationWidget extends StatefulWidget {
  /// Creates a new [ServerConfigurationWidget].
  const ServerConfigurationWidget({super.key});

  @override
  State<ServerConfigurationWidget> createState() =>
      _ServerConfigurationWidgetState();
}

class _ServerConfigurationWidgetState extends State<ServerConfigurationWidget> {
  late TextEditingController _serverUrlController;
  late TextEditingController _apiPathController;
  bool _controllersInitialized = false;

  @override
  void initState() {
    super.initState();
    _serverUrlController = TextEditingController();
    _apiPathController = TextEditingController();
  }

  @override
  void dispose() {
    _serverUrlController.dispose();
    _apiPathController.dispose();
    super.dispose();
  }

  void _updateControllers(final ServerConfigProvider serverConfig) {
    if (!_controllersInitialized) {
      _serverUrlController.text = serverConfig.serverUrl;
      _apiPathController.text = serverConfig.apiPath;
      _controllersInitialized = true;
    }
  }

  @override
  // ignore: prefer_expression_function_bodies
  Widget build(final BuildContext context) {
    return Consumer<ServerConfigProvider>(
      builder: (final context, final serverConfig, final _) {
        _updateControllers(serverConfig);
        
        return Column(
          children: [
            // Server status
            ListTile(
              leading: Icon(
                serverConfig.useCustomConfig 
                    ? Icons.settings 
                    : Icons.autorenew,
                color: serverConfig.useCustomConfig 
                    ? Colors.orange 
                    : Colors.green,
              ),
              title: const Text('Server Configuration'),
              subtitle: Text(serverConfig.statusDescription),
              trailing: Switch(
                value: serverConfig.useCustomConfig,
                onChanged: serverConfig.isLoading 
                    ? null 
                    : serverConfig.setUseCustomConfig,
              ),
            ),
            
            // Custom server configuration (only shown when enabled)
            if (serverConfig.useCustomConfig) ...[
              const SizedBox(height: 8),
              
              // Server URL input
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _serverUrlController,
                  decoration: const InputDecoration(
                    labelText: 'Server URL',
                    hintText: 'http://yourserver.com or http://192.168.1.100:8000',
                    prefixIcon: Icon(Icons.link),
                    helperText: 'Include protocol (http:// or https://)',
                  ),
                  keyboardType: TextInputType.url,
                  onChanged: (final value) {
                    if (value != serverConfig.serverUrl) {
                      serverConfig.setServerUrl(value);
                    }
                  },
                ),
              ),
              
              const SizedBox(height: 8),
              
              // API Path input
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _apiPathController,
                  decoration: const InputDecoration(
                    labelText: 'API Path',
                    hintText: '/api/v1',
                    prefixIcon: Icon(Icons.api),
                    helperText: 'Path to API endpoint',
                  ),
                  onChanged: (final value) {
                    if (value != serverConfig.apiPath) {
                      serverConfig.setApiPath(value);
                    }
                  },
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Test connection button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: serverConfig.isLoading 
                        ? null 
                        : serverConfig.testConnection,
                    icon: serverConfig.isLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.wifi_find),
                    label: Text(
                      serverConfig.isLoading 
                          ? 'Testing...' 
                          : 'Test Connection',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ),
              
              // Test result display
              if (serverConfig.lastTestResult != null) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: serverConfig.error != null 
                          ? Colors.red.withValues(alpha: 0.1)
                          : Colors.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: serverConfig.error != null 
                            ? Colors.red.withValues(alpha: 0.3)
                            : Colors.green.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          serverConfig.error != null 
                              ? Icons.error_outline 
                              : Icons.check_circle_outline,
                          color: serverConfig.error != null 
                              ? Colors.red 
                              : Colors.green,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            serverConfig.lastTestResult!,
                            style: TextStyle(
                              color: serverConfig.error != null 
                                  ? Colors.red.shade700
                                  : Colors.green.shade700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: serverConfig.clearTestResult,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Icon(Icons.close, size: 16),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              
              const SizedBox(height: 8),
              
              // Reset to defaults button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: serverConfig.isLoading 
                        ? null 
                        : () => _showResetServerDialog(context),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reset to Default'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.orange,
                    ),
                  ),
                ),
              ),
            ],
            
            // Configuration summary (for debugging)
            if (kDebugMode) ...[
              const SizedBox(height: 16),
              ExpansionTile(
                title: const Text('Configuration Debug Info'),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Base URL: ${serverConfig.baseUrl}',
                          style: const TextStyle(fontFamily: 'monospace'),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Server URL: ${serverConfig.serverUrl}',
                          style: const TextStyle(fontFamily: 'monospace'),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'API Path: ${serverConfig.apiPath}',
                          style: const TextStyle(fontFamily: 'monospace'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        );
        },
      );
  }

  void _showResetServerDialog(final BuildContext context) {
    showDialog(
      context: context,
      builder: (final context) => AlertDialog(
        title: const Text('Reset Server Configuration'),
        content: const Text(
          'This will reset the server configuration to default values. '
          'Any custom server settings will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Provider.of<ServerConfigProvider>(context, listen: false)
                  .resetToDefaults();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Server configuration reset to defaults'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            style: ElevatedButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }
}
