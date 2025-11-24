// UI screen: Booth List Screen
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

import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:provider/provider.dart';

import '../models/booth.dart';
import '../providers/booth_provider.dart';
import '../theme/app_theme.dart';
import '../utils/logger.dart';
import 'booth_detail_screen.dart';
import 'booth_form_screen.dart';

/// A screen that displays a list of captured booths in a masonry grid layout.
///
/// This screen shows all booths captured by the user, allowing them to:
/// - View booth details by tapping on a booth card
/// - Delete booths by long pressing on a booth card
/// - Capture new booths using the floating action button
///
/// The screen handles loading states, error states, and empty states
/// appropriately with user-friendly messages and actions.
class BoothListScreen extends StatelessWidget {
  /// Creates a new [BoothListScreen].
  const BoothListScreen({super.key});

  @override
  Widget build(final BuildContext context) => Scaffold(
      body: Consumer<BoothProvider>(
        builder: (final context, final boothProvider, final child) {
          if (boothProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (boothProvider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    boothProvider.error!,
                    style: TextStyle(color: Colors.grey[600]),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: boothProvider.loadBooths,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (boothProvider.booths.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.photo_library_outlined,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No booths captured yet',
                    style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap the button below to capture your first booth',
                    style: TextStyle(color: Colors.grey[500]),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => _captureNewBooth(context),
                    icon: const Icon(Icons.add_a_photo),
                    label: const Text('Capture First Booth'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return MasonryGridView.count(
            crossAxisCount: 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            padding: const EdgeInsets.all(16),
            itemCount: boothProvider.booths.length,
            itemBuilder: (final context, final index) {
              final booth = boothProvider.booths[index];
              return BoothCard(booth: booth);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _captureNewBooth(context),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        tooltip: 'Capture a new booth',
        child: const Icon(Icons.add_a_photo),
      ),
    );

  Future<void> _captureNewBooth(final BuildContext context) async {
    Logger.debug(
        '🔴 [UI DEBUG] _captureNewBooth() called - FAB button pressed!',);
    final boothProvider = context.read<BoothProvider>();

    // Show options for capture type (Camera or Gallery)
    Logger.debug('🔴 [UI DEBUG] About to show capture type dialog...');
    final captureType = await _showCaptureTypeDialog(context);
    Logger.debug('🔴 [UI DEBUG] Dialog returned: $captureType');
    if (captureType == null) {
      Logger.debug('🔴 [UI DEBUG] Dialog was cancelled or returned null');
      return;
    }

    List<String> imagePaths = [];
    List<String> videoPaths = [];

    if (captureType == 'camera_photo') {
      // Direct camera photo capture
      Logger.debug(
        '📸 [BOOTH LIST DEBUG] Camera photo selected, '
        'calling captureBoothImage()...',
      );
      final imagePath = await boothProvider.captureBoothImage();
      Logger.debug(
        '📸 [BOOTH LIST DEBUG] Camera result: '
        '${imagePath != null ? 'Success' : 'Failed'}',
      );
      if (imagePath != null) {
        imagePaths = [imagePath];
      }
    } else if (captureType == 'camera_video') {
      // Direct camera video capture
      Logger.debug(
        '🎥 [BOOTH LIST DEBUG] Camera video selected, '
        'calling captureBoothVideo()...',
      );
      final videoPath = await boothProvider.captureBoothVideo();
      Logger.debug(
        '🎥 [BOOTH LIST DEBUG] Video result: '
        '${videoPath != null ? 'Success' : 'Failed'}',
      );
      if (videoPath != null) {
        videoPaths = [videoPath];
      }
    }

    // Always navigate to booth form, even with no media
    // (user can add more later)
    if (context.mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (final context) =>
              BoothFormScreen(imagePaths: imagePaths, videoPaths: videoPaths),
        ),
      );
    }
  }

  Future<String?> _showCaptureTypeDialog(final BuildContext context) async {
    Logger.debug('🔴 [UI DEBUG] _showCaptureTypeDialog() called');
    return showDialog<String>(
      context: context,
      builder: (final BuildContext context) {
        Logger.debug(
            '🔴 [UI DEBUG] Dialog builder called - creating AlertDialog',);
        return AlertDialog(
          title: const Text('Capture Media with Camera'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Colors.blue),
                title: const Text('Take Photo'),
                subtitle: const Text('Open camera to take a photo'),
                onTap: () {
                  Logger.debug('🔴 [UI DEBUG] Take Photo tapped in dialog');
                  Navigator.pop(context, 'camera_photo');
                },
              ),
              ListTile(
                leading: const Icon(Icons.videocam, color: Colors.red),
                title: const Text('Record Video'),
                subtitle: const Text('Open camera to record a video'),
                onTap: () {
                  Logger.debug('🔴 [UI DEBUG] Record Video tapped in dialog');
                  Navigator.pop(context, 'camera_video');
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A card widget that displays booth information in the booth list.
///
/// This widget shows:
/// - Booth image (or placeholder if no image)
/// - Booth title (or "Untitled Booth" if no title)
/// - Capture date
/// - Sync status (synced or pending)
///
/// Users can tap to view details or long press to delete the booth.
class BoothCard extends StatelessWidget {
  /// Creates a new [BoothCard] for the given [booth].
  const BoothCard({super.key, required this.booth});

  /// The booth to display in this card.
  final Booth booth;

  @override
  Widget build(final BuildContext context) => Card(
      shadowColor: AppTheme.primaryBlue.withValues(alpha: 0.2),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        side: BorderSide(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppTheme.surfaceDark.withValues(alpha: 0.2)
              : AppTheme.primaryBlue.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (final context) => BoothDetailScreen(booth: booth),
            ),
          );
        },
        onLongPress: () => _showDeleteDialog(context),
        borderRadius: BorderRadius.circular(12),
        child: Tooltip(
          message: 'Tap to view details, long press to delete',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Booth image
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: booth.imagePaths.isNotEmpty
                      ? Image.file(
                          File(booth.primaryImagePath),
                          fit: BoxFit.cover,
                          errorBuilder: (
                            final context,
                            final error,
                            final stackTrace,
                          ) => Container(
                              color: Colors.grey[300],
                              child: const Icon(
                                Icons.broken_image,
                                size: 48,
                                color: Colors.grey,
                              ),
                            ),
                        )
                      : Container(
                          color: Colors.grey[300],
                          child: const Icon(
                            Icons.image,
                            size: 48,
                            color: Colors.grey,
                          ),
                        ),
                ),
              ),

              // Booth info
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title or default text
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            booth.title ?? 'Untitled Booth',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Delete indicator
                        Icon(
                          Icons.delete_outline,
                          size: 16,
                          color: Colors.grey[400],
                        ),
                      ],
                    ),

                    const SizedBox(height: 4),

                    // Date
                    Text(
                      'Captured: ${_formatDate(booth.createdAt)}',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),

                    // Sync status
                    _buildSyncStatusBadge(booth.syncStatus),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

  void _showDeleteDialog(final BuildContext context) {
    showDialog(
      context: context,
      builder: (final context) => AlertDialog(
        title: const Text('Delete Booth'),
        content: const Text(
          'Are you sure you want to delete this booth? '
          'This will also delete all associated items.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteBooth(context);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteBooth(final BuildContext context) async {
    // Store references before async operations
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final boothProvider = context.read<BoothProvider>();
    
    try {
      // Show loading indicator
      unawaited(showDialog(
        context: context,
        barrierDismissible: false,
        builder: (final context) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Text('Deleting booth and items...'),
            ],
          ),
        ),
      ),);

      // Delete booth image files
      for (final imagePath in booth.imagePaths) {
        final boothImageFile = File(imagePath);
        if (await boothImageFile.exists()) {
          await boothImageFile.delete();
        }
      }

      // Delete booth video files
      for (final videoPath in booth.videoPaths) {
        final boothVideoFile = File(videoPath);
        if (await boothVideoFile.exists()) {
          await boothVideoFile.delete();
        }
      }

      // Delete booth from database (this will cascade delete items)
      await boothProvider.deleteBooth(booth.localId!);

      // Close loading dialog
      if (context.mounted) {
        navigator.pop();
      }

      // Show success message
      if (context.mounted) {
        scaffoldMessenger.showSnackBar(
          const SnackBar(
            content: Text('Booth and all items deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      // Close loading dialog
      if (context.mounted) {
        navigator.pop();
      }

      // Show error message
      if (context.mounted) {
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Text('Failed to delete booth: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _formatDate(final DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  Widget _buildSyncStatusBadge(final String syncStatus) {
    IconData icon;
    Color color;
    String label;

    switch (syncStatus) {
      case 'synced':
        icon = Icons.cloud_done;
        color = Colors.green[600]!;
        label = 'Synced';
        break;
      case 'deleted_on_server':
        icon = Icons.cloud_off;
        color = Colors.red[600]!;
        label = 'Deleted on Server';
        break;
      case 'error':
        icon = Icons.error;
        color = Colors.red[700]!;
        label = 'Sync Error';
        break;
      case 'pending':
      default:
        icon = Icons.cloud_upload;
        color = Colors.orange[600]!;
        label = 'Pending Sync';
        break;
    }

    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: color,
          ),
        ),
      ],
    );
  }
}
