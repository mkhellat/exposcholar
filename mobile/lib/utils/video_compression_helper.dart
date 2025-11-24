// Video Compression Helper utility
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

import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit_config.dart';
import 'package:ffmpeg_kit_flutter_new/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:ffmpeg_kit_flutter_new/statistics.dart';
import 'package:path_provider/path_provider.dart';

import 'logger.dart';

/// Video compression quality presets
enum VideoQuality {
  /// High quality for short videos (< 1 min)
  /// Result: 30s = ~15MB, 720p resolution
  high,
  
  /// Medium quality (recommended for most cases)
  /// Result: 30s = ~10-12MB, 720p resolution
  medium,
  
  /// Balanced quality for longer videos (> 2 min)
  /// Result: 30s = ~7-8MB, 720p resolution
  balanced,
  
  /// Space saver for very long videos (> 5 min)
  /// Result: 30s = ~5-6MB, 720p resolution
  spaceSaver,
}

/// Video compression helper using FFmpeg with Android hardware encoder
///
/// This utility compresses videos to reduce file size while maintaining
/// acceptable quality for exhibition booth videos.
///
/// **Compression Strategy:**
/// - Uses libx264 software encoder (GPL, reliable) by default
/// - MP4 container with H.264 video + AAC audio (maximum compatibility)
/// - Scales all videos to 720p (1280x720) maintaining aspect ratio
/// - Reduces bitrate from ~37 Mbps to 1.5-8 Mbps (depending on preset)
/// - Expected reduction: 80-90% file size
class VideoCompressionHelper {
  /// Compresses a video file with the specified quality preset.
  ///
  /// **Parameters:**
  /// - [inputPath]: Path to the original video file
  /// - [quality]: Quality preset (default: medium)
  /// - [onProgress]: Optional callback for compression progress (0.0-1.0)
  /// - [skipHardwareEncoder]: Skip unreliable hardware encoder (default: true)
  ///
  /// **Returns:**
  /// - Path to compressed video file, or null if compression failed
  ///
  /// **Note:** Original file is not deleted. Caller should handle cleanup.
  /// **Note:** By default, uses software encoder (libx264) for reliability.
  /// Hardware encoder (h264_mediacodec) can be enabled but may produce
  /// incompatible videos.
  static Future<String?> compressVideo(
    final String inputPath, {
    final VideoQuality quality = VideoQuality.medium,
    final void Function(double progress)? onProgress,
    final bool skipHardwareEncoder = true,
  }) async {
    Logger.debug('🎬 [VIDEO COMPRESSION] Starting compression...');
    Logger.debug('🎬 [VIDEO COMPRESSION] Input: $inputPath');
    Logger.debug('🎬 [VIDEO COMPRESSION] Quality: $quality');

    // Verify input file exists
    final inputFile = File(inputPath);
    if (!await inputFile.exists()) {
      Logger.error('❌ [VIDEO COMPRESSION] Input file does not exist');
      return null;
    }

    final originalSize = await inputFile.length();
    Logger.debug(
      '🎬 [VIDEO COMPRESSION] Original size: ${_formatBytes(originalSize)}',
    );

    // Get temporary directory for output
    final Directory tempDir = await getTemporaryDirectory();
    // Use .mp4 container - widely supported format
    final String outputPath =
        '${tempDir.path}/compressed_${DateTime.now().millisecondsSinceEpoch}.mp4';

    // Get compression settings based on quality preset
    final settings = _getCompressionSettings(quality);
    Logger.debug('🎬 [VIDEO COMPRESSION] Settings: $settings');

    // Note: Hardware encoder (h264_mediacodec) is unreliable and often produces
    // videos that don't play correctly in ExoPlayer. We skip it by default and
    // use libx264 software encoder directly for maximum compatibility.
    
    // If skipHardwareEncoder is true, go directly to software encoder
    if (skipHardwareEncoder) {
      Logger.debug(
        '🔄 [VIDEO COMPRESSION] Skipping hardware encoder, '
        'using software encoder (libx264) for reliability',
      );
      return _compressVideoFallback(
        inputPath,
        outputPath,
        originalSize,
        settings,
        quality,
        onProgress,
      );
    }

    // Detect video rotation and adjust filter accordingly
    String videoFilter = settings.videoFilter;
    double? rotation;
    try {
      final rotationResult = await _detectVideoRotation(inputPath);
      rotation = rotationResult;
      if (rotation != null && rotation != 0) {
        Logger.debug(
          '🔄 [VIDEO COMPRESSION] Detected rotation: $rotation° - '
          'applying correction',
        );
        // Add rotation correction (keep original resolution after rotation)
        // Rotation values: -90, 90, 180, -180, etc.
        String rotationFilter = '';
        if (rotation == -90 || rotation == 270) {
          rotationFilter = 'transpose=2'; // Counter-clockwise 90°
        } else if (rotation == 90 || rotation == -270) {
          rotationFilter = 'transpose=1'; // Clockwise 90°
        } else if (rotation == 180 || rotation == -180) {
          rotationFilter = 'transpose=2,transpose=2'; // 180°
        }
        videoFilter = videoFilter.isEmpty
            ? rotationFilter
            : '$rotationFilter,$videoFilter';
      }
    } catch (e) {
      Logger.warning(
        '⚠️ [VIDEO COMPRESSION] Could not detect rotation: $e',
      );
    }

    // Build FFmpeg command with hardware encoder first, software as fallback
    // Using h264_mediacodec (hardware) for speed, libx264 (software) as backup
    // Note: Hardware encoder may need special handling.
    // Use baseline profile for maximum compatibility with ExoPlayer.
    final String videoFilterPart = videoFilter.isEmpty
        ? ''
        : '-vf "$videoFilter" ';
    final String command =
        '-i "$inputPath" '
        '$videoFilterPart'
        '-c:v h264_mediacodec ' // Try hardware H.264 encoder first
        '-b:v ${settings.bitrate} ' // Target video bitrate
        '-maxrate ${settings.maxBitrate} ' // Maximum video bitrate
        '-bufsize ${settings.maxBitrate} ' // Rate control buffer
        '-g 30 ' // GOP size (keyframe every 30 frames)
        '-profile:v baseline ' // H.264 baseline profile
        '-level 3.1 ' // H.264 level 3.1
        '-pix_fmt yuv420p ' // Standard pixel format
        '-metadata:s:v:0 rotate=0 ' // Remove rotation metadata
        '-c:a aac ' // AAC audio codec
        '-b:a ${settings.audioBitrate} ' // Audio bitrate
        '-ar 48000 ' // Audio sample rate (48kHz for high quality)
        '-ac 2 ' // Stereo audio
        '-movflags +faststart ' // Optimize for streaming/web playback
        '-f mp4 ' // Force MP4 container
        '-y "$outputPath"';

    Logger.debug('🎬 [VIDEO COMPRESSION] FFmpeg command: $command');

    // Get video duration for accurate progress calculation
    double? videoDurationSeconds;
    try {
      final mediaInfoSession = await FFprobeKit.getMediaInformation(inputPath);
      final returnCode = await mediaInfoSession.getReturnCode();
      if (ReturnCode.isSuccess(returnCode)) {
        final mediaInformation = mediaInfoSession.getMediaInformation();
        if (mediaInformation != null) {
          final duration = mediaInformation.getDuration();
          if (duration != null) {
            // Duration is in milliseconds (returned as String or int)
            int? durationMs;
            if (duration is int) {
              durationMs = duration as int;
            } else {
              // ignore: unnecessary_string_interpolations
              durationMs = int.tryParse('$duration');
            }
            if (durationMs != null && durationMs > 0) {
              videoDurationSeconds = durationMs / 1000; // Convert to seconds
              Logger.debug(
                '🎬 [VIDEO COMPRESSION] Video duration: '
                '${videoDurationSeconds.toStringAsFixed(1)}s',
              );
            }
          }
        }
      }
    } catch (e) {
      Logger.warning(
        '⚠️ [VIDEO COMPRESSION] Could not get video duration: $e',
      );
    }

    // Estimate compression time: VP9 is slower than H264
    // Typically takes 1-2x video duration
    final estimatedCompressionTime = videoDurationSeconds != null
        ? videoDurationSeconds * 1.5 // VP9 compression takes ~150% of duration
        : (originalSize / (4.6 * 1024 * 1024)) * 1.5; // Estimate from size

    Logger.debug(
      '🎬 [VIDEO COMPRESSION] Estimated compression time: '
      '${estimatedCompressionTime.toStringAsFixed(1)}s',
    );

    // Set up progress callback if provided
    if (onProgress != null) {
      FFmpegKitConfig.enableStatisticsCallback(
        (final Statistics statistics) {
          final time = statistics.getTime() / 1000; // Convert to seconds
          // Calculate progress based on estimated compression time
          // Cap at 0.95 until we get completion signal
          final estimatedProgress =
              (time / estimatedCompressionTime).clamp(0.0, 0.95);
          onProgress(estimatedProgress);
        },
      );
    }

    // Execute compression
    final session = await FFmpegKit.execute(command);
    final returnCode = await session.getReturnCode();

    // Check if compression succeeded
    if (ReturnCode.isSuccess(returnCode)) {
      final compressedFile = File(outputPath);
      if (await compressedFile.exists()) {
        // STRICT VALIDATION: Check both stream info AND file size
        // Hardware encoder can sometimes create files that appear to have video
        // streams but are actually audio-only
        final compressedSize = await compressedFile.length();
        final expectedMinSize = originalSize ~/ 20; // At least 5% of original
        
        // PRIMARY CHECK: File size must be reasonable (audio-only is tiny)
        if (compressedSize < expectedMinSize) {
          Logger.error(
            '❌ [VIDEO COMPRESSION] Output file suspiciously small: '
            '${_formatBytes(compressedSize)} (expected at least '
            '${_formatBytes(expectedMinSize)}). File likely audio-only. '
            'Trying fallback...',
          );
          await compressedFile.delete();
          return _compressVideoFallback(
            inputPath,
            outputPath,
            originalSize,
            settings,
            quality,
            onProgress,
          );
        }
        
        // SECONDARY CHECK: Verify video stream exists AND has valid dimensions
        bool hasVideoStream = false;
        bool hasValidVideo = false;
        String? videoCodec;
        int? videoWidth;
        int? videoHeight;
        
        try {
          final validationSession = await FFprobeKit.getMediaInformation(
            outputPath,
          );
          final validationCode = await validationSession.getReturnCode();
          
          if (ReturnCode.isSuccess(validationCode)) {
            final mediaInfo = validationSession.getMediaInformation();
            if (mediaInfo != null) {
              final streams = mediaInfo.getStreams();
              if (streams.isNotEmpty) {
                for (int i = 0; i < streams.length; i++) {
                  final stream = streams[i];
                  final streamType = stream.getType();
                  if (streamType == 'video') {
                    hasVideoStream = true;
                    videoCodec = stream.getCodec();
                    videoWidth = stream.getWidth();
                    videoHeight = stream.getHeight();
                    
                    // Verify video has valid dimensions (not 0x0 or null)
                    if (videoWidth != null &&
                        videoHeight != null &&
                        videoWidth > 0 &&
                        videoHeight > 0) {
                      hasValidVideo = true;
                      Logger.debug(
                        '✅ [VIDEO COMPRESSION] Video stream validated: '
                        'codec=$videoCodec, ${videoWidth}x$videoHeight',
                      );
                      break;
                    } else {
                      Logger.warning(
                        '⚠️ [VIDEO COMPRESSION] Video stream has invalid '
                        'dimensions: ${videoWidth}x$videoHeight',
                      );
                    }
                  }
                }
              }
            }
          }
        } catch (e) {
          Logger.warning(
            '⚠️ [VIDEO COMPRESSION] Could not validate streams: $e',
          );
        }
        
        // STRICT CHECK: Must have valid video stream with dimensions
        if (!hasVideoStream || !hasValidVideo) {
          Logger.error(
            '❌ [VIDEO COMPRESSION] Output file missing valid video stream! '
            '(hasStream: $hasVideoStream, validVideo: $hasValidVideo, '
            'size: ${_formatBytes(compressedSize)}). '
            'Trying fallback...',
          );
          await compressedFile.delete();
          return _compressVideoFallback(
            inputPath,
            outputPath,
            originalSize,
            settings,
            quality,
            onProgress,
          );
        }
        
        Logger.debug(
          '✅ [VIDEO COMPRESSION] Output file validated: '
          'video=$videoCodec (${videoWidth}x$videoHeight), '
          'size=${_formatBytes(compressedSize)}',
        );
        
        final reduction =
            ((1 - compressedSize / originalSize) * 100).toStringAsFixed(1);

        Logger.debug(
          '✅ [VIDEO COMPRESSION] Compression successful!',
        );
        Logger.debug(
          '📊 [VIDEO COMPRESSION] Size: '
          '${_formatBytes(originalSize)} → ${_formatBytes(compressedSize)}',
        );
        Logger.debug(
          '📊 [VIDEO COMPRESSION] Reduction: $reduction%',
        );

        if (onProgress != null) {
          onProgress(1); // Signal completion
        }

        // MP4 container with H.264 video + AAC audio
        // Uses Android hardware encoder (h264_mediacodec) - no GPL needed
        // Maximum compatibility with mobile apps and web browsers
        return outputPath;
      } else {
        Logger.error(
          '❌ [VIDEO COMPRESSION] Output file was not created',
        );
      }
    } else {
      final logs = await session.getOutput();
      final returnCodeValue = returnCode?.getValue();
      Logger.error(
        '❌ [VIDEO COMPRESSION] Compression failed',
      );
      Logger.error(
        '❌ [VIDEO COMPRESSION] Return code: $returnCodeValue',
      );
      Logger.error('❌ [VIDEO COMPRESSION] Logs: $logs');

      if (onProgress != null) {
        onProgress(-1); // Signal failure
      }
    }

    // Try fallback if hardware encoder failed
    Logger.warning(
      '⚠️ [VIDEO COMPRESSION] Hardware encoder failed, '
      'trying software fallback...',
    );
    return _compressVideoFallback(
      inputPath,
      outputPath,
      originalSize,
      settings,
      quality,
      onProgress,
    );
  }

  /// Software encoder compression using libx264 (reliable, MP4 output)
  /// This is used as fallback when hardware encoder fails
  /// Outputs MP4 format (H.264 + AAC audio) - maximum compatibility
  static Future<String?> _compressVideoFallback(
    final String inputPath,
    final String outputPath,
    final int originalSize,
    final _CompressionSettings settings,
    final VideoQuality quality,
    final void Function(double progress)? onProgress,
  ) async {
    Logger.debug(
      '🔄 [VIDEO COMPRESSION] Using software encoder fallback '
      '(libx264 → MP4)',
    );

    // Detect video rotation and adjust filter accordingly
    String videoFilter = settings.videoFilter;
    double? rotation;
    try {
      final rotationResult = await _detectVideoRotation(inputPath);
      rotation = rotationResult;
      if (rotation != null && rotation != 0) {
        Logger.debug(
          '🔄 [VIDEO COMPRESSION] Detected rotation: $rotation° - '
          'applying correction',
        );
        // Add rotation correction (keep original resolution after rotation)
        String rotationFilter = '';
        if (rotation == -90 || rotation == 270) {
          rotationFilter = 'transpose=2'; // Counter-clockwise 90°
        } else if (rotation == 90 || rotation == -270) {
          rotationFilter = 'transpose=1'; // Clockwise 90°
        } else if (rotation == 180 || rotation == -180) {
          rotationFilter = 'transpose=2,transpose=2'; // 180°
        }
        videoFilter = videoFilter.isEmpty
            ? rotationFilter
            : '$rotationFilter,$videoFilter';
      }
    } catch (e) {
      Logger.warning(
        '⚠️ [VIDEO COMPRESSION] Could not detect rotation: $e',
      );
    }

    // Build FFmpeg command using libx264 software encoder (GPL, reliable)
    // This produces MP4 with H.264 video - same format as hardware encoder
    // Use baseline profile for maximum compatibility with ExoPlayer
    // Scale to 720p (1280x720) maintaining aspect ratio
    final String videoFilterPart = videoFilter.isEmpty
        ? ''
        : '-vf "$videoFilter" ';
    final String command =
        '-i "$inputPath" '
        '$videoFilterPart'
        '-c:v libx264 ' // Software H.264 encoder (GPL, reliable)
        '-preset medium ' // Encoding speed vs compression tradeoff
        '-crf 23 ' // Quality factor (lower = better, 23 is good)
        '-b:v ${settings.bitrate} ' // Target video bitrate
        '-maxrate ${settings.maxBitrate} ' // Maximum video bitrate
        '-bufsize ${settings.maxBitrate} ' // Rate control buffer
        '-profile:v baseline ' // H.264 baseline profile
        '-level 3.1 ' // H.264 level 3.1
        '-pix_fmt yuv420p ' // Standard pixel format
        '-metadata:s:v:0 rotate=0 ' // Remove rotation metadata
        '-g 30 ' // GOP size (keyframe every 30 frames)
        '-c:a aac ' // AAC audio codec
        '-b:a ${settings.audioBitrate} ' // Audio bitrate
        '-ar 48000 ' // Audio sample rate (48kHz)
        '-ac 2 ' // Stereo audio
        '-movflags +faststart ' // Optimize for streaming/web playback
        '-f mp4 ' // Force MP4 container
        '-y "$outputPath"';

    Logger.debug('🎬 [VIDEO COMPRESSION] Fallback command: $command');

    // Get video duration for progress tracking
    double? videoDurationSeconds;
    try {
      final mediaInfoSession = await FFprobeKit.getMediaInformation(inputPath);
      final returnCode = await mediaInfoSession.getReturnCode();
      if (ReturnCode.isSuccess(returnCode)) {
        final mediaInformation = mediaInfoSession.getMediaInformation();
        if (mediaInformation != null) {
          final duration = mediaInformation.getDuration();
          if (duration != null) {
            int? durationMs;
            if (duration is int) {
              durationMs = duration as int;
            } else {
              // ignore: unnecessary_string_interpolations
              durationMs = int.tryParse('$duration');
            }
            if (durationMs != null && durationMs > 0) {
              videoDurationSeconds = durationMs / 1000;
            }
          }
        }
      }
    } catch (e) {
      Logger.warning(
        '⚠️ [VIDEO COMPRESSION] Could not get video duration: $e',
      );
    }

    // Estimate compression time (libx264 is slower but reliable)
    final estimatedCompressionTime = videoDurationSeconds != null
        ? videoDurationSeconds * 2 // Software encoding takes ~2x duration
        : 60.0; // Default estimate for 30s videos

    // Set up progress callback
    if (onProgress != null) {
      FFmpegKitConfig.enableStatisticsCallback(
        (final Statistics statistics) {
          final time = statistics.getTime() / 1000; // Convert to seconds
          final estimatedProgress =
              (time / estimatedCompressionTime).clamp(0.0, 0.95);
          onProgress(estimatedProgress);
        },
      );
    }

    // Execute fallback compression
    final session = await FFmpegKit.execute(command);
    final returnCode = await session.getReturnCode();

    if (ReturnCode.isSuccess(returnCode)) {
      final compressedFile = File(outputPath);
      if (await compressedFile.exists()) {
        final compressedSize = await compressedFile.length();
        final reduction =
            ((1 - compressedSize / originalSize) * 100).toStringAsFixed(1);

        Logger.debug(
          '✅ [VIDEO COMPRESSION] Fallback compression successful!',
        );
        Logger.debug(
          '📊 [VIDEO COMPRESSION] Size: '
          '${_formatBytes(originalSize)} → ${_formatBytes(compressedSize)}',
        );
        Logger.debug(
          '📊 [VIDEO COMPRESSION] Reduction: $reduction%',
        );
        // Validate output has video stream
        bool hasValidVideo = false;
        try {
          final validationSession = await FFprobeKit.getMediaInformation(
            outputPath,
          );
          final validationCode = await validationSession.getReturnCode();
          if (ReturnCode.isSuccess(validationCode)) {
            final mediaInfo = validationSession.getMediaInformation();
            if (mediaInfo != null) {
              final streams = mediaInfo.getStreams();
              if (streams.isNotEmpty) {
                for (int i = 0; i < streams.length; i++) {
                  final stream = streams[i];
                  if (stream.getType() == 'video') {
                    final width = stream.getWidth();
                    final height = stream.getHeight();
                    if (width != null &&
                        height != null &&
                        width > 0 &&
                        height > 0) {
                      hasValidVideo = true;
                      break;
                    }
                  }
                }
              }
            }
          }
        } catch (e) {
          Logger.warning(
            '⚠️ [VIDEO COMPRESSION] Could not validate fallback output: $e',
          );
        }

        if (!hasValidVideo) {
          Logger.error(
            '❌ [VIDEO COMPRESSION] Software encoder output also invalid!',
          );
          await compressedFile.delete();
          return null;
        }

        Logger.debug(
          '✅ [VIDEO COMPRESSION] Compression successful using software '
          'encoder (libx264 → MP4). Video is reliable and playable.',
        );

        if (onProgress != null) {
          onProgress(1);
        }

        return outputPath;
      }
    } else {
      final logs = await session.getOutput();
      Logger.error(
        '❌ [VIDEO COMPRESSION] Fallback compression also failed',
      );
      Logger.error('❌ [VIDEO COMPRESSION] Fallback logs: $logs');
    }

    return null;
  }

  /// Compresses a video with adaptive quality based on video duration.
  static Future<String?> compressVideoAdaptive(
    final String inputPath, {
    final void Function(double progress)? onProgress,
  }) async {
    final inputFile = File(inputPath);
    final fileSize = await inputFile.length();
    final estimatedDurationSeconds = fileSize / (4.6 * 1024 * 1024);

    Logger.debug(
      '🎬 [VIDEO COMPRESSION] Estimated duration: '
      '${estimatedDurationSeconds.toStringAsFixed(1)}s',
    );

    final VideoQuality quality;
    if (estimatedDurationSeconds <= 60) {
      quality = VideoQuality.high;
    } else if (estimatedDurationSeconds <= 120) {
      quality = VideoQuality.medium;
    } else if (estimatedDurationSeconds <= 300) {
      quality = VideoQuality.balanced;
    } else {
      quality = VideoQuality.spaceSaver;
    }

    Logger.debug(
      '🎬 [VIDEO COMPRESSION] Selected quality: $quality '
      '(based on ${estimatedDurationSeconds.toStringAsFixed(1)}s duration)',
    );

    return compressVideo(
      inputPath,
      quality: quality,
      onProgress: onProgress,
    );
  }

  /// Gets compression settings for a quality preset
  static _CompressionSettings _getCompressionSettings(
    final VideoQuality quality,
  ) {
    switch (quality) {
      case VideoQuality.high:
        return _CompressionSettings(
          videoFilter:
              'scale=1280:720:force_original_aspect_ratio=decrease,'
              'scale=trunc(iw/2)*2:trunc(ih/2)*2',
          // crf not used with hardware encoder, kept for compatibility
          crf: '23',
          bitrate: '8M', // Increased for high quality
          maxBitrate: '12M', // Increased max bitrate
          minBitrate: '4M', // Increased min bitrate
          speed: '0', // Not used with hardware encoder
          audioBitrate: '192k', // Higher audio quality
        );
      case VideoQuality.medium:
        return _CompressionSettings(
          videoFilter:
              'scale=1280:720:force_original_aspect_ratio=decrease,'
              'scale=trunc(iw/2)*2:trunc(ih/2)*2',
          crf: '23',
          bitrate: '3M',
          maxBitrate: '5M',
          minBitrate: '1M',
          speed: '0',
          audioBitrate: '96k',
        );
      case VideoQuality.balanced:
        return _CompressionSettings(
          videoFilter:
              'scale=1280:720:force_original_aspect_ratio=decrease,'
              'scale=trunc(iw/2)*2:trunc(ih/2)*2',
          crf: '23',
          bitrate: '2M',
          maxBitrate: '3M',
          minBitrate: '800k',
          speed: '0',
          audioBitrate: '64k',
        );
      case VideoQuality.spaceSaver:
        return _CompressionSettings(
          videoFilter:
              'scale=1280:720:force_original_aspect_ratio=decrease,'
              'scale=trunc(iw/2)*2:trunc(ih/2)*2',
          crf: '23',
          bitrate: '1.5M',
          maxBitrate: '2M',
          minBitrate: '500k',
          speed: '0',
          audioBitrate: '64k',
        );
    }
  }

  /// Detects video rotation from metadata
  /// Returns rotation angle in degrees, or null if not found/error
  static Future<double?> _detectVideoRotation(final String videoPath) async {
    try {
      final session = await FFprobeKit.getMediaInformation(videoPath);
      final returnCode = await session.getReturnCode();
      
      if (!ReturnCode.isSuccess(returnCode)) {
        return null;
      }
      
      // Parse FFprobe output for rotation information
      // Rotation format: "displaymatrix: rotation of -90.00 degrees"
      // Parse logs for rotation metadata
      final logs = await session.getOutput();
      if (logs != null && logs.contains('rotation of')) {
        // Extract rotation value
        final rotationMatch = RegExp(r'rotation of ([-\d.]+)').firstMatch(logs);
        if (rotationMatch != null) {
          final rotationStr = rotationMatch.group(1);
          if (rotationStr != null) {
            final rotation = double.tryParse(rotationStr);
            Logger.debug(
              '🔄 [VIDEO COMPRESSION] Detected rotation from logs: $rotation°',
            );
            return rotation;
          }
        }
      }
      
      return null;
    } catch (e) {
      Logger.warning(
        '⚠️ [VIDEO COMPRESSION] Error detecting rotation: $e',
      );
      return null;
    }
  }

  /// Formats bytes into human-readable string
  static String _formatBytes(final int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    } else if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    } else {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
    }
  }
}

/// Internal class for compression settings
class _CompressionSettings {
  _CompressionSettings({
    required this.videoFilter,
    required this.crf,
    required this.bitrate,
    required this.maxBitrate,
    required this.minBitrate,
    required this.speed,
    required this.audioBitrate,
  });

  final String videoFilter;
  final String crf;
  final String bitrate;
  final String maxBitrate;
  final String minBitrate;
  final String speed;
  final String audioBitrate;

  @override
  String toString() =>
      'filter=$videoFilter, crf=$crf, bitrate=$bitrate, '
      'max=$maxBitrate, min=$minBitrate, speed=$speed, audio=$audioBitrate';
}
