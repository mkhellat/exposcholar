// UI screen: Video Player Screen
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
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../utils/logger.dart';

/// A screen that displays and plays a video file using VLC/MediaKit.
///
/// This screen provides a full-screen video player with:
/// - Play/pause controls
/// - Video progress tracking
/// - Full-screen video display
/// - Close button to exit the player
class VideoPlayerScreen extends StatefulWidget {
  /// Creates a VideoPlayerScreen with the specified video path.
  const VideoPlayerScreen({super.key, required this.videoPath});

  /// The file path of the video to play.
  final String videoPath;

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late final Player _player;
  late final VideoController _videoController;
  bool _isInitialized = false;
  bool _isPlaying = false;
  bool _hasError = false;
  String? _errorMessage;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  StreamSubscription<void>? _playingSubscription;
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration>? _durationSubscription;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    // Check if file exists
    final videoFile = File(widget.videoPath);
    if (!await videoFile.exists()) {
      setState(() {
        _hasError = true;
        _errorMessage = 'Video file not found: ${widget.videoPath}';
      });
      Logger.error('❌ [VIDEO PLAYER] File not found: ${widget.videoPath}');
      return;
    }

    final fileSize = await videoFile.length();
    Logger.debug(
      '🎬 [VIDEO PLAYER] Initializing video: '
      '${widget.videoPath} (${_formatBytes(fileSize)})',
    );

    try {
      // Initialize the player
      _player = Player();
      
      // Set up video controller with player
      _videoController = VideoController(_player);

      // Listen to player state changes
      _playingSubscription = _player.stream.playing.listen((final playing) {
        if (mounted) {
          setState(() {
            _isPlaying = playing;
          });
        }
      });

      // Listen to position updates
      _positionSubscription = _player.stream.position.listen((final position) {
        if (mounted) {
          setState(() {
            _position = position;
          });
        }
      });

      // Listen to duration updates
      _durationSubscription = _player.stream.duration.listen((final duration) {
        if (mounted) {
          setState(() {
            _duration = duration;
            if (!_isInitialized && duration > Duration.zero) {
              _isInitialized = true;
              Logger.debug(
                '✅ [VIDEO PLAYER] Video initialized successfully: '
                'duration: $duration',
              );
            }
          });
        }
      });

      // Listen for errors
      _player.stream.error.listen((final error) {
        Logger.error('❌ [VIDEO PLAYER] Player error: $error');
        if (mounted) {
          setState(() {
            _hasError = true;
            _errorMessage = error;
          });
        }
      });

      // Open the video file
      await _player.open(Media(widget.videoPath));

      // Auto-play when ready
      if (mounted) {
        await _player.play();
        setState(() {
          _isPlaying = true;
        });
      }

      Logger.debug('✅ [VIDEO PLAYER] Video file opened successfully');
    } catch (e, stackTrace) {
      Logger.error('❌ [VIDEO PLAYER] Error initializing video: $e');
      Logger.error('❌ [VIDEO PLAYER] Stack trace: $stackTrace');
      if (mounted) {
        setState(() {
          _hasError = true;
          _errorMessage = 'Failed to initialize video: $e';
        });
      }
    }
  }

  @override
  void dispose() {
    _playingSubscription?.cancel();
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _player.dispose();
    super.dispose();
  }

  String _formatBytes(final int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String _formatDuration(final Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  void _togglePlayPause() {
    if (_hasError) {
      // Retry on error
      setState(() {
        _hasError = false;
        _errorMessage = null;
        _isInitialized = false;
      });
      _initializePlayer();
      return;
    }

    if (_isPlaying) {
      _player.pause();
    } else {
      _player.play();
    }
  }

  void _seekTo(final double progress) {
    if (_duration > Duration.zero) {
      final position = Duration(
        milliseconds: (_duration.inMilliseconds * progress).round(),
      );
      _player.seek(position);
    }
  }

  @override
  // ignore: prefer_expression_function_bodies
  Widget build(final BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Video Player'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: _hasError
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 64,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Video Playback Error',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _errorMessage ?? 'Unknown error',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.white70,
                          ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: _togglePlayPause,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              )
            : _isInitialized
                ? Column(
                    children: [
                      Expanded(
                        child: Center(
                          child: Video(
                            controller: _videoController,
                            controls: AdaptiveVideoControls,
                            fill: Colors.black,
                          ),
                        ),
                      ),
                      // Custom progress bar
                      if (_duration > Duration.zero)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              Slider(
                                value: _position.inMilliseconds /
                                    _duration.inMilliseconds,
                                onChanged: _seekTo,
                                activeColor: Colors.red,
                                inactiveColor: Colors.grey,
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _formatDuration(_position),
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                      ),
                                    ),
                                    Text(
                                      _formatDuration(_duration),
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  )
                : const CircularProgressIndicator(color: Colors.white),
      ),
      floatingActionButton: _isInitialized && !_hasError
          ? FloatingActionButton(
              onPressed: _togglePlayPause,
              backgroundColor: Colors.black54,
              child: Icon(
                _isPlaying ? Icons.pause : Icons.play_arrow,
                color: Colors.white,
              ),
            )
          : null,
    );
  }
}
