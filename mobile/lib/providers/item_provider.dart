// State provider: Item Provider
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

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/item.dart';
import '../utils/camera_emulation.dart';
import '../utils/database_helper.dart';
import '../utils/device_utils.dart';
import '../utils/logger.dart';


/// A provider class that manages the state and operations for items.
///
/// This provider handles CRUD operations for items, including loading,
/// creating, updating and deleting items. It also manages the state of
/// items and provides methods to access and modify them.
///
/// The provider maintains:
/// * A list of items ([_items])
/// * Loading state ([_isLoading])
/// * Error state ([_error])
///
/// It uses [DatabaseHelper] to persist items locally and notifies
/// listeners of any state changes.
///
/// Example usage:
/// ```dart
/// final itemProvider = Provider.of<ItemProvider>(context);
/// await itemProvider.loadItems();
/// final items = itemProvider.items;
/// ```
class ItemProvider extends ChangeNotifier {
  /// Initializes the ItemProvider and loads all items from the database.
  ///
  /// This constructor sets up the provider by calling [loadItems] to
  /// populate the items list.
  ///
  /// Example:
  /// ```dart
  /// final itemProvider = ItemProvider();
  /// ```
  ItemProvider() {
    loadItems();
  }

  List<Item> _items = [];
  bool _isLoading = false;
  String? _error;

  /// Returns the current list of items.
  List<Item> get items => _items;
  /// Returns whether the items are currently being loaded.
  bool get isLoading => _isLoading;
  /// Returns the current error message, if any.
  String? get error => _error;

  /// Loads all items from the database and updates the provider state.
  ///
  /// This method:
  /// - Sets loading state to true while fetching
  /// - Clears any previous errors
  /// - Attempts to load items from database
  /// - Updates state with loaded items
  /// - Sets error state if operation fails
  /// - Notifies listeners of state changes
  ///
  /// Example:
  /// ```dart
  /// await itemProvider.loadItems();
  /// print('Loaded ${itemProvider.items.length} items');
  /// ```
    Future<void> loadItems() async {
      _isLoading = true;
      _error = null;
      notifyListeners();

      try {
        // Load all items from all booths
        _items = await DatabaseHelper.instance.getAllItems();
      } catch (e) {
        _error = 'Failed to load items: $e';
        notifyListeners();
      } finally {
        _isLoading = false;
        notifyListeners();
      }
    }

  /// Retrieves all items for a specific booth from the database.
  ///
  /// Parameters:
  /// - boothLocalId: The unique identifier for the booth in local storage
  ///
  /// Returns:
  /// - `Future<List<Item>>` that resolves to the list of items
  ///
  /// Throws:
  /// - Sets error state and notifies listeners if database access fails
  ///
  /// Example:
  /// ```dart
  /// final items = await itemProvider.getItemsByBooth('123');
  /// print('Items: ${items.length}');
  /// ```
  Future<List<Item>> getItemsByBooth(final String boothLocalId) async {
    try {
      return await DatabaseHelper.instance.getItemsByBooth(boothLocalId);
    } catch (e) {
      _error = 'Failed to load items: $e';
      notifyListeners();
      return [];
    }
  }

  /// Retrieves a specific item from the database using its local ID.
  ///
  /// Parameters:
  /// - localId: The unique identifier for the item in local storage
  ///
  /// Returns:
  /// - `Future<Item?>` that resolves to the found item, or null if not found
  ///
  /// Throws:
  /// - Sets error state and notifies listeners if database access fails
  ///
  /// Example:
  /// ```dart
  /// final item = await itemProvider.getItem('123');
  /// if (item != null) {
  ///   print('Found item: ${item.name}');
  /// }
  /// ```

  Future<Item?> getItem(final String localId) async {
    try {
      return await DatabaseHelper.instance.getItem(localId);
    } catch (e) {
      _error = 'Failed to load item: $e';
      notifyListeners();
      return null;
    }
  }

  /// Check and request camera permissions with Android version-specific
  /// handling
  /// 
  /// This method handles camera permission requests with special
  /// consideration for Android 14+ devices and Samsung devices that may have
  /// additional permission requirements.
  Future<bool> _checkCameraPermissions() async {
    Logger.debug('🔐 [ITEM PERMISSION DEBUG] Checking camera permissions...');
    try {
      // Use the enhanced permission handling from DeviceUtils
      final hasPermissions = await DeviceUtils.hasCameraPermissions();
      
      if (hasPermissions) {
        Logger.debug(
          '🔐 [ITEM PERMISSION DEBUG] All permissions already granted',
        );
        return true;
      }
      
        Logger.debug(
          '🔐 [ITEM PERMISSION DEBUG] Requesting permissions...',
        );
      final granted = await DeviceUtils.requestCameraPermissions();
      
      if (!granted) {
        // Check individual permission statuses for detailed error messages
        final androidInfo = await DeviceInfoPlugin().androidInfo;
        final isAndroid14Plus = androidInfo.version.sdkInt >= 34;
        
        if (isAndroid14Plus) {
          final cameraStatus = await Permission.camera.status;
          final mediaImagesStatus = await Permission.photos.status;
          final mediaVideosStatus = await Permission.videos.status;
          
          if (cameraStatus.isPermanentlyDenied ||
              mediaImagesStatus.isPermanentlyDenied ||
              mediaVideosStatus.isPermanentlyDenied) {
            _error = 'Please enable camera and media permissions in device '
                'settings for Android 14+ compatibility';
          } else {
            _error = 'Camera and media permissions are required for '
                'Android 14+';
          }
        } else {
          final cameraStatus = await Permission.camera.status;
          final storageStatus = await Permission.storage.status;
          
          if (cameraStatus.isPermanentlyDenied ||
              storageStatus.isPermanentlyDenied) {
            _error = 'Please enable camera and storage permissions in device '
                'settings';
          } else {
            _error = 'Camera and storage permissions are required to capture '
                'media';
          }
        }
        
        notifyListeners();
        return false;
      }
      
      Logger.debug(
        '🔐 [ITEM PERMISSION DEBUG] All permissions granted successfully',
      );
      return true;
    } catch (e) {
      Logger.debug(
        '🔐 [ITEM PERMISSION DEBUG] Error checking permissions: $e',
      );
      _error = 'Failed to check permissions: $e';
      notifyListeners();
      return false;
    }
  }

  /// Checks if camera is available and permissions are granted,
  /// then captures an item image using the device camera.
  ///
  /// Returns the path to the captured image file, or null if:
  /// - Camera is not available
  /// - Required permissions are denied
  /// - User cancels image capture
  /// - Any error occurs during capture
  ///
  /// May use camera emulation on emulators if real camera is unavailable.
  /// Notifies listeners and sets error message on failures.

  Future<String?> captureItemImage() async {
    Logger.debug('📸 [ITEM DEBUG] captureItemImage() called');
    
    // Check if camera is available on this device
    final isCameraAvailable = await DeviceUtils.isCameraAvailable();
    if (!isCameraAvailable) {
      // Try camera emulation for emulators
      if (await CameraEmulation.shouldUseEmulation()) {
        Logger.debug('📸 [ITEM DEBUG] Using camera emulation...');
        final emulatedImage = await CameraEmulation.getEmulatedItemImage();
        if (emulatedImage != null) {
          Logger.debug(
              '📸 [ITEM DEBUG] Emulated item image captured successfully',);
          return emulatedImage.path;
        }
      }
      
      final message = await DeviceUtils.getCameraAvailabilityMessage();
      Logger.debug('📸 [ITEM DEBUG] Camera not available: $message');
      _error = message;
      notifyListeners();
      return null;
    }
    
    // Check camera permissions before attempting to use camera
    final hasPermissions = await _checkCameraPermissions();
    if (!hasPermissions) {
      Logger.debug('📸 [ITEM DEBUG] Camera permissions denied');
      return null;
    }
    
    try {
      Logger.debug(
          '📸 [ITEM DEBUG] Camera available and '
          'permissions granted, opening camera...',
          );
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );

      Logger.debug(
          '📸 [ITEM DEBUG] Camera result: '
          '${image != null ? 'Image captured' : 'No image captured'}',
          );

      if (image != null) {
        Logger.debug('📸 [ITEM DEBUG] Processing captured image...');
        // Save image to app documents directory
        final Directory appDir = await getApplicationDocumentsDirectory();
        final String itemImagesDir = '${appDir.path}/item_images';

        // Create directory if it doesn't exist
        await Directory(itemImagesDir).create(recursive: true);

        // Generate unique filename
        final String fileName =
            'item_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final String imagePath = '$itemImagesDir/$fileName';

        // Copy image to app directory
        await File(imagePath).writeAsBytes(await image.readAsBytes());

        Logger.debug('📸 [ITEM DEBUG] Image saved to: $imagePath');
        return imagePath;
      }
    } catch (e) {
      Logger.debug('📸 [ITEM DEBUG] Error capturing image: $e');
      _error = 'Failed to capture image: $e';
      notifyListeners();
    }

    Logger.debug('📸 [ITEM DEBUG] Returning null - no image captured');
    return null;
  }

  /// Captures multiple images for an item using the device camera.
  ///
  /// Opens the camera interface and allows the user to take multiple photos.
  /// The captured images are processed, resized, and stored in the app's
  /// documents directory under unique filenames.
  ///
  /// Checks camera permissions before attempting to use the camera.
  /// Creates the storage directory if it doesn't exist.
  ///
  /// Returns a list of file paths for the saved images. Returns an empty
  /// list if the user cancels or if an error occurs.
  ///
  /// Each image is:
  /// - Resized to max 800x800 pixels
  /// - Compressed to 85% quality
  /// - Saved with a timestamp-based unique filename
  Future<List<String>> captureMultipleImages() async {
    Logger.debug('📸 [ITEM DEBUG] captureMultipleImages() called');
    
    // Check if camera is available on this device
    final isCameraAvailable = await DeviceUtils.isCameraAvailable();
    if (!isCameraAvailable) {
      // Try camera emulation for emulators
      if (await CameraEmulation.shouldUseEmulation()) {
        Logger.debug(
            '📸 [ITEM DEBUG] Using camera emulation for multiple images...',);
        final emulatedImage = await CameraEmulation.getEmulatedItemImage();
        if (emulatedImage != null) {
          Logger.debug(
              '📸 [ITEM DEBUG] Emulated item image captured successfully',);
          return [emulatedImage.path];
        }
      }
      
      final message = await DeviceUtils.getCameraAvailabilityMessage();
      Logger.debug('📸 [ITEM DEBUG] Camera not available: $message');
      _error = message;
      notifyListeners();
      return [];
    }
    
    // Check camera permissions before attempting to use camera
    final hasPermissions = await _checkCameraPermissions();
    if (!hasPermissions) {
      Logger.debug('📸 [ITEM DEBUG] Camera permissions denied');
      return [];
    }
    
    try {
      final ImagePicker picker = ImagePicker();
      final List<String> imagePaths = [];
      final Directory appDir = await getApplicationDocumentsDirectory();
      final String itemImagesDir = '${appDir.path}/item_images';

      // Create directory if it doesn't exist
      await Directory(itemImagesDir).create(recursive: true);

      // Capture first image with camera
      Logger.debug(
          '📸 [ITEM DEBUG] Starting camera capture for multiple images...',);
      final XFile? firstImage = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );

      if (firstImage != null) {
        // Save first image
        final String fileName =
            'item_${DateTime.now().millisecondsSinceEpoch}_0.jpg';
        final String imagePath = '$itemImagesDir/$fileName';
        await File(imagePath).writeAsBytes(await firstImage.readAsBytes());
        imagePaths.add(imagePath);
        Logger.debug('📸 [ITEM DEBUG] First image captured: $imagePath');

        return imagePaths;
      } else {
        Logger.debug('📸 [ITEM DEBUG] No image captured');
      }
    } catch (e) {
      Logger.debug('📸 [ITEM ERROR] Failed to capture images: $e');
      _error = 'Failed to capture images: $e';
      notifyListeners();
    }

    return [];
  }

  /// Captures multiple images for an item using the device camera.
  ///
  /// Opens the camera interface and allows the user to take multiple 
  /// photos. The captured images are processed, resized, and stored in
  /// the app's documents directory under unique filenames.
  ///
  /// First checks camera permissions before proceeding. Creates a 
  /// directory for storing item images if it doesn't exist.
  ///
  /// The images are:
  /// - Resized to max 800x800 pixels
  /// - Compressed to 85% quality
  /// - Saved with unique timestamped filenames
  ///
  /// Returns a list of file paths for the saved images. Returns an
  /// empty list if no images are captured or if an error occurs.
  ///
  /// Throws:
  ///   Various exceptions if camera or file operations fail.
  Future<String?> captureAdditionalImage() async {
    Logger.debug('📸 [ITEM DEBUG] captureAdditionalImage() called');
    
    // Check if camera is available on this device
    final isCameraAvailable = await DeviceUtils.isCameraAvailable();
    if (!isCameraAvailable) {
      // Try camera emulation for emulators
      if (await CameraEmulation.shouldUseEmulation()) {
        Logger.debug(
            '📸 [ITEM DEBUG] Using camera emulation for additional image...',);
        final emulatedImage = await CameraEmulation.getEmulatedItemImage();
        if (emulatedImage != null) {
          Logger.debug(
              '📸 [ITEM DEBUG] Emulated additional image captured '
              'successfully',);
          return emulatedImage.path;
        }
      }
      
      final message = await DeviceUtils.getCameraAvailabilityMessage();
      Logger.debug('📸 [ITEM DEBUG] Camera not available: $message');
      _error = message;
      notifyListeners();
      return null;
    }
    
    // Check camera permissions before attempting to use camera
    final hasPermissions = await _checkCameraPermissions();
    if (!hasPermissions) {
      Logger.debug('📸 [ITEM DEBUG] Camera permissions denied');
      return null;
    }
    
    try {
      final ImagePicker picker = ImagePicker();
      Logger.debug('📸 [ITEM DEBUG] Camera available and permissions granted, '
          'opening camera...');

      final XFile? image = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );

      Logger.debug(
          '📸 [ITEM DEBUG] Camera result: '
          '${image != null ? 'Image captured' : 'No image captured'}',
          );

      if (image != null) {
        Logger.debug('📸 [ITEM DEBUG] Processing captured additional image...');
        // Save image to app documents directory
        final Directory appDir = await getApplicationDocumentsDirectory();
        final String itemImagesDir = '${appDir.path}/item_images';

        // Create directory if it doesn't exist
        await Directory(itemImagesDir).create(recursive: true);

        // Generate unique filename
        final String fileName =
            'item_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final String imagePath = '$itemImagesDir/$fileName';

        // Copy image to app directory
        await File(imagePath).writeAsBytes(await image.readAsBytes());
        Logger.debug('📸 [ITEM DEBUG] Additional image saved to: $imagePath');

        return imagePath;
      }
    } catch (e) {
      Logger.debug('📸 [ITEM ERROR] Failed to capture additional image: $e');
      _error = 'Failed to capture image: $e';
      notifyListeners();
    }

    Logger.debug(
      '📸 [ITEM DEBUG] Returning null - no additional image captured',
      );
    return null;
  }

  /// Captures an additional image for an item using the device camera.
  ///
  /// Opens the camera interface and allows the user to take a photo. The
  /// captured image is then processed, resized, and stored in the app's
  /// documents directory under a unique filename.
  ///
  /// Returns the file path of the saved image if successful, null if the
  /// user cancels or if an error occurs.
  ///
  /// The image is:
  /// - Resized to max 800x800 pixels
  /// - Compressed to 85% quality
  /// - Saved with a timestamp-based filename
  ///
  /// Throws an error if:
  /// - Camera access is denied
  /// - Image capture fails
  /// - File operations fail
  Future<String?> createItem({
    required final String boothLocalId,
    final String? title,
    final String? description,
    final String? notes,
    final String? price,
    final double? unitPrice,
    final double? length,
    final double? width,
    final double? height,
    final double? volume,
    final double? packageVolume,
    final int? piecesPerBox,
    final double? weight,
    final int? minOrderQuantity,
    required final List<String> imagePaths,
  }) async {
    try {
      final now = DateTime.now();
      final item = Item(
        boothLocalId: boothLocalId,
        title: title,
        description: description,
        notes: notes,
        unitPrice: unitPrice,
        length: length,
        width: width,
        height: height,
        volume: volume,
        packageVolume: packageVolume,
        piecesPerBox: piecesPerBox,
        weight: weight,
        minOrderQuantity: minOrderQuantity,
        imagePaths: imagePaths,
        createdAt: now,
        lastModified: now,
      );

      final localId = await DatabaseHelper.instance.insertItem(item);

      // Reload items for the specific booth
      await loadItems();

      return localId;
    } catch (e) {
      _error = 'Failed to create item: $e';
      notifyListeners();
      return null;
    }
  }

  /// Creates a new item with the provided details and saves it to the local
  /// database.
  ///
  /// Returns the local ID of the created item if successful, null otherwise.
  ///
  /// Parameters:
  /// - [boothLocalId]: The local ID of the booth this item belongs to
  /// - [title]: Optional title of the item
  /// - [description]: Optional description of the item
  /// - [notes]: Optional notes about the item
  /// - [price]: Optional price as a string
  /// - [unitPrice]: Optional unit price as a double
  /// - [length]: Optional length measurement
  /// - [width]: Optional width measurement
  /// - [height]: Optional height measurement
  /// - [volume]: Optional volume measurement
  /// - [packageVolume]: Optional package volume measurement
  /// - [piecesPerBox]: Optional number of pieces per box
  /// - [weight]: Optional weight measurement
  /// - [minOrderQuantity]: Optional minimum order quantity
  /// - [imagePaths]: List of paths to item images
  Future<bool> updateItem({
    required final String localId,
    final String? title,
    final String? description,
    final String? notes,
    final double? unitPrice,
    final double? length,
    final double? width,
    final double? height,
    final double? volume,
    final double? packageVolume,
    final int? piecesPerBox,
    final double? weight,
    final int? minOrderQuantity,
    final List<String>? imagePaths,
    final int? primaryImageIndex,

    // New parameters to track which images/videos are new
    final List<String>? newImagePaths,
    final List<String>? newVideoPaths,

    // New parameters to track which images/videos are deleted
    final List<String>? deletedImagePaths,
    final List<String>? deletedVideoPaths,
  }) async {
    try {
      Logger.debug('📦 [ITEM DEBUG] Updating item $localId');

      // Get the existing item
      final existingItem = await DatabaseHelper.instance.getItem(localId);
      if (existingItem == null) {
        Logger.debug('❌ [ITEM DEBUG] Item not found: $localId');
        _error = 'Item not found';
        notifyListeners();
        return false;
      }

      Logger.debug(
        '📦 [ITEM DEBUG] Found item to update: ${existingItem.title} '
        '(serverId: ${existingItem.serverId})',
      );

      // Create updated item with new tracking fields
      final updatedItem = existingItem.copyWith(
        title: title,
        description: description,
        notes: notes,
        unitPrice: unitPrice,
        length: length,
        width: width,
        height: height,
        volume: volume,
        packageVolume: packageVolume,
        piecesPerBox: piecesPerBox,
        weight: weight,
        minOrderQuantity: minOrderQuantity,
        imagePaths: imagePaths,
        primaryImageIndex: primaryImageIndex,

        // Set new image/video paths for sync tracking
        newImagePaths: newImagePaths ?? [],
        newVideoPaths: newVideoPaths ?? [],

        // Set deleted image/video paths for sync tracking
        deletedImagePaths: deletedImagePaths ?? [],
        deletedVideoPaths: deletedVideoPaths ?? [],

        lastModified: DateTime.now(),
      );

      Logger.debug(
        '📦 [ITEM DEBUG] Updated item after copyWith: ${updatedItem.title} '
        '(serverId: ${updatedItem.serverId})',
      );
      Logger.debug(
        '📦 [ITEM DEBUG] Image paths being sent: ${updatedItem.imagePaths}',
      );

      await DatabaseHelper.instance.updateItem(updatedItem);
      await loadItems();

      Logger.debug('✅ [ITEM DEBUG] Item updated successfully');
      return true;
    } catch (e) {
      Logger.debug('❌ [ITEM DEBUG] Failed to update item: $e');
      _error = 'Failed to update item: $e';
      notifyListeners();
      return false;
    }
  }

  /// Updates an item in the local database with new information.
  ///
  /// This method takes an existing item's details and updates them in the
  /// database. It handles both basic item information and media files
  /// (images/videos).
  ///
  /// Parameters:
  ///   - localId: The local identifier of the item to update
  ///   - title: New title for the item
  ///   - description: New description for the item
  ///   - notes: Additional notes about the item
  ///   - unitPrice: Updated price per unit
  ///   - length: Updated length measurement
  ///   - width: Updated width measurement
  ///   - height: Updated height measurement
  ///   - volume: Updated volume calculation
  ///   - packageVolume: Updated package volume
  ///   - piecesPerBox: Updated number of pieces per box
  ///   - weight: Updated weight measurement
  ///   - minOrderQuantity: Updated minimum order quantity
  ///   - imagePaths: Updated list of image file paths
  ///   - primaryImageIndex: Index of the primary display image
  ///   - newImagePaths: List of newly added image paths
  ///   - newVideoPaths: List of newly added video paths
  ///   - deletedImagePaths: List of image paths marked for deletion
  ///   - deletedVideoPaths: List of video paths marked for deletion
  ///
  /// Returns:
  ///   A boolean indicating whether the update was successful.
  ///
  /// Throws:
  ///   Various exceptions if database operations fail.
  Future<void> deleteItem(final String localId) async {
    try {
      await DatabaseHelper.instance.deleteItem(localId);
      await loadItems();
    } catch (e) {
      _error = 'Failed to delete item: $e';
      notifyListeners();
    }
  }

  /// Deletes an item from the local database using its local ID.
  ///
  /// This method removes the specified item from the database and updates
  /// the UI by reloading the items list. If an error occurs during
  /// deletion, it sets an error message and notifies listeners.
  ///
  /// Parameters:
  ///   - localId: The local identifier of the item to be deleted.
  Future<void> clearAllItems() async {
    try {
      await DatabaseHelper.instance.clearAllItems();
      _items.clear();
      notifyListeners();
    } catch (e) {
      _error = 'Failed to clear all items: $e';
      notifyListeners();
    }
  }

  /// Clears the current error message and notifies listeners of the change.
  ///
  /// This method resets the internal error state to null and triggers a UI
  /// update through [notifyListeners].
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
