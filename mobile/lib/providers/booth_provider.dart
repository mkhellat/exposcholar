// State provider: Booth Provider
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

import '../models/booth.dart';
import '../utils/camera_emulation.dart';
import '../utils/database_helper.dart';
import '../utils/device_utils.dart';
import '../utils/logger.dart';
import '../utils/video_compression_helper.dart';

/// Provider for managing booth-related operations and state.
///
/// This provider handles CRUD operations for booths, including:
/// - Loading booths from the database
/// - Capturing images and videos for booths
/// - Creating, updating, and deleting booths
/// - Managing sync status
///
/// The provider maintains:
/// * A list of booths ([_booths])
/// * Loading state ([_isLoading])
/// * Error state ([_error])
///
/// It uses [DatabaseHelper] to persist booths locally and
/// notifies listeners of any state changes.
class BoothProvider extends ChangeNotifier {
  /// Initializes the BoothProvider and loads all booths from the
  /// database.
  ///
  /// This constructor sets up the provider by calling [loadBooths] to
  /// populate the booths list.
  BoothProvider() {
    loadBooths();
  }

  List<Booth> _booths = [];
  bool _isLoading = false;
  String? _error;

  /// Returns the current list of booths.
  List<Booth> get booths => _booths;
  
  /// Returns whether booths are currently being loaded.
  bool get isLoading => _isLoading;
  
  /// Returns the current error message, if any.
  String? get error => _error;
  
  /// Returns whether the camera is available on this device.
  Future<bool> get isCameraAvailable async =>
      DeviceUtils.isCameraAvailable();

  /// Initializes the BoothProvider and loads all booths from the
  /// database.
  ///
  /// This constructor sets up the provider by calling [loadBooths] to
  /// populate the booths list.

  /// Loads all booths from the database.
  ///
  /// This method fetches all booths from the local database and
  /// updates the internal booths list. Sets loading state and
  /// error handling.
  Future<void> loadBooths() async {
    Logger.debug('🏢 [BOOTH PROVIDER] Starting loadBooths()...');
    _isLoading = true;
    _error = null;
    notifyListeners();
    Logger.debug(
      '🏢 [BOOTH PROVIDER] Loading state set, listeners notified',
    );

    try {
      Logger.debug(
        '🏢 [BOOTH PROVIDER] Calling DatabaseHelper.instance. '
        'getAllBooths()...',
        );
      _booths = await DatabaseHelper.instance.getAllBooths();
      Logger.debug('🏢 [BOOTH PROVIDER] getAllBooths() completed, '
          'loaded ${_booths.length} booths');
    } catch (e) {
      Logger.debug('🏢 [BOOTH PROVIDER ERROR] Failed to load booths: $e');
      Logger.debug('🏢 [BOOTH PROVIDER ERROR] Stack trace: '
          '${StackTrace.current}');
      _error = 'Failed to load booths: $e';
    } finally {
      Logger.debug('🏢 [BOOTH PROVIDER] Setting loading state to false...');
      _isLoading = false;
      notifyListeners();
      Logger.debug('🏢 [BOOTH PROVIDER] loadBooths() completed');
    }
  }

  /// Captures a single image for a booth using the device camera.
  ///
  /// Returns the file path of the captured image, or null if capture
  /// failed or camera is not available.
  ///
  /// This method handles camera permissions and device compatibility.
  Future<String?> captureBoothImage() async {
    Logger.debug('🔵 [CAMERA DEBUG] captureBoothImage() called');
    
    // Check if camera is available on this device
    final isCameraAvailable = await DeviceUtils.isCameraAvailable();
    if (!isCameraAvailable) {
      // Try camera emulation for emulators
      if (await CameraEmulation.shouldUseEmulation()) {
        Logger.debug('🔵 [CAMERA DEBUG] Using camera emulation...');
        final emulatedImage = await CameraEmulation.getEmulatedImage();
        if (emulatedImage != null) {
          Logger.debug(
            '🔵 [CAMERA DEBUG] Emulated image captured successfully',
          );
          return emulatedImage.path;
        }
      }
      
      final message = await DeviceUtils.getCameraAvailabilityMessage();
      Logger.debug('🔵 [CAMERA DEBUG] Camera not available: $message');
      _error = message;
      notifyListeners();
      return null;
    }
    
    // Check camera permissions before attempting to use camera
    final hasPermissions = await _checkCameraPermissions();
    if (!hasPermissions) {
      Logger.debug('🔵 [CAMERA DEBUG] Camera permissions denied');
      return null;
    }
    
    try {
      Logger.debug(
        '🔵 [CAMERA DEBUG] Camera available and permissions granted, '
        'opening camera...',
      );
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1200,
        maxHeight: 800,
        imageQuality: 85,
      );

      Logger.debug(
        '🔵 [CAMERA DEBUG] Camera result: '
        '${image != null ? 'Image captured' : 'No image captured'}',
      );

      if (image != null) {
        Logger.debug('🔵 [CAMERA DEBUG] Processing captured image...');
        // Save image to app documents directory
        final Directory appDir = await getApplicationDocumentsDirectory();
        final String boothImagesDir = '${appDir.path}/booth_images';

        // Create directory if it doesn't exist
        await Directory(boothImagesDir).create(recursive: true);

        // Generate unique filename
        final String fileName =
            'booth_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final String imagePath = '$boothImagesDir/$fileName';

        // Copy image to app directory
        await File(imagePath).writeAsBytes(await image.readAsBytes());

        Logger.debug('🔵 [CAMERA DEBUG] Image saved to: $imagePath');
        return imagePath;
      }
    } catch (e) {
      Logger.debug('🔵 [CAMERA DEBUG] Error capturing image: $e');
      _error = 'Failed to capture image: $e';
      notifyListeners();
    }

    Logger.debug('🔵 [CAMERA DEBUG] Returning null - no image captured');
    return null;
  }

  // Check and request camera permissions
  Future<bool> _checkCameraPermissions() async{
    Logger.debug('🔐 [PERMISSION DEBUG] Checking camera permissions...');
    try {
      // Use the enhanced permission handling from DeviceUtils
      final hasPermissions = await DeviceUtils.hasCameraPermissions();
      
      if (hasPermissions) {
        Logger.debug(
          '🔐 [PERMISSION DEBUG] All permissions already granted',
        );
        return true;
      }
      
        Logger.debug(
          '🔐 [PERMISSION DEBUG] Requesting permissions...',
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
        '🔐 [PERMISSION DEBUG] All permissions granted successfully',
      );
      return true;
    } catch (e) {
      Logger.debug(
        '🔐 [PERMISSION DEBUG] Error checking permissions: $e',
      );
      _error = 'Failed to check permissions: $e';
      notifyListeners();
      return false;
    }
  }

  // Check and request microphone permissions (for video recording)
  Future<bool> _checkMicrophonePermissions() async {
    try {
      final microphoneStatus = await Permission.microphone.request();

      if (microphoneStatus.isDenied) {
        _error = 'Microphone permission is required for video recording';
        notifyListeners();
        return false;
      }

      if (microphoneStatus.isPermanentlyDenied) {
        _error = 'Please enable microphone permission in device settings';
        notifyListeners();
        return false;
      }

      return microphoneStatus.isGranted;
    } catch (e) {
      _error = 'Failed to check microphone permission: $e';
      notifyListeners();
      return false;
    }
  }

  // Gallery-only image selection (no camera permissions needed)
  /// Selects multiple images from the device gallery.
  ///
  /// Returns a list of file paths for the selected images.
  /// Returns an empty list if no images were selected or if an error occurred.
  Future<List<String>> selectImagesFromGallery() async {
    try {
      final ImagePicker picker = ImagePicker();
      final List<XFile> images = await picker.pickMultiImage(
        maxWidth: 1200,
        maxHeight: 800,
        imageQuality: 85,
      );

      if (images.isNotEmpty) {
        final List<String> imagePaths = [];
        final Directory appDir = await getApplicationDocumentsDirectory();
        final String boothImagesDir = '${appDir.path}/booth_images';

        // Create directory if it doesn't exist
        await Directory(boothImagesDir).create(recursive: true);

        for (int i = 0; i < images.length; i++) {
          // Generate unique filename
          final String fileName =
              'booth_${DateTime.now().millisecondsSinceEpoch}_$i.jpg';
          final String imagePath = '$boothImagesDir/$fileName';

          // Copy image to app directory
          await File(imagePath).writeAsBytes(await images[i].readAsBytes());
          imagePaths.add(imagePath);
        }

        return imagePaths;
      }
    } catch (e) {
      _error = 'Failed to select images: $e';
      notifyListeners();
    }

    return [];
  }

  /// Captures multiple images for a booth using the device camera.
  ///
  /// Returns a list of file paths for the captured images.
  /// Returns an empty list if capture failed or camera is not available.
  ///
  /// This method handles camera permissions and device compatibility.
  Future<List<String>> captureMultipleImages() async {
    Logger.debug(
      '📸 [BOOTH DEBUG] captureMultipleImages() called - camera only mode',
    );
    
    // Check if camera is available on this device
    final isCameraAvailable = await DeviceUtils.isCameraAvailable();
    if (!isCameraAvailable) {
      // Try camera emulation for emulators
      if (await CameraEmulation.shouldUseEmulation()) {
        Logger.debug(
          '📸 [BOOTH DEBUG] Using camera emulation for multiple images...',
        );
        final emulatedImage = await CameraEmulation.getEmulatedImage();
        if (emulatedImage != null) {
          Logger.debug('📸 [BOOTH DEBUG] Emulated image captured successfully');
          return [emulatedImage.path];
        }
      }
      
      final message = await DeviceUtils.getCameraAvailabilityMessage();
      Logger.debug('📸 [BOOTH DEBUG] Camera not available: $message');
      _error = message;
      notifyListeners();
      return [];
    }
    
    // Check camera permissions before attempting to use camera
    final hasPermissions = await _checkCameraPermissions();
    if (!hasPermissions) {
      Logger.debug('📸 [BOOTH DEBUG] Camera permissions denied');
      return [];
    }
    
    try {
      final ImagePicker picker = ImagePicker();
      final List<String> imagePaths = [];
      final Directory appDir = await getApplicationDocumentsDirectory();
      final String boothImagesDir = '${appDir.path}/booth_images';

      // Create directory if it doesn't exist
      await Directory(boothImagesDir).create(recursive: true);

      // Capture first image with camera
      Logger.debug(
        '📸 [BOOTH DEBUG] Starting camera capture for multiple images...',
      );
      final XFile? firstImage = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1200,
        maxHeight: 800,
        imageQuality: 85,
      );

      if (firstImage != null) {
        // Save first image
        final String fileName =
            'booth_${DateTime.now().millisecondsSinceEpoch}_0.jpg';
        final String imagePath = '$boothImagesDir/$fileName';
        await File(imagePath).writeAsBytes(await firstImage.readAsBytes());
        imagePaths.add(imagePath);
        Logger.debug('📸 [BOOTH DEBUG] First image captured: $imagePath');

        return imagePaths;
      } else {
        Logger.debug('📸 [BOOTH DEBUG] No image captured');
      }
    } catch (e) {
      Logger.debug('📸 [BOOTH ERROR] Failed to capture images: $e');
      _error = 'Failed to capture images: $e';
      notifyListeners();
    }

    return [];
  }

  /// Captures a single video for a booth using the device camera.
  ///
  /// Returns the file path of the captured video, or null if capture
  /// failed or camera is not available.
  ///
  /// This method handles camera permissions and device compatibility.
  Future<String?> captureBoothVideo() async {
    Logger.debug(
      '🎥 [CAMERA DEBUG] captureBoothVideo() called - camera only mode',
    );
    
    // Check if camera is available on this device
    final isCameraAvailable = await DeviceUtils.isCameraAvailable();
    if (!isCameraAvailable) {
      // Try camera emulation for emulators
      if (await CameraEmulation.shouldUseEmulation()) {
        Logger.debug('🎥 [CAMERA DEBUG] Using camera emulation for video...');
        final emulatedVideo = await CameraEmulation.getEmulatedVideo();
        if (emulatedVideo != null) {
          Logger.debug(
            '🎥 [CAMERA DEBUG] Emulated video captured successfully',
          );
          return emulatedVideo.path;
        }
      }
      
      final message = await DeviceUtils.getCameraAvailabilityMessage();
      Logger.debug('🎥 [CAMERA DEBUG] Camera not available: $message');
      _error = message;
      notifyListeners();
      return null;
    }
    
    // Check camera and microphone permissions before attempting to record video
    final hasCameraPermissions = await _checkCameraPermissions();
    if (!hasCameraPermissions) {
      Logger.debug('🎥 [CAMERA DEBUG] Camera permissions denied');
      return null;
    }
    
    final hasMicrophonePermissions = await _checkMicrophonePermissions();
    if (!hasMicrophonePermissions) {
      Logger.debug('🎥 [CAMERA DEBUG] Microphone permissions denied');
      return null;
    }
    
    try {
      Logger.debug(
        '🎥 [CAMERA DEBUG] Camera and microphone permissions granted, '
        'opening camera for video recording...',
      );
      final ImagePicker picker = ImagePicker();

      // Direct camera video capture with extended timeout for recording
      Logger.debug('🎥 [CAMERA DEBUG] Attempting camera video capture...');
      final XFile? video = await picker
          .pickVideo(
            source: ImageSource.camera,
            maxDuration: const Duration(minutes: 5), // 5 minute limit
          )
          .timeout(
            const Duration(
              minutes: 10,
            ), // Extended timeout to allow for recording time
            onTimeout: () {
              Logger.debug(
                '🎥 [CAMERA DEBUG] Camera video capture timed out after '
                '10 minutes',
              );
              return null;
            },
          );

      Logger.debug(
        '🎥 [CAMERA DEBUG] Camera video capture completed: '
        '${video != null ? 'Success - got video file' : 'No video captured or '
        'cancelled'}',
      );

      if (video != null) {
        Logger.debug('🎥 [CAMERA DEBUG] Video file path: ${video.path}');

        // Check if video file exists and has content
        final videoFile = File(video.path);
        final videoExists = await videoFile.exists();
        final videoSize = videoExists ? await videoFile.length() : 0;

        Logger.debug('🎥 [CAMERA DEBUG] Video file exists: $videoExists');
        Logger.debug('🎥 [CAMERA DEBUG] Video file size: $videoSize bytes');

        if (videoExists && videoSize > 0) {
          Logger.debug('🎥 [CAMERA DEBUG] Processing captured video...');

          // Save video to app documents directory (without compression)
          // Compression will be handled by the UI layer with user confirmation
          final Directory appDir = await getApplicationDocumentsDirectory();
          final String boothVideosDir = '${appDir.path}/booth_videos';

          // Create directory if it doesn't exist
          await Directory(boothVideosDir).create(recursive: true);
          Logger.debug(
            '🎥 [CAMERA DEBUG] Created booth_videos directory: $boothVideosDir',
          );

          // Generate unique filename
          final String fileName =
              'booth_${DateTime.now().millisecondsSinceEpoch}.mp4';
          final String videoPath = '$boothVideosDir/$fileName';

          // Copy original video to app directory
          final sourceFile = File(video.path);
          await sourceFile.copy(videoPath);

          // Verify the copied file
          final savedFile = File(videoPath);
          final savedExists = await savedFile.exists();
          final savedSize = savedExists ? await savedFile.length() : 0;

          Logger.debug('🎥 [CAMERA DEBUG] Video saved to: $videoPath');
          Logger.debug('🎥 [CAMERA DEBUG] Saved file exists: $savedExists');
          Logger.debug('🎥 [CAMERA DEBUG] Saved file size: $savedSize bytes');

          if (savedExists && savedSize > 0) {
            return videoPath;
          } else {
            Logger.debug(
              '🎥 [CAMERA DEBUG] Failed to save video file properly',
            );
            return null;
          }
        } else {
          Logger.debug(
            '🎥 [CAMERA DEBUG] Video file is empty or doesn\'t exist',
          );
          return null;
        }
      }
    } catch (e) {
      Logger.debug('🎥 [CAMERA DEBUG] Error in video capture process: $e');
      Logger.debug('🎥 [CAMERA DEBUG] Error stack trace: $e');
      _error = 'Failed to capture video: $e';
      notifyListeners();
    }

    Logger.debug('🎥 [CAMERA DEBUG] Returning null - no video captured');
    return null;
  }

  /// Selects multiple videos from the device gallery.
  ///
  /// Returns a list of file paths for the selected videos.
  /// Returns an empty list if no videos were selected or if an error
  /// occurred.
  Future<List<String>> selectVideosFromGallery() async {
    try {
      final ImagePicker picker = ImagePicker();
      final List<XFile> videos = await picker.pickMultipleMedia(
        requestFullMetadata: false,
      );

      // Filter only video files
      final List<XFile> videoFiles = videos
          .where((final file) => file.mimeType?.startsWith('video/') ?? false)
          .toList();

      if (videoFiles.isNotEmpty) {
        final List<String> videoPaths = [];
        final Directory appDir = await getApplicationDocumentsDirectory();
        final String boothVideosDir = '${appDir.path}/booth_videos';

        // Create directory if it doesn't exist
        await Directory(boothVideosDir).create(recursive: true);

        for (int i = 0; i < videoFiles.length; i++) {
          // Generate unique filename
          final String fileName =
              'booth_${DateTime.now().millisecondsSinceEpoch}_$i.mp4';
          final String videoPath = '$boothVideosDir/$fileName';

          // Copy video to app directory
          await File(videoPath).writeAsBytes(await videoFiles[i].readAsBytes());
          videoPaths.add(videoPath);
        }

        return videoPaths;
      }
    } catch (e) {
      _error = 'Failed to select videos: $e';
      notifyListeners();
    }

    return [];
  }

  /// Captures multiple videos for a booth using the device camera.
  ///
  /// Returns a list of file paths for the captured videos.
  /// Returns an empty list if capture failed or camera is not available.
  ///
  /// This method handles camera permissions and device compatibility.
  Future<List<String>> captureMultipleVideos() async {
    Logger.debug(
      '🎥 [BOOTH DEBUG] captureMultipleVideos() called - camera only mode',
    );
    
    // Check if camera is available on this device
    final isCameraAvailable = await DeviceUtils.isCameraAvailable();
    if (!isCameraAvailable) {
      // Try camera emulation for emulators
      if (await CameraEmulation.shouldUseEmulation()) {
        Logger.debug(
          '🎥 [BOOTH DEBUG] Using camera emulation for multiple videos...',
        );
        final emulatedVideo = await CameraEmulation.getEmulatedVideo();
        if (emulatedVideo != null) {
          Logger.debug('🎥 [BOOTH DEBUG] Emulated video captured successfully');
          return [emulatedVideo.path];
        }
      }
      
      final message = await DeviceUtils.getCameraAvailabilityMessage();
      Logger.debug('🎥 [BOOTH DEBUG] Camera not available: $message');
      _error = message;
      notifyListeners();
      return [];
    }
    
    // Check camera and microphone permissions before attempting to record video
    final hasCameraPermissions = await _checkCameraPermissions();
    if (!hasCameraPermissions) {
      Logger.debug('🎥 [BOOTH DEBUG] Camera permissions denied');
      return [];
    }
    
    final hasMicrophonePermissions = await _checkMicrophonePermissions();
    if (!hasMicrophonePermissions) {
      Logger.debug('🎥 [BOOTH DEBUG] Microphone permissions denied');
      return [];
    }
    
    try {
      final ImagePicker picker = ImagePicker();
      final List<String> videoPaths = [];
      final Directory appDir = await getApplicationDocumentsDirectory();
      final String boothVideosDir = '${appDir.path}/booth_videos';

      // Create directory if it doesn't exist
      await Directory(boothVideosDir).create(recursive: true);

      // Capture first video with camera
      Logger.debug(
        '🎥 [BOOTH DEBUG] Starting camera capture for multiple videos...',
      );
      final XFile? firstVideo = await picker.pickVideo(
        source: ImageSource.camera,
        maxDuration: const Duration(minutes: 5),
      );

      if (firstVideo != null) {
        // ✅ Compress video before saving
        Logger.debug('🎬 [VIDEO COMPRESSION] Starting video compression...');
        final compressedPath = await VideoCompressionHelper
            .compressVideoAdaptive(
          firstVideo.path,
          onProgress: (final progress) {
            if (progress >= 0 && progress <= 1) {
              Logger.debug(
                '🎬 [VIDEO COMPRESSION] Progress: '
                '${(progress * 100).toStringAsFixed(0)}%',
              );
            }
          },
        );

        String? finalVideoPath;
        
        if (compressedPath != null) {
          // Use compressed video
          Logger.debug(
            '✅ [VIDEO COMPRESSION] Compression successful, '
            'using compressed version',
          );
          finalVideoPath = compressedPath;
        } else {
          // Fallback to original if compression fails
          Logger.warning(
            '⚠️ [VIDEO COMPRESSION] Compression failed, using original video',
          );
          finalVideoPath = firstVideo.path;
        }

        // Save video
        final String fileName =
            'booth_${DateTime.now().millisecondsSinceEpoch}_0.mp4';
        final String videoPath = '$boothVideosDir/$fileName';
        
        // Copy video to app directory (either compressed or original)
        final sourceFile = File(finalVideoPath);
        await sourceFile.copy(videoPath);

        // Clean up temporary compressed file if it exists
        if (compressedPath != null && compressedPath != firstVideo.path) {
          try {
            await File(compressedPath).delete();
            Logger.debug(
              '🧹 [VIDEO COMPRESSION] Cleaned up temporary compressed file',
            );
          } catch (e) {
            Logger.warning(
              '⚠️ [VIDEO COMPRESSION] Failed to delete temp file: $e',
            );
          }
        }

        videoPaths.add(videoPath);
        Logger.debug('🎥 [BOOTH DEBUG] First video captured: $videoPath');

        return videoPaths;
      } else {
        Logger.debug('🎥 [BOOTH DEBUG] No video captured');
      }
    } catch (e) {
      Logger.debug('🎥 [BOOTH ERROR] Failed to capture videos: $e');
      _error = 'Failed to capture videos: $e';
      notifyListeners();
    }

    return [];
  }

  /// Creates a new booth with the provided details.
  ///
  /// Returns the local ID of the created booth, or null if creation
  /// failed.
  ///
  /// All parameters are optional and can be provided as needed.
  Future<String?> createBooth({
    final String? title,
    final String? notes,
    final String? address,
    final String? city,
    final String? state,
    final String? postalCode,
    final String? country,
    final String? boothNumber,
    final String? hall,
    final String? eventName,
    final DateTime? eventDate,
    final String? website,
    final String? phone,

    // Contact Information
    final String? contactFirstName,
    final String? contactLastName,
    final String? contactEmail,
    final String? contactPhoneNumber,
    final String? contactJobPosition,
    final bool? isPrimaryContact,
    final String? contactAdditionalNotes,

    required final List<String> imagePaths,
    final int? primaryImageIndex,
    required final List<String> videoPaths,
    final int? primaryVideoIndex,
  }) async {
    Logger.debug(
      '🏢 [BOOTH DEBUG] Creating booth with ${imagePaths.length} images and '
      '${videoPaths.length} videos',
    );
    Logger.debug('🎥 [BOOTH DEBUG] Video paths: $videoPaths');
    try {
      final now = DateTime.now();
      final booth = Booth(
        title: title,
        notes: notes,
        address: address,
        city: city,
        state: state,
        postalCode: postalCode,
        country: country,
        boothNumber: boothNumber,
        hall: hall,
        eventName: eventName,
        eventDate: eventDate,
        website: website,
        phone: phone,

        // Contact Information
        contactFirstName: contactFirstName,
        contactLastName: contactLastName,
        contactEmail: contactEmail,
        contactPhoneNumber: contactPhoneNumber,
        contactJobPosition: contactJobPosition,
        isPrimaryContact: isPrimaryContact ?? false,
        contactAdditionalNotes: contactAdditionalNotes,

        imagePaths: imagePaths,
        primaryImageIndex: primaryImageIndex,
        videoPaths: videoPaths,
        primaryVideoIndex: primaryVideoIndex,
        createdAt: now,
        lastModified: now,
      );

      final localId = await DatabaseHelper.instance.insertBooth(booth);
      await loadBooths();
      return localId;
    } catch (e) {
      _error = 'Failed to create booth: $e';
      notifyListeners();
      return null;
    }
  }

  /// Updates an existing booth with the provided details.
  ///
  /// Returns true if the update was successful, false otherwise.
  ///
  /// The [localId] parameter is required to identify the booth to update.
  /// All other parameters are optional and will only update if provided.
  Future<bool> updateBooth({
    required final String localId,
    final String? title,
    final String? notes,
    final String? address,
    final String? city,
    final String? state,
    final String? postalCode,
    final String? country,
    final String? boothNumber,
    final String? hall,
    final String? eventName,
    final DateTime? eventDate,
    final String? website,
    final String? phone,

    // Contact Information
    final String? contactFirstName,
    final String? contactLastName,
    final String? contactEmail,
    final String? contactPhoneNumber,
    final String? contactJobPosition,
    final bool? isPrimaryContact,
    final String? contactAdditionalNotes,

    final List<String>? imagePaths,
    final int? primaryImageIndex,
    final List<String>? videoPaths,
    final int? primaryVideoIndex,

    // New parameters to track which images/videos are new
    final List<String>? newImagePaths,
    final List<String>? newVideoPaths,

    // New parameters to track which images/videos are deleted
    final List<String>? deletedImagePaths,
    final List<String>? deletedVideoPaths,
  }) async {
    Logger.debug(
      '🏢 [BOOTH DEBUG] Updating booth $localId with '
      '${imagePaths?.length ?? 0} images and ${videoPaths?.length ?? 0} videos',
    );
    Logger.debug('🎥 [BOOTH DEBUG] Video paths for update: $videoPaths');
    try {
      final booth = _booths.firstWhere((final b) => b.localId == localId);
      Logger.debug(
        '🏢 [BOOTH DEBUG] Found booth to update: ${booth.title} '
        '(serverId: ${booth.serverId})',
      );
      final updatedBooth = booth.copyWith(
        title: title,
        notes: notes,
        address: address,
        city: city,
        state: state,
        postalCode: postalCode,
        country: country,
        boothNumber: boothNumber,
        hall: hall,
        eventName: eventName,
        eventDate: eventDate,
        website: website,
        phone: phone,

        // Contact Information
        contactFirstName: contactFirstName,
        contactLastName: contactLastName,
        contactEmail: contactEmail,
        contactPhoneNumber: contactPhoneNumber,
        contactJobPosition: contactJobPosition,
        isPrimaryContact: isPrimaryContact,
        contactAdditionalNotes: contactAdditionalNotes,

        imagePaths: imagePaths,
        primaryImageIndex: primaryImageIndex,
        videoPaths: videoPaths,
        primaryVideoIndex: primaryVideoIndex,

        // Set new image/video paths for sync tracking
        newImagePaths: newImagePaths ?? [],
        newVideoPaths: newVideoPaths ?? [],

        // Set deleted image/video paths for sync tracking
        deletedImagePaths: deletedImagePaths ?? [],
        deletedVideoPaths: deletedVideoPaths ?? [],

        lastModified: DateTime.now(),
      );

      Logger.debug(
        '🏢 [BOOTH DEBUG] Updated booth after copyWith: ${updatedBooth.title} '
        '(serverId: ${updatedBooth.serverId})',
      );
      Logger.debug(
        '🏢 [BOOTH DEBUG] Image paths being sent: ${updatedBooth.imagePaths}',
      );

      await DatabaseHelper.instance.updateBooth(updatedBooth);
      await loadBooths();
      return true;
    } catch (e) {
      _error = 'Failed to update booth: $e';
      notifyListeners();
      return false;
    }
  }

  /// Deletes a booth with the specified local ID.
  ///
  /// Returns true if the deletion was successful, false otherwise.
  ///
  /// This method removes the booth from the database and refreshes
  /// the booths list.
  Future<bool> deleteBooth(final String localId) async {
    Logger.debug('🏢 [BOOTH PROVIDER] Starting deleteBooth for '
        'localId: $localId');
    try {
      Logger.debug(
        '🏢 [BOOTH PROVIDER] Calling DatabaseHelper.instance. '
          'deleteBooth()...',
          );
      await DatabaseHelper.instance.deleteBooth(localId);
      Logger.debug(
        '🏢 [BOOTH PROVIDER] DatabaseHelper.deleteBooth() '
        'completed',
      );
      
      Logger.debug(
        '🏢 [BOOTH PROVIDER] Calling loadBooths() to refresh '
        'list...',
      );
      await loadBooths();
      Logger.debug('🏢 [BOOTH PROVIDER] loadBooths() completed');
      
      Logger.debug('🏢 [BOOTH PROVIDER] Booth deletion successful!');
      return true;
    } catch (e) {
      Logger.debug('🏢 [BOOTH PROVIDER ERROR] Failed to delete booth: $e');
      Logger.debug('🏢 [BOOTH PROVIDER ERROR] Stack trace: '
          '${StackTrace.current}');
      _error = 'Failed to delete booth: $e';
      notifyListeners();
      return false;
    }
  }

  /// Marks a booth as synced with the server.
  ///
  /// Returns true if the operation was successful, false otherwise.
  ///
  /// This method updates the booth's sync status in the database and
  /// refreshes the booths list.
  Future<bool> markBoothSynced(final String localId,
      final String serverId,) async {
    try {
      await DatabaseHelper.instance.markBoothSynced(localId, serverId);
      await loadBooths();
      return true;
    } catch (e) {
      _error = 'Failed to mark booth as synced: $e';
      notifyListeners();
      return false;
    }
  }

  /// Gets a booth by its local ID.
  ///
  /// Returns the booth if found, null otherwise.
  Booth? getBoothByLocalId(final String localId) {
    try {
      return _booths.firstWhere((final booth) => booth.localId == localId);
    } catch (e) {
      return null;
    }
  }

  /// Gets all booths that need to be synced with the server.
  ///
  /// Returns a list of booths where [isSynced] is false.
  List<Booth> getBoothsNeedingSync() => 
      _booths.where((final booth) => !booth.isSynced).toList();

  /// Clears all booths from both database and memory.
  ///
  /// This method removes all booths from the database and clears
  /// the internal booths list, then notifies listeners.
  Future<void> clearAllBooths() async {
    try {
      // Clear from database
      await DatabaseHelper.instance.clearAllBooths();

      // Clear from memory
      _booths.clear();

      notifyListeners();
    } catch (e) {
      _error = 'Failed to clear booths: $e';
      notifyListeners();
      rethrow;
    }
  }
}
