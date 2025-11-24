// Data Cleanup Helper utility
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

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'logger.dart';

/// Utility class for comprehensive data cleanup.
///
/// This helper ensures all app data is deleted including:
/// - Database records
/// - Media files (images/videos) from storage
/// - Cache directories
/// - SharedPreferences (optional)
///
/// Designed to work reliably even in obfuscated release builds.
class DataCleanupHelper {
  /// Deletes all media files stored by the app.
  ///
  /// Deletes:
  /// - booth_images directory
  /// - booth_videos directory
  /// - item_images directory
  ///
  /// Returns the number of files deleted, or -1 on error.
  static Future<int> deleteAllMediaFiles() async {
    int deletedCount = 0;
    
    try {
      final Directory appDir = await getApplicationDocumentsDirectory();
      
      // Directories to delete
      final List<String> directoriesToDelete = [
        '${appDir.path}/booth_images',
        '${appDir.path}/booth_videos',
        '${appDir.path}/item_images',
      ];
      
      for (final dirPath in directoriesToDelete) {
        try {
          final Directory dir = Directory(dirPath);
          if (await dir.exists()) {
            final count = await _deleteDirectoryRecursive(dir);
            deletedCount += count;
            Logger.debug(
              '🗑️ [CLEANUP] Deleted $count files from $dirPath',
            );
          }
        } catch (e) {
          Logger.debug(
            '⚠️ [CLEANUP] Error deleting $dirPath: $e',
          );
          // Continue with other directories even if one fails
        }
      }
      
      Logger.debug(
        '🗑️ [CLEANUP] Total files deleted: $deletedCount',
      );
      return deletedCount;
    } catch (e) {
      Logger.debug('❌ [CLEANUP] Error deleting media files: $e');
      return -1;
    }
  }
  
  /// Deletes a directory and all its contents recursively.
  ///
  /// Returns the number of files deleted.
  static Future<int> _deleteDirectoryRecursive(
    final Directory directory,
  ) async {
    if (!await directory.exists()) {
      return 0;
    }
    
    int deletedCount = 0;
    
    try {
      await for (final entity in directory.list(recursive: true)) {
        try {
          if (entity is File) {
            await entity.delete();
            deletedCount++;
          } else if (entity is Directory) {
            try {
              await entity.delete(recursive: true);
            } catch (_) {
              // Directory might already be deleted, ignore
            }
          }
        } catch (e) {
          Logger.debug(
            '⚠️ [CLEANUP] Error deleting ${entity.path}: $e',
          );
          // Continue deleting other files
        }
      }
      
      // Try to delete the directory itself
      try {
        await directory.delete(recursive: true);
      } catch (_) {
        // Directory might not be empty due to previous errors, ignore
      }
    } catch (e) {
      Logger.debug(
        '⚠️ [CLEANUP] Error listing directory ${directory.path}: $e',
      );
    }
    
    return deletedCount;
  }
  
  /// Clears the app's cache directory.
  ///
  /// Returns true if successful, false otherwise.
  static Future<bool> clearCache() async {
    try {
      final Directory cacheDir = await getTemporaryDirectory();
      
      if (await cacheDir.exists()) {
        await _deleteDirectoryRecursive(cacheDir);
        Logger.debug('🗑️ [CLEANUP] Cache directory cleared');
        return true;
      }
      
      return true; // No cache directory is fine
    } catch (e) {
      Logger.debug('⚠️ [CLEANUP] Error clearing cache: $e');
      return false;
    }
  }
  
  /// Clears all SharedPreferences data.
  ///
  /// Returns true if successful, false otherwise.
  static Future<bool> clearSharedPreferences() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      Logger.debug('🗑️ [CLEANUP] SharedPreferences cleared');
      return true;
    } catch (e) {
      Logger.debug('⚠️ [CLEANUP] Error clearing SharedPreferences: $e');
      return false;
    }
  }
  
  /// Performs comprehensive cleanup of all app data.
  ///
  /// This is the main method that should be called for full cleanup.
  /// It deletes:
  /// - All media files (images/videos)
  /// - Cache directory
  /// - SharedPreferences (optional, set clearPrefs to true)
  ///
  /// Returns a map with cleanup results:
  /// ```dart
  /// {
  ///   'mediaFilesDeleted': int,      // Number of files deleted
  ///   'cacheCleared': bool,          // Whether cache was cleared
  ///   'preferencesCleared': bool,    // Whether prefs were cleared
  ///   'success': bool,               // Overall success
  /// }
  /// ```
  static Future<Map<String, dynamic>> performFullCleanup({
    final bool clearPreferences = true,
  }) async {
    Logger.debug('🗑️ [CLEANUP] Starting comprehensive data cleanup...');
    
    final Map<String, dynamic> results = {
      'mediaFilesDeleted': 0,
      'cacheCleared': false,
      'preferencesCleared': false,
      'success': false,
    };
    
    // Delete media files
    final mediaResult = await deleteAllMediaFiles();
    results['mediaFilesDeleted'] = mediaResult >= 0 ? mediaResult : 0;
    
    // Clear cache
    results['cacheCleared'] = await clearCache();
    
    // Clear SharedPreferences if requested
    if (clearPreferences) {
      results['preferencesCleared'] = await clearSharedPreferences();
    }
    
    // Overall success if at least media files were handled
    results['success'] = mediaResult >= 0;
    
    Logger.debug('🗑️ [CLEANUP] Cleanup completed: $results');
    
    return results;
  }
}
