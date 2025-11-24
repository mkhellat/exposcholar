// Data Export Helper utility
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

import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'database_helper.dart';
import 'logger.dart';

/// Progress information for export operations.
class ExportProgress {
  /// Creates export progress information.
  ExportProgress({
    required this.step,
    required this.message,
    required this.progress,
    this.current,
    this.total,
  });

  /// Current step identifier (e.g., "estimating", "copying_media").
  final String step;

  /// Human-readable message describing current operation.
  final String message;

  /// Progress from 0.0 to 1.0.
  final double progress;

  /// Current item count (if applicable).
  final int? current;

  /// Total item count (if applicable).
  final int? total;
}

/// Callback type for export progress updates.
typedef ExportProgressCallback = void Function(ExportProgress update);

/// Helper for exporting app data to ZIP backup files.
class DataExportHelper {
  /// Estimates the size of data to be exported.
  ///
  /// Returns a map with:
  /// - `boothCount`: Number of booths
  /// - `itemCount`: Number of items
  /// - `mediaBytes`: Total size of media files
  /// - `estimatedTotalBytes`: Estimated total export size
  static Future<Map<String, int>> estimateExportSizes() async {
    int booths = 0;
    int items = 0;
    int mediaBytes = 0;

    // Count DB rows
    final db = await DatabaseHelper.instance.database;
    final boothsRows = await db.rawQuery('SELECT COUNT(*) AS c FROM booths');
    final itemsRows = await db.rawQuery('SELECT COUNT(*) AS c FROM items');
    booths = (boothsRows.first['c'] as int?) ?? 0;
    items = (itemsRows.first['c'] as int?) ?? 0;

    // Scan media directories
    final docs = await getApplicationDocumentsDirectory();
    final dirs = [
      Directory(p.join(docs.path, 'booth_images')),
      Directory(p.join(docs.path, 'booth_videos')),
      Directory(p.join(docs.path, 'item_images')),
    ];

    for (final dir in dirs) {
      if (await dir.exists()) {
        await for (final entity in dir.list(
          recursive: true,
          followLinks: false,
        )) {
          if (entity is File) {
            mediaBytes += await entity.length();
          }
        }
      }
    }

    // Estimate JSON size as small overhead (~1% of media size)
    final estimatedTotal = (mediaBytes * 1.01).toInt();

    return {
      'boothCount': booths,
      'itemCount': items,
      'mediaBytes': mediaBytes,
      'estimatedTotalBytes': estimatedTotal,
    };
  }

  /// Exports all app data to a ZIP file.
  ///
  /// Creates a backup ZIP containing:
  /// - Database records (booths and items as JSON)
  /// - All media files (images and videos)
  /// - Manifest file with metadata
  ///
  /// [targetDir] is the directory where the ZIP will be created.
  /// [onProgress] is called periodically with progress updates.
  ///
  /// Returns the created ZIP file.
  static Future<File> exportAllData({
    required final Directory targetDir,
    required final ExportProgressCallback onProgress,
  }) async {
    onProgress(ExportProgress(
      step: 'precheck',
      message: 'Estimating export size…',
      progress: 0,
    ),);
    final estimation = await estimateExportSizes();

    // Build temp working directory
    final tempDir = await getTemporaryDirectory();
    final workDir = Directory(
      p.join(
        tempDir.path,
        'exposcholar_export_${DateTime.now().millisecondsSinceEpoch}',
      ),
    );
    await workDir.create(recursive: true);

    try {
      // 1) Write data JSON files
      onProgress(ExportProgress(
        step: 'dump_json',
        message: 'Exporting database records…',
        progress: 0.1,
      ),);
      final db = await DatabaseHelper.instance.database;
      final booths = await db.query('booths');
      final items = await db.query('items');

      final dataDir = Directory(p.join(workDir.path, 'data'));
      await dataDir.create(recursive: true);
      await File(p.join(dataDir.path, 'booths.json'))
          .writeAsString(jsonEncode(booths));
      await File(p.join(dataDir.path, 'items.json'))
          .writeAsString(jsonEncode(items));

      // 2) Prepare ZIP
      onProgress(ExportProgress(
        step: 'prepare_zip',
        message: 'Creating backup archive…',
        progress: 0.2,
      ),);

      // 3) Create manifest
      final manifest = {
        'version': '1.0',
        'exportDate': DateTime.now().toIso8601String(),
        'boothCount': estimation['boothCount'],
        'itemCount': estimation['itemCount'],
        'mediaBytes': estimation['mediaBytes'],
      };
      await File(p.join(workDir.path, 'manifest.json'))
          .writeAsString(jsonEncode(manifest));

      // 4) Build ZIP
      final timestamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '')
          .replaceAll('.', '');
      final zipName = 'exposcholar-backup-$timestamp.zip';
      final outFile = File(p.join(targetDir.path, zipName));
      final encoder = ZipFileEncoder()..create(outFile.path);

      // Add manifest and data files with explicit archive paths
      Logger.debug('📦 [EXPORT] Adding manifest.json');
      // ignore: unawaited_futures, cascade_invocations
      encoder.addFile(
        File(p.join(workDir.path, 'manifest.json')),
        'manifest.json',
      );
      Logger.debug('📦 [EXPORT] Adding data/booths.json');
      // ignore: unawaited_futures, cascade_invocations
      encoder.addFile(
        File(p.join(dataDir.path, 'booths.json')),
        'data/booths.json',
      );
      Logger.debug('📦 [EXPORT] Adding data/items.json');
      // ignore: unawaited_futures, cascade_invocations
      encoder.addFile(
        File(p.join(dataDir.path, 'items.json')),
        'data/items.json',
      );

      // Add media directories
      final docs = await getApplicationDocumentsDirectory();
      final sources = <String, String>{
        p.join(docs.path, 'booth_images'): 'media/booth_images',
        p.join(docs.path, 'booth_videos'): 'media/booth_videos',
        p.join(docs.path, 'item_images'): 'media/item_images',
      };

      int filesAdded = 0;
      int totalFiles = 0;
      for (final src in sources.keys) {
        final dir = Directory(src);
        if (await dir.exists()) {
          await for (final e in dir.list(
            recursive: true,
            followLinks: false,
          )) {
            if (e is File) totalFiles++;
          }
        }
      }

      for (final entry in sources.entries) {
        final srcDir = Directory(entry.key);
        final destPrefix = entry.value;
        if (await srcDir.exists()) {
          await for (final e in srcDir.list(
            recursive: true,
            followLinks: false,
          )) {
            if (e is File) {
              final rel = p.relative(e.path, from: srcDir.path);
              // Normalize path separators to forward slashes for ZIP archive
              final archivePath = p.join(destPrefix, rel).replaceAll(r'\', '/');
              // ignore: unawaited_futures
              encoder.addFile(e, archivePath);
              filesAdded++;
              final prog = totalFiles == 0 ? 1 : filesAdded / totalFiles;
              onProgress(ExportProgress(
                step: 'zipping',
                message: 'Adding media ($filesAdded/$totalFiles)…',
                progress: 0.2 + 0.7 * prog,
                current: filesAdded,
                total: totalFiles,
              ),);
            }
          }
        }
      }

      // ignore: unawaited_futures
      encoder.close();

      onProgress(ExportProgress(
        step: 'finalize',
        message: 'Backup completed',
        progress: 1,
      ),);
      return outFile;
    } catch (e) {
      Logger.debug('❌ [EXPORT] Failed: $e');
      rethrow;
    } finally {
      try {
        // ignore: unawaited_futures
        if (await workDir.exists()) {
          // ignore: unawaited_futures
          await workDir.delete(recursive: true);
        }
      } catch (_) {
        // Ignore cleanup errors
      }
    }
  }
}
