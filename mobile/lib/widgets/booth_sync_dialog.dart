// Booth Sync Dialog component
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

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/booth.dart';
import '../providers/sync_provider.dart';
import '../utils/database_helper.dart';
import '../utils/logger.dart';

/// A dialog widget that shows the progress of syncing a booth.
///
/// Displays:
/// - Current operation being performed
/// - Progress percentage
/// - Elapsed time and ETA
/// - Transfer speed in Mbps
class BoothSyncDialog extends StatefulWidget {
  /// Creates a new [BoothSyncDialog] for the given [booth].
  const BoothSyncDialog({
    super.key,
    required this.booth,
    required this.forceSync,
  });

  /// The booth to sync.
  final Booth booth;

  /// Whether to force create a new copy (true) or update if exists (false).
  final bool forceSync;

  @override
  State<BoothSyncDialog> createState() => _BoothSyncDialogState();
}

class _BoothSyncDialogState extends State<BoothSyncDialog> {
  String _currentOperation = 'Preparing sync...';
  double _progress = 0;
  String _elapsedTime = '0:00';
  String _eta = 'Calculating...';
  String _transferSpeed = '0 Mbps';
  bool _isCompleted = false;
  String? _errorMessage;
  bool _hasError = false;
  Stopwatch? _stopwatch;
  int _uploadedBytes = 0;

  @override
  void initState() {
    super.initState();
    _startSync();
  }

  Future<void> _startSync() async {
    _stopwatch = Stopwatch()..start();

    final syncProvider = Provider.of<SyncProvider>(context, listen: false);
    
    // Fetch booth fresh from database to get latest serverId
    // This ensures we have the correct sync state after previous syncs
    final booth = await DatabaseHelper.instance.getBooth(widget.booth.localId!);
    
    if (booth == null) {
      setState(() {
        _hasError = true;
        _errorMessage = 'Booth not found';
        _currentOperation = 'Error';
      });
      return;
    }

    try {
      if (widget.forceSync) {
        // Force sync - always create new booth
        await _syncSingleBooth(syncProvider, booth, true);
      } else {
        // Smart sync - check if exists first
        if (booth.serverId == null) {
          // Never synced - create new
          await _syncSingleBooth(syncProvider, booth, false);
        } else {
          // Check if booth still exists on server
          final exists = await _checkBoothExists(syncProvider, booth.serverId!);
          
          if (exists) {
            // Booth exists - update it
            await _syncSingleBooth(syncProvider, booth, false);
          } else {
            // Booth was deleted on server
            setState(() {
              _hasError = true;
              _errorMessage =
                  'This booth has been deleted on the server. '
                  'Use Force Sync to create a new copy.';
              _currentOperation = 'Booth not found on server';
            });
          }
        }
      }

      if (mounted) {
        setState(() {
          _isCompleted = true;
          _currentOperation = 'Sync completed successfully!';
          _progress = 1.0;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasError = true;
          _errorMessage = e.toString().replaceAll('Exception: ', '');
          _currentOperation = 'Sync failed';
        });
      }
      Logger.debug('❌ Booth sync failed: $e');
    } finally {
      if (_stopwatch != null) {
        _stopwatch!.stop();
      }
    }
  }

  Future<void> _syncSingleBooth(
    final SyncProvider syncProvider,
    final Booth booth,
    final bool forceSync,
  ) async {
    await syncProvider.syncSingleBooth(
      booth,
      ({
        required final String operation,
        required final double progress,
        required final int bytesUploaded,
        required final int totalBytes,
      }) {
        setState(() {
          _currentOperation = operation;
          _progress = progress;
          _uploadedBytes = bytesUploaded;
          _updateElapsedTime();
          _calculateTransferSpeed();
        });
      },
      forceSync: forceSync,
    );
  }

  Future<bool> _checkBoothExists(
    final SyncProvider syncProvider,
    final String boothId,
  ) async {
    try {
      setState(() {
        _currentOperation = 'Checking if booth exists on server...';
        _progress = 0.05;
        _updateElapsedTime();
      });

      final baseUrl = syncProvider.baseUrl;
      final authToken = syncProvider.authToken;

      if (authToken == null) {
        throw Exception('Not authenticated');
      }

      final client = HttpClient();
      try {
        final request = await client.getUrl(
          Uri.parse('$baseUrl/booths/$boothId/'),
        );
        request.headers.set('Authorization', 'Bearer $authToken');

        final response = await request.close();

        // Only 404 means deleted - other errors might be temporary
        final statusCode = response.statusCode;
        Logger.debug('🏢 Booth exists check status: $statusCode');
        
        if (statusCode == 404) {
          // Booth was deleted
          Logger.debug('🏢 Booth NOT found (404)');
          return false;
        } else if (statusCode == 200) {
          // Booth exists
          Logger.debug('🏢 Booth EXISTS (200)');
          return true;
        } else {
          // Other status codes (401, 403, 500, etc.) - assume exists
          // The sync will handle these errors appropriately
          Logger.debug(
            '🏢 Booth check returned $statusCode - assuming exists',
          );
          return true;
        }
      } finally {
        client.close();
      }
    } catch (e) {
      Logger.debug('❌ Error checking booth existence: $e');
      // On any error (network, timeout, etc.), assume booth exists
      // Sync will handle the actual error
      return true;
    }
  }

  void _calculateTransferSpeed() {
    if (_uploadedBytes > 0 && 
        _stopwatch != null && 
        _stopwatch!.elapsedMilliseconds > 0) {
      final elapsedSeconds = _stopwatch!.elapsedMilliseconds / 1000;
      final bytesPerSecond = _uploadedBytes / elapsedSeconds;
      final mbps = bytesPerSecond * 8 / 1000000; // Convert to Mbps
      final speed = mbps.clamp(0.0, 1000.0);
      setState(() {
        _transferSpeed = '${speed.toStringAsFixed(2)} Mbps';
      });
    }
  }

  void _updateElapsedTime() {
    if (_stopwatch == null) return;
    final elapsed = _stopwatch!.elapsed;
    final minutes = elapsed.inMinutes;
    final seconds = elapsed.inSeconds % 60;
    setState(() {
      _elapsedTime = '$minutes:${seconds.toString().padLeft(2, '0')}';
      _eta = _calculateETA();
    });
  }
  
  String _calculateETA() {
    if (_progress >= 1.0) return 'Done';
    if (_progress == 0.0 || _stopwatch == null) return 'Calculating...';
    
    final elapsed = _stopwatch!.elapsed;
    final totalEstimatedMs = elapsed.inMilliseconds / _progress;
    final remainingMs = totalEstimatedMs - elapsed.inMilliseconds;
    
    if (remainingMs <= 0) return 'Done';
    
    final remainingSeconds = (remainingMs / 1000).round();
    final remainingMinutes = remainingSeconds ~/ 60;
    final remainingSecs = remainingSeconds % 60;
    
    if (remainingMinutes > 0) {
      return '${remainingMinutes}m ${remainingSecs}s';
    } else {
      return '${remainingSecs}s';
    }
  }


  @override
  Widget build(final BuildContext context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Title
              Row(
                children: [
                  Icon(
                    widget.forceSync ? Icons.content_copy : Icons.sync,
                    size: 32,
                    color: _hasError ? Colors.red : Colors.blue,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.forceSync
                          ? 'Clone Booth'
                          : 'Syncing Booth',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Current operation
              if (_errorMessage == null)
                Text(
                  _currentOperation,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[700],
                  ),
                  textAlign: TextAlign.center,
                )
              else
                Text(
                  _errorMessage!,
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: 16),

              // Progress bar
              if (!_hasError) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _progress,
                    minHeight: 8,
                    backgroundColor: Colors.grey[200],
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _isCompleted ? Colors.green : Colors.blue,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${(_progress * 100).toStringAsFixed(0)}%',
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
                    _buildStat('Elapsed', _elapsedTime),
                    _buildStat('ETA', _eta),
                    _buildStat('Speed', _transferSpeed),
                  ],
                ),
              ],

              const SizedBox(height: 24),

              // Action buttons
              if (_isCompleted || _hasError) ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                ),
              ] else ...[
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ),
              ],
            ],
          ),
        ),
      );

  Widget _buildStat(final String label, final String value) => Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      );
}
