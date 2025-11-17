import 'dart:io';

import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:path_provider/path_provider.dart';

import 'logger.dart';

/// Helper class to generate video thumbnails using FFmpeg
class VideoThumbnailHelper {
  /// Generate a thumbnail from a video file
  /// Extracts a frame at 1 second (or at the start if video is shorter)
  /// Returns the path to the thumbnail image, or null if generation failed
  static Future<String?> generateThumbnail(
    final String videoPath, {
    final int timeSeconds = 1,
    final int width = 320,
    final int height = 240,
  }) async {
    try {
      final videoFile = File(videoPath);
      if (!await videoFile.exists()) {
        Logger.warning(
          '⚠️ [VIDEO THUMBNAIL] Video file does not exist: $videoPath',
        );
        return null;
      }

      // Get thumbnail output path
      final tempDir = await getTemporaryDirectory();
      final thumbnailPath =
          '${tempDir.path}/thumb_${DateTime.now().millisecondsSinceEpoch}_${videoPath.split('/').last}.jpg';

      // Build FFmpeg command to extract frame
      // -ss: seek to specific time
      // -i: input video
      // -vframes 1: extract only 1 frame
      // -vf: scale to desired size
      // -q:v: quality (2 = high quality)
      final String command =
          '-ss $timeSeconds '
          '-i "$videoPath" '
          '-vframes 1 '
          '-vf "scale=$width:$height:force_original_aspect_ratio=decrease,pad=$width:$height:(ow-iw)/2:(oh-ih)/2" '
          '-q:v 2 '
          '-y "$thumbnailPath"';

      Logger.debug(
        '🎬 [VIDEO THUMBNAIL] Generating thumbnail: $videoPath',
      );
      Logger.debug('🎬 [VIDEO THUMBNAIL] Command: $command');

      // Execute FFmpeg
      final session = await FFmpegKit.execute(command);
      final returnCode = await session.getReturnCode();

      if (ReturnCode.isSuccess(returnCode)) {
        final thumbnailFile = File(thumbnailPath);
        if (await thumbnailFile.exists()) {
          final size = await thumbnailFile.length();
          if (size > 0) {
            Logger.debug(
              '✅ [VIDEO THUMBNAIL] Thumbnail generated: $thumbnailPath',
            );
            return thumbnailPath;
          } else {
            Logger.warning(
              '⚠️ [VIDEO THUMBNAIL] Thumbnail file is empty',
            );
            await thumbnailFile.delete();
          }
        } else {
          Logger.warning(
            '⚠️ [VIDEO THUMBNAIL] Thumbnail file was not created',
          );
        }
      } else {
        final logs = await session.getOutput();
        Logger.warning(
          '⚠️ [VIDEO THUMBNAIL] Failed to generate thumbnail',
        );
        Logger.debug('⚠️ [VIDEO THUMBNAIL] Logs: $logs');
      }
    } catch (e) {
      Logger.error('❌ [VIDEO THUMBNAIL] Error generating thumbnail: $e');
    }

    return null;
  }
}
