// Global Sync Dialog component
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
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/sync_provider.dart';

/// A dialog widget that shows the progress of the global sync operation.
///
/// Displays:
/// - Current operation being performed
/// - Progress percentage
/// - Elapsed time and ETA
/// - Transfer speed
/// - Booth and item counts
/// - File-level progress with size information
class GlobalSyncDialog extends StatefulWidget {
  /// Creates a new [GlobalSyncDialog].
  const GlobalSyncDialog({
    super.key,
    this.onSyncComplete,
  });

  /// Callback to execute when sync completes
  final VoidCallback? onSyncComplete;

  @override
  State<GlobalSyncDialog> createState() => _GlobalSyncDialogState();
}

class _GlobalSyncDialogState extends State<GlobalSyncDialog> {
  StreamSubscription<SyncProvider>? _syncSubscription;

  String _formatBytes(final int bytes) {
    if (bytes < 1024) {
      return '${bytes}B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)}KB';
    } else {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)}MB';
    }
  }

  @override
  void initState() {
    super.initState();
    // Start sync when dialog opens
    WidgetsBinding.instance.addPostFrameCallback((final _) {
      final sync = context.read<SyncProvider>();
      if (!sync.isSyncing) {
        sync.manualSync();
      }
    });
  }

  @override
  void dispose() {
    _syncSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(final BuildContext context) {
    final sync = Provider.of<SyncProvider>(context);
    
    // ✅ FIX: Better completion detection - check if sync is done AND
    // no pending data
    final isCompleted =
        !sync.isSyncing && 
        (sync.progressValue >= 1.0 || 
         (sync.pendingBooths == 0 && sync.pendingItems == 0));
    final hasError =
        !sync.isSyncing && 
        sync.progressValue < 1.0 && 
        (sync.pendingBooths > 0 || sync.pendingItems > 0);
    
    // Check if sync was cancelled (screen lock or background)
    final isCancelled = !sync.isSyncing &&
        sync.syncStatus.toLowerCase().contains('cancelled');
    final isCancelledByLock = isCancelled &&
        ((sync.error?.contains('screen locked') ?? false) ||
         (sync.error?.contains('backgrounded') ?? false));

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Title bar with close button
            Row(
              children: [
                Icon(
                  isCancelled
                      ? Icons.cancel
                      : (isCompleted
                          ? Icons.cloud_done
                          : Icons.cloud_upload),
                  size: 32,
                  color: isCancelled
                      ? Colors.orange
                      : (hasError
                          ? Colors.red
                          : (isCompleted ? Colors.green : Colors.blue)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isCancelled
                        ? 'Sync Cancelled'
                        : (isCompleted
                            ? 'Sync Complete'
                            : 'Syncing Data'),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                // CLOSE BUTTON - Always visible
                IconButton(
                  icon: const Icon(Icons.close),
                  color: Colors.black87,
                  onPressed: isCompleted
                      ? () {
                          sync.dismissProgress();
                          Navigator.of(context).pop();
                        }
                      : () {
                          Navigator.of(context).pop();
                        },
                  tooltip: 'Close',
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Current operation
            Column(
              children: [
                Text(
                  sync.syncStatus,
                  style: TextStyle(
                    fontSize: 14,
                    color: isCancelled ? Colors.orange[700] : Colors.grey[700],
                  ),
                  textAlign: TextAlign.center,
                ),
                // Show cancellation reason if cancelled by screen lock
                if (isCancelledByLock) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange[200]!),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 16,
                              color: Colors.orange[700],
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                sync.error ?? 'Sync was cancelled',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.orange[900],
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '💡 Tip: Keep screen on during sync. '
                          'Pressing power button will cancel sync.',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.orange[800],
                            fontStyle: FontStyle.italic,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ],
                // Show error if cancelled for other reasons
                if (isCancelled &&
                    !isCancelledByLock &&
                    sync.error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    sync.error!,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.red[700],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                // Show file-level progress if available
                if (sync.currentFileName != null &&
                    sync.currentFileSize > 0) ...[
                  const SizedBox(height: 8),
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
                ],
              ],
            ),
            const SizedBox(height: 16),

            // Progress bar (hide if cancelled)
            if (!hasError && !isCancelled) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: sync.progressValue,
                  minHeight: 8,
                  backgroundColor: Colors.grey[200],
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isCompleted ? Colors.green : Colors.blue,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${(sync.progressValue * 100).toStringAsFixed(0)}%',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              // Stats
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStat('Elapsed', sync.elapsedTime),
                  _buildStat('ETA', sync.estimatedTimeRemaining),
                  _buildStat('Speed', sync.transferSpeed),
                ],
              ),
              const SizedBox(height: 16),
              
              // Booth/Item counts
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildCountStat(
                      'Booths',
                      '${sync.completedBooths}',
                      '/${sync.totalBoothsToSync}',
                    ),
                    // ✅ FIX: Show item progress with total count when 
                    // syncing items
                    _buildCountStat(
                      'Items',
                      '${sync.completedItems}',
                      sync.totalItemsToSync > 0 
                          ? '/${sync.totalItemsToSync}'
                          : ' synced',
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),

            // Action buttons
            if (isCompleted) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    sync.dismissProgress();
                    widget.onSyncComplete?.call();
                    Navigator.of(context).pop();
                  },
                  child: const Text('Close'),
                ),
              ),
            ] else if (isCancelled) ...[
              // Show "Restart Sync" button when cancelled
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.refresh),
                  label: const Text('Restart Sync'),
                  onPressed: () {
                    // Dismiss current dialog
                    Navigator.of(context).pop();
                    // Restart sync (dialog will be shown again via manualSync)
                    sync.manualSync();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    sync.dismissProgress();
                    Navigator.of(context).pop();
                  },
                  child: const Text('Close'),
                ),
              ),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.close),
                      label: const Text('Cancel'),
                      onPressed: () {
                        sync.cancelSync();
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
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

  Widget _buildCountStat(
    final String label,
    final String value,
    final String suffix,
  ) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                suffix,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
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
}
