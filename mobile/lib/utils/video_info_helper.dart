// Video Info Helper utility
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

import 'package:ffmpeg_kit_flutter_new/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';

import 'logger.dart';

/// Video file information model
class VideoInfo {
  /// Creates a VideoInfo instance
  VideoInfo({
    required this.fileSizeBytes,
    this.durationMs,
    this.resolution,
    this.bitrate,
    this.codec,
  });

  /// File size in bytes
  final int fileSizeBytes;
  
  /// Duration in milliseconds
  final int? durationMs;
  
  /// Resolution string (e.g., "1920x1080")
  final String? resolution;
  
  /// Bitrate string (e.g., "4000k" or "4M")
  final String? bitrate;
  
  /// Video codec name
  final String? codec;

  /// Format duration as "M:SS" or "MM:SS"
  String get formattedDuration {
    if (durationMs == null) return 'Unknown';
    final totalSeconds = (durationMs! / 1000).round();
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    // Format as "M:SS" or "MM:SS" (no leading zero for minutes)
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  /// Format file size as human-readable string
  String get formattedSize {
    final bytes = fileSizeBytes;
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

  /// Format bitrate as human-readable string
  String get formattedBitrate {
    if (bitrate == null) return 'Unknown';
    // Try to parse as number and format
    final bitrateStr = bitrate!.toLowerCase();
    if (bitrateStr.endsWith('k')) {
      final value = double.tryParse(
        bitrateStr.substring(0, bitrateStr.length - 1),
      );
      if (value != null) {
        if (value >= 1000) {
          return '${(value / 1000).toStringAsFixed(1)} Mbps';
        }
        return '${value.toStringAsFixed(0)} kbps';
      }
    } else if (bitrateStr.endsWith('m')) {
      final value = double.tryParse(
        bitrateStr.substring(0, bitrateStr.length - 1),
      );
      if (value != null) {
        return '${value.toStringAsFixed(1)} Mbps';
      }
    }
    return bitrate!;
  }
}

/// Helper class to extract video information using FFprobe
class VideoInfoHelper {
  /// Gets detailed information about a video file
  static Future<VideoInfo?> getVideoInfo(final String videoPath) async {
    try {
      final file = File(videoPath);
      if (!await file.exists()) {
        Logger.warning(
          '⚠️ [VIDEO INFO] File does not exist: $videoPath',
        );
        return null;
      }

      final fileSizeBytes = await file.length();

      final session = await FFprobeKit.getMediaInformation(videoPath);
      final returnCode = await session.getReturnCode();

      if (!ReturnCode.isSuccess(returnCode)) {
        Logger.warning(
          '⚠️ [VIDEO INFO] Failed to get media information',
        );
        return VideoInfo(fileSizeBytes: fileSizeBytes);
      }

      final mediaInfo = session.getMediaInformation();
      if (mediaInfo == null) {
        return VideoInfo(fileSizeBytes: fileSizeBytes);
      }

      // Get duration
      int? durationMs;
      final duration = mediaInfo.getDuration();
      if (duration != null) {
        if (duration is int) {
          durationMs = duration as int;
        } else {
          // ignore: unnecessary_string_interpolations
          durationMs = int.tryParse('$duration');
        }
      }

      // Get stream information
      String? resolution;
      String? bitrate;
      String? codec;
      final streams = mediaInfo.getStreams();
      if (streams.isNotEmpty) {
        for (int i = 0; i < streams.length; i++) {
          final stream = streams[i];
          final streamType = stream.getType();
          if (streamType == 'video') {
            // Get width and height for resolution
            final width = stream.getWidth();
            final height = stream.getHeight();
            if (width != null && height != null) {
              resolution = '${width}x$height';
            }

            // Get bitrate
            final streamBitrate = stream.getBitrate();
            if (streamBitrate != null) {
              int? bitrateInt;
              if (streamBitrate is int) {
                bitrateInt = streamBitrate as int;
              } else {
                // ignore: unnecessary_string_interpolations
                bitrateInt = int.tryParse('$streamBitrate');
              }
              if (bitrateInt != null && bitrateInt > 0) {
                // Convert from bps to kbps or Mbps
                if (bitrateInt >= 1000000) {
                  bitrate = '${(bitrateInt / 1000000).toStringAsFixed(1)}M';
                } else {
                  bitrate = '${(bitrateInt / 1000).toStringAsFixed(0)}k';
                }
              }
            }

            // Get codec
            codec = stream.getCodec();
            break; // Only get first video stream
          }
        }
      }

      return VideoInfo(
        fileSizeBytes: fileSizeBytes,
        durationMs: durationMs,
        resolution: resolution,
        bitrate: bitrate,
        codec: codec,
      );
    } catch (e) {
      Logger.error('❌ [VIDEO INFO] Error getting video info: $e');
      return null;
    }
  }
}
