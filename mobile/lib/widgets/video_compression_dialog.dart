// Video Compression Dialog component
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

import '../utils/logger.dart';
import '../utils/video_compression_helper.dart';

/// Result of video compression operation
class CompressionResult {
  /// Creates a compression result
  CompressionResult({
    required this.success,
    this.compressedPath,
    this.originalSize,
    this.compressedSize,
    this.errorMessage,
  });

  /// Whether compression was successful
  final bool success;
  
  /// Path to compressed video file
  final String? compressedPath;
  
  /// Original file size in bytes
  final int? originalSize;
  
  /// Compressed file size in bytes
  final int? compressedSize;
  
  /// Error message if compression failed
  final String? errorMessage;
}

/// Dialog widget for video compression with progress tracking
class VideoCompressionDialog extends StatefulWidget {
  /// Creates a video compression dialog
  const VideoCompressionDialog({
    required this.videoPath,
    required this.onComplete,
    super.key,
  });

  /// Path to the video file to compress
  final String videoPath;
  
  /// Callback called when compression completes
  final void Function(CompressionResult result) onComplete;

  @override
  State<VideoCompressionDialog> createState() =>
      _VideoCompressionDialogState();
}

class _VideoCompressionDialogState extends State<VideoCompressionDialog> {
  double _progress = 0;
  String _status = 'Preparing...';
  int? _originalSize;
  int? _compressedSize;
  String? _errorMessage;
  bool _isCompressing = true;
  Timer? _elapsedTimer;
  int _elapsedSeconds = 0;

  @override
  void initState() {
    super.initState();
    _startCompression();
  }

  @override
  void dispose() {
    _elapsedTimer?.cancel();
    super.dispose();
  }

  Future<void> _startCompression() async {
    Logger.debug(
      '🎬 [COMPRESSION DIALOG] Starting compression for: '
      '${widget.videoPath}',
    );
    
    // Get original file size
    final originalFile = File(widget.videoPath);
    if (await originalFile.exists()) {
      _originalSize = await originalFile.length();
      Logger.debug(
        '🎬 [COMPRESSION DIALOG] Original size: $_originalSize bytes',
      );
    } else {
      Logger.error('🎬 [COMPRESSION DIALOG] Video file does not exist!');
    }

    // Start elapsed time timer
    _elapsedTimer = Timer.periodic(
      const Duration(seconds: 1),
      (final timer) {
        if (mounted) {
          setState(() {
            _elapsedSeconds++;
          });
        }
      },
    );

    // Start compression
    setState(() {
      _status = 'Compressing video...';
      _progress = 0.0;
    });

    try {
      Logger.debug(
        '🎬 [COMPRESSION DIALOG] Calling '
        'VideoCompressionHelper.compressVideo',
      );
      final compressedPath = await VideoCompressionHelper.compressVideo(
        widget.videoPath,
        quality: VideoQuality.medium,
        skipHardwareEncoder: false, // Try hardware encoder first
        onProgress: (final progress) {
          Logger.debug(
            '🎬 [COMPRESSION DIALOG] Progress callback: '
            '${(progress * 100).toStringAsFixed(0)}%',
          );
          if (mounted && progress >= 0 && progress <= 1) {
            setState(() {
              _progress = progress;
              _status = progress >= 1.0
                  ? 'Finalizing...'
                  : 'Compressing... '
                      '${(progress * 100).toStringAsFixed(0)}%';
            });
          }
        },
      );
      Logger.debug(
        '🎬 [COMPRESSION DIALOG] Compression returned: $compressedPath',
      );

      if (compressedPath != null) {
        // Get compressed file size from temp file
        final compressedFile = File(compressedPath);
        if (await compressedFile.exists()) {
          // Get compressed file size (will be used after copy)

          // Replace original with compressed
          final originalFile = File(widget.videoPath);
          if (await originalFile.exists()) {
            // Delete original
            await originalFile.delete();
            // Copy compressed to original location (keeps original filename)
            await compressedFile.copy(widget.videoPath);
            // Delete temp compressed file
            await compressedFile.delete();

            // Verify the replacement was successful
            final replacedFile = File(widget.videoPath);
            if (await replacedFile.exists()) {
              _compressedSize = await replacedFile.length();
              
              setState(() {
                _isCompressing = false;
                _status = 'Compression successful!';
                _progress = 1.0;
              });

              // Return success with compressed path
              // (which is now original path)
              if (mounted) {
                widget.onComplete(
                  CompressionResult(
                    success: true,
                    compressedPath: widget.videoPath,
                    originalSize: _originalSize,
                    compressedSize: _compressedSize,
                  ),
                );
              }
            } else {
              _handleError('Failed to verify compressed file');
            }
          } else {
            _handleError('Original file was deleted before copy');
          }
        } else {
          _handleError('Compressed file was not created');
        }
      } else {
        _handleError('Compression returned null path');
      }
    } catch (e) {
      _handleError('Compression failed: $e');
    }
  }

  void _handleError(final String error) {
    Logger.error('❌ [COMPRESSION DIALOG] $error');
    setState(() {
      _isCompressing = false;
      _errorMessage = error;
      _status = 'Compression failed';
    });
    _elapsedTimer?.cancel();
    if (mounted) {
      widget.onComplete(
        CompressionResult(
          success: false,
          errorMessage: error,
          originalSize: _originalSize,
        ),
      );
    }
  }

  String _formatElapsedTime() {
    final minutes = _elapsedSeconds ~/ 60;
    final seconds = _elapsedSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  String _formatSize(final int? bytes) {
    if (bytes == null) return 'Unknown';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  double? _getReductionPercent() {
    if (_originalSize == null || _compressedSize == null) return null;
    if (_originalSize == 0) return null;
    return (1 - _compressedSize! / _originalSize!) * 100;
  }

  @override
  Widget build(final BuildContext context) => AlertDialog(
        title: const Text('Compressing Video'),
        content: SizedBox(
          width: double.maxFinite,
          child: _isCompressing
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    LinearProgressIndicator(value: _progress),
                    const SizedBox(height: 16),
                    Text(_status),
                    const SizedBox(height: 8),
                    Text(
                      'Elapsed: ${_formatElapsedTime()}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                )
              : _errorMessage != null
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error, color: Colors.red, size: 48),
                        const SizedBox(height: 16),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.check_circle,
                          color: Colors.green,
                          size: 48,
                        ),
                        const SizedBox(height: 16),
                        const Text('Compression complete!'),
                        const SizedBox(height: 16),
                        Text(
                          'Original: ${_formatSize(_originalSize)}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        Text(
                          'Compressed: ${_formatSize(_compressedSize)}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        if (_getReductionPercent() != null)
                          Text(
                            'Reduction: '
                            '${_getReductionPercent()!.toStringAsFixed(1)}%',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                          ),
                      ],
                    ),
        ),
        actions: _isCompressing
            ? null
            : [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text('Done'),
                ),
              ],
        );
}
