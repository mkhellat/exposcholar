// Data Import Helper utility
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
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'data_cleanup_helper.dart';
import 'database_helper.dart';
import 'logger.dart';

/// Progress information for import operations.
class ImportProgress {
  /// Creates import progress information.
  ImportProgress({
    required this.step,
    required this.message,
    required this.progress,
    this.current,
    this.total,
  });

  /// Current step identifier (e.g., "validate", "wipe", "extract").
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

/// Callback type for import progress updates.
typedef ImportProgressCallback = void Function(ImportProgress update);

/// Helper for importing app data from ZIP backup files.
class DataImportHelper {
  /// Opens file picker to select a backup ZIP file.
  ///
  /// Returns the selected file, or null if cancelled.
  static Future<File?> pickBackupZip() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );
    if (result == null || result.files.isEmpty) return null;
    final path = result.files.single.path;
    if (path == null) return null;
    return File(path);
  }

  /// Validates a backup ZIP file structure.
  ///
  /// Checks that required files exist:
  /// - manifest.json
  /// - data/booths.json
  /// - data/items.json
  ///
  /// Returns validation info including manifest data.
  /// Throws if backup is invalid.
  static Future<Map<String, dynamic>> validateBackupZip({
    required final File zipFile,
  }) async {
    final bytes = await zipFile.readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes, verify: true);

    // Normalize paths for comparison (handle both / and platform-specific separators)
    final normalizedFiles = archive.files
        .map((final f) => f.name.replaceAll(r'\', '/'))
        .toList();
    
    final filesList = normalizedFiles.take(20).join(', ');
    final moreIndicator = normalizedFiles.length > 20 ? '...' : '';
    Logger.debug(
      '📦 [IMPORT] Archive contains ${archive.files.length} files: '
      '$filesList$moreIndicator',
    );

    final hasManifest = normalizedFiles.any(
      (final name) => name == 'manifest.json' || name.endsWith('/manifest.json'),
    );
    final hasBooths = normalizedFiles.any(
      (final name) =>
          name == 'data/booths.json' || name.endsWith('/data/booths.json'),
    );
    final hasItems = normalizedFiles.any(
      (final name) =>
          name == 'data/items.json' || name.endsWith('/data/items.json'),
    );

    if (!hasManifest || !hasBooths || !hasItems) {
      final missing = <String>[];
      if (!hasManifest) missing.add('manifest.json');
      if (!hasBooths) missing.add('data/booths.json');
      if (!hasItems) missing.add('data/items.json');
      final foundFiles = normalizedFiles.take(10).join(', ');
      final moreFiles = normalizedFiles.length > 10 ? '...' : '';
      throw Exception(
        'Invalid backup: missing required files: ${missing.join(', ')}. '
        'Found files: $foundFiles$moreFiles',
      );
    }

    final manifestFile = archive.files.firstWhere(
      (final file) {
        final normalized = file.name.replaceAll(r'\', '/');
        return normalized == 'manifest.json' ||
            normalized.endsWith('/manifest.json');
      },
    );
    final manifestJson = jsonDecode(
      utf8.decode(manifestFile.content as List<int>),
    ) as Map<String, dynamic>;

    return {
      'manifest': manifestJson,
      'fileCount': archive.files.length,
    };
  }

  /// Restores all app data from a backup ZIP file.
  ///
  /// This will:
  /// 1. Validate the backup
  /// 2. Erase all existing local data
  /// 3. Extract and restore media files
  /// 4. Restore database records
  ///
  /// [zipFile] is the backup ZIP file to restore from.
  /// [onProgress] is called periodically with progress updates.
  static Future<void> restoreFromZip({
    required final File zipFile,
    required final ImportProgressCallback onProgress,
  }) async {
    // 1) Validate
    onProgress(ImportProgress(
      step: 'validate',
      message: 'Validating backup…',
      progress: 0,
    ),);
    final bytes = await zipFile.readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes, verify: true);

    final boothsEntry = archive.files.firstWhere(
      (final file) {
        final normalized = file.name.replaceAll(r'\', '/');
        return normalized == 'data/booths.json' ||
            normalized.endsWith('/data/booths.json');
      },
    );
    final itemsEntry = archive.files.firstWhere(
      (final file) {
        final normalized = file.name.replaceAll(r'\', '/');
        return normalized == 'data/items.json' ||
            normalized.endsWith('/data/items.json');
      },
    );

    // 2) Wipe existing data
    onProgress(ImportProgress(
      step: 'wipe',
      message: 'Erasing existing data…',
      progress: 0.05,
    ),);
    await DataCleanupHelper.deleteAllMediaFiles();
    final db = await DatabaseHelper.instance.database;
    await db.delete('items');
    await db.delete('booths');

    // 3) Extract media files
    onProgress(ImportProgress(
      step: 'extract',
      message: 'Restoring media files…',
      progress: 0.15,
    ),);
    final docs = await getApplicationDocumentsDirectory();
    final targets = <String, String>{
      'media/booth_images': p.join(docs.path, 'booth_images'),
      'media/booth_videos': p.join(docs.path, 'booth_videos'),
      'media/item_images': p.join(docs.path, 'item_images'),
    };

    final mediaFiles = archive.files
        .where((final file) => file.name.startsWith('media/'))
        .toList();
    final mediaTotal = mediaFiles.length;
    int mediaDone = 0;

    for (final file in archive.files) {
      if (!file.isFile) continue;
      if (file.name.startsWith('media/')) {
        final root = targets.keys.firstWhere(
          (final k) => file.name.startsWith(k),
          orElse: () => '',
        );
        if (root.isEmpty) continue;
        final rel = p.relative(file.name, from: root);
        final destPath = p.join(targets[root]!, rel);
        final destFile = File(destPath);
        await destFile.parent.create(recursive: true);
        await destFile.writeAsBytes(
          file.content as List<int>,
          flush: true,
        );
        mediaDone++;
        final prog = mediaTotal == 0 ? 1 : mediaDone / mediaTotal;
        onProgress(ImportProgress(
          step: 'extract',
          message: 'Restoring media ($mediaDone/$mediaTotal)…',
          progress: 0.15 + 0.6 * prog,
          current: mediaDone,
          total: mediaTotal,
        ),);
      }
    }

    // 4) Restore database rows
    onProgress(ImportProgress(
      step: 'restore',
      message: 'Restoring database…',
      progress: 0.8,
    ),);

    final boothsJson = jsonDecode(
      utf8.decode(boothsEntry.content as List<int>),
    ) as List<dynamic>;
    final itemsJson = jsonDecode(
      utf8.decode(itemsEntry.content as List<int>),
    ) as List<dynamic>;

    // Insert booths
    for (final row in boothsJson) {
      final map = row as Map<String, dynamic>;
      await db.insert(
        'booths',
        map,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    // Insert items
    for (final row in itemsJson) {
      final map = row as Map<String, dynamic>;
      await db.insert(
        'items',
        map,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    onProgress(ImportProgress(
      step: 'finalize',
      message: 'Import completed',
      progress: 1,
    ),);
  }
}
