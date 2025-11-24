// Device Utils component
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
import 'package:permission_handler/permission_handler.dart';
import 'logger.dart';

/// Utility class for device capability checks
class DeviceUtils {
  static final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();
  
  /// Check if the device is a physical device (not an emulator)
  /// 
  /// This method performs comprehensive device detection to distinguish
  /// between physical devices and emulators, with special handling for
  /// Samsung devices on Android 14/15 to prevent false emulator detection.
  static Future<bool> isPhysicalDevice() async {
    try {
      if (Platform.isAndroid) {
        final androidInfo = await _deviceInfo.androidInfo;
        Logger.debug('🔍 [DEVICE DEBUG] Android device info:');
        Logger.debug('🔍 [DEVICE DEBUG] - Model: ${androidInfo.model}');
        Logger.debug(
          '🔍 [DEVICE DEBUG] - Manufacturer: ${androidInfo.manufacturer}',
        );
        Logger.debug('🔍 [DEVICE DEBUG] - Brand: ${androidInfo.brand}');
        Logger.debug('🔍 [DEVICE DEBUG] - Product: ${androidInfo.product}');
        Logger.debug('🔍 [DEVICE DEBUG] - Device: ${androidInfo.device}');
        Logger.debug('🔍 [DEVICE DEBUG] - Hardware: ${androidInfo.hardware}');
        Logger.debug(
          '🔍 [DEVICE DEBUG] - isPhysicalDevice: '
          '${androidInfo.isPhysicalDevice}',
        );
        Logger.debug(
          '🔍 [DEVICE DEBUG] - SDK Version: ${androidInfo.version.sdkInt}',
        );
        
        // Check if this is a Samsung device on Android 14/15
        final isSamsungDevice = _isSamsungDevice(androidInfo);
        final isAndroid14Plus = androidInfo.version.sdkInt >= 34;
        
        if (isSamsungDevice && isAndroid14Plus) {
          Logger.debug(
            '🔍 [DEVICE DEBUG] Samsung device on Android 14+ detected - '
            'using enhanced physical device detection',
          );
          return _isSamsungPhysicalDevice(androidInfo);
        }
        
        // Standard emulator detection for other devices
        final isEmulator = _isEmulatorDevice(androidInfo);
        
        if (isEmulator) {
          Logger.debug('🔍 [DEVICE DEBUG] Detected emulator indicators');
          return false;
        }
        
        return androidInfo.isPhysicalDevice;
      } else if (Platform.isIOS) {
        final iosInfo = await _deviceInfo.iosInfo;
        return iosInfo.isPhysicalDevice;
      }
      return false;
    } catch (e) {
      Logger.debug('🔍 [DEVICE DEBUG] Error checking device type: $e');
      // Default to false (assume emulator) if we can't determine
      return false;
    }
  }
  
  /// Check if camera functionality is available (device + permissions)
  /// 
  /// This method performs comprehensive camera availability checks with
  /// special handling for Samsung devices on Android 14/15.
  static Future<bool> isCameraAvailable() async {
    try {
      final isPhysical = await isPhysicalDevice();
      Logger.debug('🔍 [DEVICE DEBUG] Physical device: $isPhysical');
      
      if (!isPhysical) {
        Logger.debug(
          '🔍 [DEVICE DEBUG] Running on emulator - camera not available',
        );
        return false;
      }
      
      // Check if this is a Samsung device on Android 14/15
      if (Platform.isAndroid) {
        final androidInfo = await _deviceInfo.androidInfo;
        final isSamsungDevice = _isSamsungDevice(androidInfo);
        final isAndroid14Plus = androidInfo.version.sdkInt >= 34;
        
        if (isSamsungDevice && isAndroid14Plus) {
          Logger.debug(
            '🔍 [DEVICE DEBUG] Samsung device on Android 14+ detected - '
            'performing enhanced camera availability check',
          );
          return await _isSamsungCameraAvailable(androidInfo);
        }
      }
      
      // Standard camera availability check for other devices
      final cameraStatus = await Permission.camera.status;
      Logger.debug('🔍 [DEVICE DEBUG] Camera permission status: $cameraStatus');
      
      // Return true if camera permission is granted or can be requested
      return cameraStatus.isGranted || cameraStatus.isDenied;
    } catch (e) {
      Logger.debug('🔍 [DEVICE DEBUG] Error checking camera availability: $e');
      return false;
    }
  }
  
  /// Check if camera permissions are granted
  /// 
  /// This method checks camera permissions with Android version-specific
  /// handling for Android 14+ devices, including Samsung devices.
  static Future<bool> hasCameraPermissions() async {
    try {
      if (Platform.isAndroid) {
        final androidInfo = await _deviceInfo.androidInfo;
        final isAndroid14Plus = androidInfo.version.sdkInt >= 34;
        
        // For Android 14+, check both camera and media permissions
        if (isAndroid14Plus) {
          final cameraStatus = await Permission.camera.status;
          final mediaImagesStatus = await Permission.photos.status;
          final mediaVideosStatus = await Permission.videos.status;
          
          Logger.debug(
            '🔍 [PERMISSION DEBUG] Android 14+ permission check:',
          );
          Logger.debug('🔍 [PERMISSION DEBUG] - Camera: $cameraStatus');
          Logger.debug(
            '🔍 [PERMISSION DEBUG] - Media Images: $mediaImagesStatus',
          );
          Logger.debug(
            '🔍 [PERMISSION DEBUG] - Media Videos: $mediaVideosStatus',
          );
          
          return cameraStatus.isGranted && 
                 mediaImagesStatus.isGranted && 
                 mediaVideosStatus.isGranted;
        } else {
          // For older Android versions, use traditional storage permissions
          final cameraStatus = await Permission.camera.status;
          final storageStatus = await Permission.storage.status;
          
          Logger.debug(
            '🔍 [PERMISSION DEBUG] Android <14 permission check:',
          );
          Logger.debug(
            '🔍 [PERMISSION DEBUG] - Camera: $cameraStatus',
          );
          Logger.debug(
            '🔍 [PERMISSION DEBUG] - Storage: $storageStatus',
          );
          
          return cameraStatus.isGranted && storageStatus.isGranted;
        }
      } else if (Platform.isIOS) {
        final cameraStatus = await Permission.camera.status;
        final photosStatus = await Permission.photos.status;
        
        return cameraStatus.isGranted && photosStatus.isGranted;
      }
      
      return false;
    } catch (e) {
      Logger.debug('🔍 [DEVICE DEBUG] Error checking camera permissions: $e');
      return false;
    }
  }
  
  /// Check if microphone permissions are granted
  static Future<bool> hasMicrophonePermissions() async {
    try {
      final microphoneStatus = await Permission.microphone.status;
      return microphoneStatus.isGranted;
    } catch (e) {
      Logger.debug(
        '🔍 [DEVICE DEBUG] Error checking microphone permissions: $e',
      );
      return false;
    }
  }
  
  /// Request camera permissions
  /// 
  /// This method requests camera permissions with Android version-specific
  /// handling for Android 14+ devices, including Samsung devices.
  static Future<bool> requestCameraPermissions() async {
    try {
      if (Platform.isAndroid) {
        final androidInfo = await _deviceInfo.androidInfo;
        final isAndroid14Plus = androidInfo.version.sdkInt >= 34;
        
        if (isAndroid14Plus) {
          Logger.debug(
            '🔍 [PERMISSION DEBUG] Requesting Android 14+ permissions...',
          );
          
          // Request camera permission
          final cameraStatus = await Permission.camera.request();
          Logger.debug(
            '🔍 [PERMISSION DEBUG] Camera: $cameraStatus',
          );
          
          // Request media permissions for Android 14+
          final mediaImagesStatus = await Permission.photos.request();
          Logger.debug(
            '🔍 [PERMISSION DEBUG] Media Images: $mediaImagesStatus',
          );
          
          final mediaVideosStatus = await Permission.videos.request();
          Logger.debug(
            '🔍 [PERMISSION DEBUG] Media Videos: $mediaVideosStatus',
          );
          
          return cameraStatus.isGranted && 
                 mediaImagesStatus.isGranted && 
                 mediaVideosStatus.isGranted;
        } else {
          Logger.debug(
            '🔍 [PERMISSION DEBUG] Requesting Android <14 permissions...',
          );
          
          // Request traditional permissions for older Android versions
          final cameraStatus = await Permission.camera.request();
          Logger.debug(
            '🔍 [PERMISSION DEBUG] Camera: $cameraStatus',
          );
          
          final storageStatus = await Permission.storage.request();
          Logger.debug(
            '🔍 [PERMISSION DEBUG] Storage: $storageStatus',
          );
          
          return cameraStatus.isGranted && storageStatus.isGranted;
        }
      } else if (Platform.isIOS) {
        final cameraStatus = await Permission.camera.request();
        final photosStatus = await Permission.photos.request();
        
        return cameraStatus.isGranted && photosStatus.isGranted;
      }
      
      return false;
    } catch (e) {
      Logger.debug('🔍 [DEVICE DEBUG] Error requesting camera permissions: $e');
      return false;
    }
  }
  
  /// Request microphone permissions
  static Future<bool> requestMicrophonePermissions() async {
    try {
      final microphoneStatus = await Permission.microphone.request();
      return microphoneStatus.isGranted;
    } catch (e) {
      Logger.debug(
        '🔍 [DEVICE DEBUG] Error requesting microphone permissions: $e',
      );
      return false;
    }
  }
  
  /// Get device information for debugging
  static Future<Map<String, dynamic>> getDeviceInfo() async {
    try {
      if (Platform.isAndroid) {
        final androidInfo = await _deviceInfo.androidInfo;
        return {
          'platform': 'Android',
          'isPhysicalDevice': androidInfo.isPhysicalDevice,
          'model': androidInfo.model,
          'manufacturer': androidInfo.manufacturer,
          'version': androidInfo.version.release,
          'sdkInt': androidInfo.version.sdkInt,
        };
      } else if (Platform.isIOS) {
        final iosInfo = await _deviceInfo.iosInfo;
        return {
          'platform': 'iOS',
          'isPhysicalDevice': iosInfo.isPhysicalDevice,
          'model': iosInfo.model,
          'name': iosInfo.name,
          'systemName': iosInfo.systemName,
          'systemVersion': iosInfo.systemVersion,
        };
      }
      return {'platform': 'Unknown'};
    } catch (e) {
      Logger.debug('🔍 [DEVICE DEBUG] Error getting device info: $e');
      return {'error': e.toString()};
    }
  }
  
  /// Check if we should show camera options in UI
  static Future<bool> shouldShowCameraOptions() async =>
      isCameraAvailable();
  
  /// Get user-friendly message about camera availability
  /// 
  /// This method provides appropriate messages for different device types,
  /// with special handling for Samsung devices on Android 14/15.
  static Future<String> getCameraAvailabilityMessage() async {
    try {
      if (Platform.isAndroid) {
        final androidInfo = await _deviceInfo.androidInfo;
        final isSamsungDevice = _isSamsungDevice(androidInfo);
        final isAndroid14Plus = androidInfo.version.sdkInt >= 34;
        
        if (isSamsungDevice && isAndroid14Plus) {
          return await getSamsungCameraMessage();
        }
      }
      
      final isPhysical = await isPhysicalDevice();
      if (!isPhysical) {
        return 'Camera is not available on emulators. '
            'Please use a physical device for camera testing.';
      }
      
      final hasPermissions = await hasCameraPermissions();
      if (hasPermissions) {
        return 'Camera is available and permissions are granted.';
      } else {
        return 'Camera is available but permissions need to be granted.';
      }
    } catch (e) {
      Logger.debug('🔍 [DEVICE DEBUG] Error getting camera message: $e');
      return 'Camera availability check failed.';
    }
  }
  
  /// Check if the device is a Samsung device
  /// 
  /// Samsung devices often have unique characteristics that can be
  /// misidentified as emulators, especially on Android 14/15.
  static bool _isSamsungDevice(final AndroidDeviceInfo androidInfo) {
    final manufacturer = androidInfo.manufacturer.toLowerCase();
    final brand = androidInfo.brand.toLowerCase();
    final model = androidInfo.model.toLowerCase();
    
    return manufacturer.contains('samsung') ||
           brand.contains('samsung') ||
           model.contains('samsung') ||
           manufacturer.contains('sec') ||
           brand.contains('sec');
  }
  
  /// Enhanced physical device detection for Samsung devices
  /// 
  /// Samsung devices on Android 14/15 may report generic values that
  /// could be mistaken for emulator indicators. This method provides
  /// more accurate detection for Samsung devices.
  static bool _isSamsungPhysicalDevice(final AndroidDeviceInfo androidInfo) {
    // Samsung devices are always physical if they pass basic checks
    if (androidInfo.isPhysicalDevice) {
      return true;
    }
    
    // Additional Samsung-specific checks
    final model = androidInfo.model.toLowerCase();
    final manufacturer = androidInfo.manufacturer.toLowerCase();
    final brand = androidInfo.brand.toLowerCase();
    final product = androidInfo.product.toLowerCase();
    final device = androidInfo.device.toLowerCase();
    final hardware = androidInfo.hardware.toLowerCase();
    
    // Samsung devices often have these characteristics
    final hasSamsungIndicators = 
        manufacturer.contains('samsung') ||
        brand.contains('samsung') ||
        model.contains('sm-') || // Samsung model prefix
        model.contains('galaxy') ||
        product.contains('samsung') ||
        device.contains('samsung');
    
    // Exclude known emulator patterns
    final isKnownEmulator = 
        model.contains('qemu') ||
        manufacturer.contains('qemu') ||
        brand.contains('qemu') ||
        product.contains('qemu') ||
        device.contains('qemu') ||
        hardware.contains('qemu') ||
        model.contains('standard pc') ||
        hardware.contains('ranchu') ||
        model.contains('android sdk') ||
        model.contains('emulator') ||
        model.contains('generic') ||
        manufacturer.contains('unknown');
    
    return hasSamsungIndicators && !isKnownEmulator;
  }
  
  /// Standard emulator detection for non-Samsung devices
  /// 
  /// This method performs standard emulator detection without
  /// the aggressive generic/unknown checks that can affect Samsung devices.
  static bool _isEmulatorDevice(final AndroidDeviceInfo androidInfo) {
    final model = androidInfo.model.toLowerCase();
    final manufacturer = androidInfo.manufacturer.toLowerCase();
    final brand = androidInfo.brand.toLowerCase();
    final product = androidInfo.product.toLowerCase();
    final device = androidInfo.device.toLowerCase();
    final hardware = androidInfo.hardware.toLowerCase();
    
    // Check for known emulator indicators
    return model.contains('qemu') ||
           manufacturer.contains('qemu') ||
           brand.contains('qemu') ||
           product.contains('qemu') ||
           device.contains('qemu') ||
           hardware.contains('qemu') ||
           model.contains('standard pc') ||
           hardware.contains('ranchu') ||
           model.contains('android sdk') ||
           model.contains('emulator') ||
           // Only check generic/unknown for non-Samsung devices
           (!_isSamsungDevice(androidInfo) && (
             manufacturer.contains('unknown') ||
             brand.contains('generic') ||
             product.contains('generic') ||
             device.contains('generic')
           ));
  }
  
  /// Enhanced camera availability check for Samsung devices
  /// 
  /// Samsung devices on Android 14/15 may have additional camera access
  /// restrictions or requirements that need to be checked specifically.
  static Future<bool> _isSamsungCameraAvailable(
    final AndroidDeviceInfo androidInfo,
  ) async {
    try {
      Logger.debug(
        '🔍 [SAMSUNG DEBUG] Performing Samsung-specific camera check...',
      );
      
      // Check basic camera permission
      final cameraStatus = await Permission.camera.status;
      Logger.debug('🔍 [SAMSUNG DEBUG] Camera permission: $cameraStatus');
      
      // For Samsung devices on Android 14+, check media permissions
      final mediaImagesStatus = await Permission.photos.status;
      final mediaVideosStatus = await Permission.videos.status;
      
      Logger.debug('🔍 [SAMSUNG DEBUG] Media Images: $mediaImagesStatus');
      Logger.debug('🔍 [SAMSUNG DEBUG] Media Videos: $mediaVideosStatus');
      
      // Samsung devices should have camera permission available
      // even if not yet granted (can be requested)
      final cameraAvailable = cameraStatus.isGranted || 
                             cameraStatus.isDenied ||
                             cameraStatus.isLimited;
      
      // Media permissions should also be available for Samsung devices
      final mediaAvailable = mediaImagesStatus.isGranted ||
                            mediaImagesStatus.isDenied ||
                            mediaImagesStatus.isLimited;
      
      final result = cameraAvailable && mediaAvailable;
      
      Logger.debug(
        '🔍 [SAMSUNG DEBUG] Samsung camera availability result: $result',
      );
      
      return result;
    } catch (e) {
      Logger.debug(
        '🔍 [SAMSUNG DEBUG] Error in Samsung camera check: $e',
      );
      // Fall back to standard check if Samsung-specific check fails
      final cameraStatus = await Permission.camera.status;
      return cameraStatus.isGranted || cameraStatus.isDenied;
    }
  }
  
  /// Get Samsung-specific camera availability message
  /// 
  /// Provides user-friendly messages for Samsung devices on Android 14/15
  /// that may have specific camera access requirements.
  static Future<String> getSamsungCameraMessage() async {
    try {
      if (Platform.isAndroid) {
        final androidInfo = await _deviceInfo.androidInfo;
        final isSamsungDevice = _isSamsungDevice(androidInfo);
        final isAndroid14Plus = androidInfo.version.sdkInt >= 34;
        
        if (isSamsungDevice && isAndroid14Plus) {
          final hasPermissions = await hasCameraPermissions();
          
          if (hasPermissions) {
            return 'Samsung camera is available and permissions are granted.';
          } else {
            return 'Samsung camera is available but requires camera and media '
                'permissions for Android 14+ compatibility.';
          }
        }
      }
      
      return await getCameraAvailabilityMessage();
    } catch (e) {
      Logger.debug('🔍 [SAMSUNG DEBUG] Error getting Samsung message: $e');
      return 'Camera availability check failed.';
    }
  }
}
