// Camera Emulation component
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
import 'dart:math';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'device_utils.dart';
import 'logger.dart';

/// Camera emulation utility for QEMU/emulator environments
class CameraEmulation {
  
  /// Check if we should use camera emulation
  static Future<bool> shouldUseEmulation() async {
    final isPhysical = await DeviceUtils.isPhysicalDevice();
    return !isPhysical; // Use emulation on emulators
  }
  
  /// Get emulated camera image
  static Future<XFile?> getEmulatedImage() async {
    try {
      Logger.debug('🎭 [CAMERA EMULATION] Providing dummy camera image...');
      
      // Create a dummy image file in the app's documents directory
      final Directory appDir = await getApplicationDocumentsDirectory();
      final String boothImagesDir = '${appDir.path}/booth_images';
      await Directory(boothImagesDir).create(recursive: true);
      
      // Generate unique filename like the real camera capture
      final String fileName = 
          'booth_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final String dummyImagePath = '$boothImagesDir/$fileName';
      
      // Create a simple dummy image using a base64 encoded valid JPEG
      final dummyImageBytes = _createValidDummyImage();
      await File(dummyImagePath).writeAsBytes(dummyImageBytes);
      
      Logger.debug(
          '🎭 [CAMERA EMULATION] Created dummy image: $dummyImagePath',);
      return XFile(dummyImagePath);
    } catch (e) {
      Logger.debug('🎭 [CAMERA EMULATION] Error creating dummy image: $e');
      return null;
    }
  }
  
  /// Get emulated camera video
  static Future<XFile?> getEmulatedVideo() async {
    try {
      Logger.debug('🎭 [CAMERA EMULATION] Providing dummy camera video...');
      
      // Create a dummy video file in the app's documents directory
      final Directory appDir = await getApplicationDocumentsDirectory();
      final String boothVideosDir = '${appDir.path}/booth_videos';
      await Directory(boothVideosDir).create(recursive: true);
      
      // Generate unique filename like the real camera capture
      final String fileName = 
          'booth_${DateTime.now().millisecondsSinceEpoch}.mp4';
      final String dummyVideoPath = '$boothVideosDir/$fileName';
      
      // Create a simple dummy video (minimal MP4)
      final dummyVideoBytes = _createDummyVideoBytes();
      await File(dummyVideoPath).writeAsBytes(dummyVideoBytes);
      
      Logger.debug(
          '🎭 [CAMERA EMULATION] Created dummy video: $dummyVideoPath',);
      return XFile(dummyVideoPath);
    } catch (e) {
      Logger.debug('🎭 [CAMERA EMULATION] Error creating dummy video: $e');
      return null;
    }
  }
  
  /// Create a valid dummy image using base64 encoded JPEG
  static List<int> _createValidDummyImage() {
    // Get a random dummy image from our collection
    final random = Random();
    final imageIndex = random.nextInt(_dummyImages.length);
    final base64Image = _dummyImages[imageIndex];
    
    Logger.debug('🎭 [CAMERA EMULATION] Using dummy image ${imageIndex + 1}/'
        '${_dummyImages.length}');
    return base64Decode(base64Image);
  }

  /// Create a valid dummy item image using base64 encoded JPEG
  static List<int> _createValidDummyItemImage() {
    // Get a random dummy item image from our collection
    final random = Random();
    final imageIndex = random.nextInt(_dummyItemImages.length);
    final base64Image = _dummyItemImages[imageIndex];
    
    Logger.debug('🎭 [CAMERA EMULATION] Using dummy item image ${imageIndex + 1}/'
        '${_dummyItemImages.length}');
    return base64Decode(base64Image);
  }

  /// Collection of expo-themed booth images
  static const List<String> _dummyImages = [
    // Court booth
    '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAUDBAQEAwUEBAQFBQUGBwwIBwcH'
       'Bw8LCwkMEQ8SEhEPERETFhwXExQaFRERGCEYGh0dHx8fExciJCIeJBweHx7/'
       '2wBDAQUFBQcGBw4ICA4eFBEUHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4e'
       'Hh4eHh4eHh4eHh4eHh4eHh4eHh4eHh7/wAARCABkAGQDASIAAhEBAxEB/8QA'
       'HwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUF'
       'BAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkK'
       'FhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1'
       'dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXG'
       'x8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEB'
       'AQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAEC'
       'AxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRom'
       'JygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGV',
    
    // Blue square on white background
    '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAUDBAQEAwUEBAQFBQUGBwwIBwcH'
       'Bw8LCwkMEQ8SEhEPERETFhwXExQaFRERGCEYGh0dHx8fExciJCIeJBweHx7/'
       '2wBDAQUFBQcGBw4ICA4eFBEUHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4e'
       'Hh4eHh4eHh4eHh4eHh4eHh4eHh4eHh7/wAARCABkAGQDASIAAhEBAxEB/8QA'
       'HwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUF'
       'BAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkK'
       'FhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1'
       'dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXG'
       'x8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEB'
       'AQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAEC'
       'AxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRom'
       'JygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOE'
       'hYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU'
       '1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwD7LooooAKK'
       'KKACiiigAooooAKKKKACiiigAooooAKKKKAPJf2ifjN/wqL+wv8Aim/7a/tb'
       '7R/y/fZ/K8ryv+mb7s+Z7Yx3zXkn/DZv/VN//K3/APaKP+CiP/Mi/wDcQ/8A'
       'bavkuv3Lg7g7JsxyajicTR5py5rvmktpSS0Uktkuh5mIxFSFRxi9D60/4bN/'
       '6pv/AOVv/wC0Uf8ADZv/AFTf/wArf/2ivkuivpv+IfcO/wDQP/5PP/5Ix+t1'
       'u/5H1p/w2b/1Tf8A8rf/ANoo/wCGzf8Aqm//AJW//tFfJdFH/EPuHf8AoH/8'
       'nn/8kH1ut3/I+tP+Gzf+qb/+Vv8A+0Uf8Nm/9U3/APK3/wDaK+S6KP8AiH3D'
       'v/QP/wCTz/8Akg+t1u/5H6p+C9a/4STwdoniH7N9l/tTT4L3yN+/yvNjV9u7'
       'AzjdjOBnHQVrVyXwW/5I74K/7F+w/wDSdK62v5wxtONLE1IQWik0vkz14u8U'
       'wooormKCiiigD5K/4KI/8yL/ANxD/wBtq+S6+tP+CiP/ADIv/cQ/9tq+S6/p'
       'jw+/5J3D/wDb/wD6XI8bF/xn/XQKKKK+zOYKKKKACiiigD9PPgt/yR3wV/2L'
       '9h/6TpXW1yXwW/5I74K/7F+w/wDSdK62v5BzL/fKv+KX5s+gh8KCiiiuIoKK'
       'KKAPkr/goj/zIv8A3EP/AG2r5Lr60/4KI/8AMi/9xD/22r5Lr+mPD7/kncP/'
       'ANv/APpcjxsX/Gf9dAooor7M5gooooAKKKKAP08+C3/JHfBX/Yv2H/pOldbX'
       'JfBb/kjvgr/sX7D/ANJ0rra/kHMv98q/4pfmz6CHwoKKKK4igooooA+Sv+Ci'
       'P/Mi/wDcQ/8AbavkuvrT/goj/wAyL/3EP/bavkuv6Y8Pv+Sdw/8A2/8A+lyP'
       'Gxf8Z/10CiiivszmCiiigAooooA/Tz4Lf8kd8Ff9i/Yf+k6V1tcl8Fv+SO+C'
       'v+xfsP8A0nSutr+Qcy/3yr/il+bPoIfCgoooriKCiiigDJ8ReGPDXiTyP+Eh'
       '8PaRrH2fd5H2+yjn8rdjdt3g4ztXOOuB6Vkf8Kx+Gv8A0T3wl/4Jrf8A+Irr'
       'aK6qeNxNKKhCpJLsm0S4p7o5L/hWPw1/6J74S/8ABNb/APxFH/Csfhr/ANE9'
       '8Jf+Ca3/APiK62ir/tLGf8/Zf+BP/MOSPY5L/hWPw1/6J74S/wDBNb//ABFH'
       '/Csfhr/0T3wl/wCCa3/+IrraKP7Sxn/P2X/gT/zDkj2OS/4Vj8Nf+ie+Ev8A'
       'wTW//wARR/wrH4a/9E98Jf8Agmt//iK62ij+0sZ/z9l/4E/8w5I9iKytbaxs'
       '4LKyt4ba1t41ihhhQIkaKMKqqOAAAAAOlS0UVxttu7KCiiikAUUUUAFFFFAB'
       'RRRQAUUUUAFFFFABRRRQAUUUUAf/2Q==',
    
    // Green triangle on white background
    '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAUDBAQEAwUEBAQFBQUGBwwIBwcH'
       'Bw8LCwkMEQ8SEhEPERETFhwXExQaFRERGCEYGh0dHx8fExciJCIeJBweHx7/'
       '2wBDAQUFBQcGBw4ICA4eFBEUHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4e'
       'Hh4eHh4eHh4eHh4eHh4eHh4eHh4eHh7/wAARCABkAGQDASIAAhEBAxEB/8QA'
       'HwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUF'
       'BAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkK'
       'FhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1'
       'dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXG'
       'x8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEB'
       'AQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAEC'
       'AxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRom'
       'JygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOE'
       'hYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU'
       '1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwD7LooooAKK'
       'KKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooo'
       'oAKKKKACiiigAooooAR2VFLMcAdT6UtFQ/6j/rj/AOgf/W/l9OnPVqypS5pf'
       'B1fbzfl3fTd6XcWlcmoooroEFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAQ/6j'
       '/rj/AOgf/W/l9Ok1FQ/6j/rj/wCgf/W/l9OnF/un/Xv/ANJ/+1/9J/w/DXxe'
       'pNRRRXaSFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAQ/6j/rj/AOgf/W/l9Ok1'
       'FNjQRrtXO3PA9PYe1c1KlKjLlj8H5eS8uy6bLSyi27jqKKK6RBRRRQAUUUUA'
       'FFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAU'
       'UUUAFFFFAH//2Q==',
    
    // Yellow star on white background
    '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAUDBAQEAwUEBAQFBQUGBwwIBwcH'
       'Bw8LCwkMEQ8SEhEPERETFhwXExQaFRERGCEYGh0dHx8fExciJCIeJBweHx7/'
       '2wBDAQUFBQcGBw4ICA4eFBEUHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4e'
       'Hh4eHh4eHh4eHh4eHh4eHh4eHh4eHh7/wAARCABkAGQDASIAAhEBAxEB/8QA'
       'HwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUF'
       'BAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkK'
       'FhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1'
       'dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXG'
       'x8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEB'
       'AQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAEC'
       'AxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRom'
       'JygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOE'
       'hYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU'
       '1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwD7LooooAKK'
       'KKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAqK8ubeztJru7nit7aCN'
       'pJppXCJGijLMzHgAAEknpReXNvZ2k13dzxW9tBG0k00rhEjRRlmZjwAACST0'
       'r4r/AGjvjVcePLuTw94ellt/C8EnzNgo+oOpyHcdRGCMqh9mbnaE7MHg54qf'
       'LHbqzvy/L6mNqcsdEt32/wCCfRvw0+NXg/x54q1Hw9psstvcwSH7A1wNg1CJ'
       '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'
       '2Q==',
    
    // Purple diamond on white background
    '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAUDBAQEAwUEBAQFBQUGBwwIBwcH'
       'Bw8LCwkMEQ8SEhEPERETFhwXExQaFRERGCEYGh0dHx8fExciJCIeJBweHx7/'
       '2wBDAQUFBQcGBw4ICA4eFBEUHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4e'
       'Hh4eHh4eHh4eHh4eHh4eHh4eHh4eHh7/wAARCABkAGQDASIAAhEBAxEB/8QA'
       'HwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUF'
       'BAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkK'
       'FhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1'
       'dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXG'
       'x8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEB'
       'AQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAEC'
       'AxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRom'
       'JygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOE'
       'hYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU'
       '1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwD7LooooAKK'
       'KKACiiigAooooAKKKKACiiigAooooAKKKKACiiqdzPLZzNNM2+zbG5sAGA46'
       'n1Q9z1U8n5fu51Kiprmlt+Xm/L8t3pdlRi5OyLlFFFaEhRRRQAUUUUAFFFFA'
       'BRRRQAUUUUAFFFFAGf8A8gr/ALB//pN/9r/9A/3fuaFFZ/8AyCv+wf8A+k3/'
       'ANr/APQP937nL/u/+D/0n/7X/wBJ/wAPw7fxf8X5/wDB/P130KKKK6jEKKKK'
       'ACiiigAooooAKKKKACiiigAooooAz/8AkFf9g/8A9Jv/ALX/AOgf7v3NCis/'
       '/kFf9g//ANJv/tf/AKB/u/c5f93/AMH/AKT/APa/+k/4fh2/i/4vz/4P5+u+'
       'hRRRXUYhRRRQAUUUUAFFFFABRRRQAUUUUAFFFFAGf/yCv+wf/wCk3/2v/wBA'
       '/wB37mhRUNpbJaxmKIt5Wcoh6Rj+6vovoO2cDAAAwp03TfLH4fy/4H5em2kp'
       'Kau9/wA/+D+frvNRRRW5mFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABR'
       'RRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAf/Z',
    
    // Orange hexagon on white background
    '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAUDBAQEAwUEBAQFBQUGBwwIBwcH'
       'Bw8LCwkMEQ8SEhEPERETFhwXExQaFRERGCEYGh0dHx8fExciJCIeJBweHx7/'
       '2wBDAQUFBQcGBw4ICA4eFBEUHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4e'
       'Hh4eHh4eHh4eHh4eHh4eHh4eHh4eHh7/wAARCABkAGQDASIAAhEBAxEB/8QA'
       'HwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUF'
       'BAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkK'
       'FhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1'
       'dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXG'
       'x8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEB'
       'AQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAEC'
       'AxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRom'
       'JygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOE'
       'hYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU'
       '1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwD7LooooAKK'
       'KKACiiigAooooAKKKKACiiigAooooAKKKKACiiqdzPLZzNNM2+zbG5sAGA46'
       'n1Q9z1U8n5fu51Kiprmlt+Xm/L8t3pdlRi5OyLlFFFaEhRRRQAUUUUAFFFFA'
       'BRRRQAUUUUAFFFFAGf8A8gr/ALB//pN/9r/9A/3fuaFFZ/8AyCv+wf8A+k3/'
       'ANr/APQP937nL/u/+D/0n/7X/wBJ/wAPw7fxf8X5/wDB/P130KKKK6jEKKKK'
       'ACiiigAooooAKKKKACiiigAooooAz/8AkFf9g/8A9Jv/ALX/AOgf7v3NCis/'
       '/kFf9g//ANJv/tf/AKB/u/c5f93/AMH/AKT/APa/+k/4fh2/i/4vz/4P5+u+'
       'hRRRXUYhRRRQAUUUUAFFFFABRRRQAUUUUAFFFFAGf/yCv+wf/wCk3/2v/wBA'
       '/wB37mhRUNpbJaxmKIt5Wcoh6Rj+6vovoO2cDAAAwp03TfLH4fy/4H5em2kp'
       'Kau9/wA/+D+frvNRRRW5mFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABR'
       'RRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAf/Z',
  ];
  
  /// Collection of expo-themed item images
  static const List<String> _dummyItemImages = [
    // Doll item
    '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAUDBAQEAwUEBAQFBQUGBwwIBwcH'
       'Bw8LCwkMEQ8SEhEPERETFhwXExQaFRERGCEYGh0dHx8fExciJCIeJBweHx7/'
       '2wBDAQUFBQcGBw4ICA4eFBEUHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4e'
       'Hh4eHh4eHh4eHh4eHh4eHh4eHh4eHh7/wAARCADIAMgDASIAAhEBAxEB/8QA'
       'HwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUF'
       'BAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkK'
       'FhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1'
       'dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXG'
       'x8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEB'
       'AQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAEC'
       'AxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRom'
       'JygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOE'
       'hYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU'
       '1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwD7LooooAKK'
       'KKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooo'
       'oAKKKKAPIf2ivjPc/Ca88N2lp4S/4SKfXPtW1f7RFr5XkCInkxuGyJD6Y298'
       '15h/w1t4j/6I7/5c0f8A8Yo/bz/5G/4Yf9xb/wBF29eHV4mZZlVwtVQgla19'
       'fn5n6fwVwVgM+wE8TiZzUlNx91pKyUX1i9dT3H/hrbxH/wBEd/8ALmj/APjF'
       'H/DW3iP/AKI7/wCXNH/8Yrw6ivP/ALdxHZfj/mfYf8Qqyf8A5+VPvj/8ge4/'
       '8NbeI/8Aojv/AJc0f/xij/hrbxH/ANEd/wDLmj/+MV4dRR/buI7L8f8AMP8A'
       'iFWT/wDPyp98f/kD3H/hrbxH/wBEd/8ALmj/APjFH/DW3iP/AKI7/wCXNH/8'
       'Yrw6ij+3cR2X4/5h/wAQqyf/AJ+VPvj/APIHuP8Aw1t4j/6I7/5c0f8A8Yo/'
       '4a28R/8ARHf/AC5o/wD4xXh1FH9u4jsvx/zD/iFWT/8APyp98f8A5A9x/wCG'
       'tvEf/RHf/Lmj/wDjFH/DW3iP/ojv/lzR/wDxivDqKP7dxHZfj/mH/EKsn/5+'
       'VPvj/wDIHuP/AA1t4j/6I7/5c0f/AMYo/wCGtvEf/RHf/Lmj/wDjFeHUUf27'
       'iOy/H/MP+IVZP/z8qffH/wCQPcf+GtvEf/RHf/Lmj/8AjFH/AA1t4j/6I7/5'
       'c0f/AMYrw6ij+3cR2X4/5h/xCrJ/+flT74//ACB7j/w1t4j/AOiO/wDlzR//'
       'ABij/hrbxH/0R3/y5o//AIxXh1FH9u4jsvx/zD/iFWT/APPyp98f/kD3H/hr'
       'bxH/ANEd/wDLmj/+MUf8NbeI/wDojv8A5c0f/wAYrw6ij+3cR2X4/wCYf8Qq'
       'yf8A5+VPvj/8gfVXwG+P178TPiBd+Eb/AMDf8I9LBpT6iJv7WF1vCyxx7doi'
       'XGfMJzn+HpzXulfF37G//JyGo/8AYoS/+lkFfaNfR4SrKtRjUluz8Yz/AC+n'
       'luZVsLSbcYOyvv8AOyX5BRRRXQeOFFFFAHyl+3n/AMjf8MP+4t/6Lt68Or3H'
       '9vP/AJG/4Yf9xb/0Xb14dXyme/7xH0/Vn7/4Vf8AInqf9fH/AOkwCiiivFP0'
       'wKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigD039jf/k5DUf+xQl/'
       '9LIK+0a+Lv2N/wDk5DUf+xQl/wDSyCvtGvuMu/3WHofy1xl/yPcT/i/RBRRR'
       'XafMhRRRQB8pft5/8jf8MP8AuLf+i7evDq9x/bz/AORv+GH/AHFv/RdvXh1f'
       'KZ7/ALxH0/Vn7/4Vf8iep/18f/pMAooorxT9MCiiigAooooAKKKKACiiigAo'
       'oooAKKKKACiiigAooooA9N/Y3/5OQ1H/ALFCX/0sgr7Rr4u/Y3/5OQ1H/sUJ'
       'f/SyCvtGvuMu/wB1h6H8tcZf8j3E/wCL9EFFFFdp8yFFFFAHyl+3n/yN/wAM'
       'P+4t/wCi7evDq9x/bz/5G/4Yf9xb/wBF29eHV8pnv+8R9P1Z+/8AhV/yJ6n/'
       'AF8f/pMAooorxT9MCiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooA9'
       'N/Y3/wCTkNR/7FCX/wBLIK+0a+Lv2N/+TkNR/wCxQl/9LIK+0a+4y7/dYeh/'
       'LXGX/I9xP+L9EFFFFdp8yFFFFAHyl+3n/wAjf8MP+4t/6Lt68Or3H9vP/kb/'
       'AIYf9xb/ANF29eHV8pnv+8R9P1Z+/wDhV/yJ6n/Xx/8ApMAooorxT9MCiiig'
       'AooooAKKKKACiiigAooooAKKKKACiiigAooooA9N/Y3/AOTkNR/7FCX/ANLI'
       'K+0a+Lv2N/8Ak5DUf+xQl/8ASyCvtGvuMu/3WHofy1xl/wAj3E/4v0QUUUV2'
       'nzIUUUUAfKX7ef8AyN/ww/7i3/ou3rw6vcf28/8Akb/hh/3Fv/RdvXh1fKZ7'
       '/vEfT9Wfv/hV/wAiep/18f8A6TAKKKK8U/TAooooAKlsv+PyD/rov86iqW0I'
       'W7hZiABIpJPbmmtyZ/Cz6l/aY+IHijwXrmhw6FeQx29xBI88EttHIkpDADO4'
       'ZAwexFcb8cPD+h678LNE+J+kaZBpd5deWt9DbqFjctkE4HcOuM9SDz0rovj9'
       'pnh34g6xpF3p/wARPBtpbWcLxzmbVEaT5mByqrnd07kVxvxo8deHB4H0b4de'
       'Drpr+x00o1xelCFlZAcAZ65YlienTGa+gxk7yre0d42XLr102/U/IOG8Ny0s'
       'vWDpuNZN+1ai0uS7upuyTb05b3fYz0+DtrpekaXd+NvGtj4audV/49LR7R52'
       '7ffIICY3DJPAzya6b4TeBNX8AftCabpWqtFMktncS29xFnZKnlsO/IIPUdvc'
       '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',

    // Box item
    '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAUDBAQEAwUEBAQFBQUGBwwIBwcH'
       'Bw8LCwkMEQ8SEhEPERETFhwXExQaFRERGCEYGh0dHx8fExciJCIeJBweHx7/'
       '2wBDAQUFBQcGBw4ICA4eFBEUHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4e'
       'Hh4eHh4eHh4eHh4eHh4eHh4eHh4eHh7/wAARCADIAMgDASIAAhEBAxEB/8QA'
       'HwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUF'
       'BAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkK'
       'FhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1'
       'dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXG'
       'x8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEB'
       'AQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAEC'
       'AxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRom'
       'JygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOE'
       'hYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU'
       '1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwD7LooooAKK'
       'KKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooo'
       'oAKKKKAPHP2lPje/wck8Oxx+Ff7fbWvtOB/aH2byvJ8r/pm+7Pm+2NvfPHkX'
       '/Dat7/0Sf/y4R/8AI9H/AAUb/wCQl8Of+4p/K2r5Wr9P4K4KwGfYCeJxM5qS'
       'm4+60lZKL6xeupxYnEypSsj6p/4bVvf+iT/+XCP/AJHo/wCG1b3/AKJP/wCX'
       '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'
       'dRN1qkkvZSlN+zS9nNPRRXKub/C+Zve5lOnBbLr33RlH9nbUtGsPFer+OfEK'
       'eHNH0CTy4LsWfnnUOMqYl8xOG3IByfmYr1U48NOMnBJHbIr7D+Jfjv4f/G/w'
       'j4j8Jp4htPD95od2J9EudS1BYYNR2qVyS5A+YlxzkgFW/vAfHrqUdkOCVODg'
       'gj8xwa93hTH5hjKdR5jeNRNe7ypJLlVmur5tW7t2ellbXKvCEWuTYSiiivrD'
       'nCiiigAooooA98/YD/5L5q3/AGK03/pVb19218JfsB/8l81b/sVpv/Sq3r7t'
       'r+WuMv8Ake4n/F+iPcw/8KIUUUV8ybBRRRQB8f8A/BRv/kJfDn/uKfytq+Vq'
       '+qf+Cjf/ACEvhz/3FP5W1fK1fv8A4Vf8iep/18f/AKTA8rHfxF6BRRRX6YcQ'
       'UUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFAHvn7Af/JfNW/7Fab/0'
       'qt6+7a+Ev2A/+S+at/2K03/pVb1921/LXGX/ACPcT/i/RHuYf+FEKKKK+ZNg'
       'ooooA+P/APgo3/yEvhz/ANxT+VtXytX1T/wUb/5CXw5/7in8ravlav3/AMKv'
       '+RPU/wCvj/8ASYHlY7+IvQKKKK/TDiCiiigAooooAKKKKACiiigAooooAKKK'
       'KACiiigAooooA98/YD/5L5q3/YrTf+lVvX3bXwl+wH/yXzVv+xWm/wDSq3r7'
       'tr+WuMv+R7if8X6I9zD/AMKIUUUV8ybBRRRQB8f/APBRv/kJfDn/ALin8rav'
       'lavqn/go3/yEvhz/ANxT+VtXytX7/wCFX/Inqf8AXx/+kwPKx38RegUUUV+m'
       'HEFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQB75+wH/yXzVv+xWm'
       '/wDSq3r7tr4S/YD/AOS+at/2K03/AKVW9fdtfy1xl/yPcT/i/RHuYf8AhRCi'
       'iivmTYKKKKAPj/8A4KN/8hL4c/8AcU/lbV8rV9U/8FG/+Ql8Of8AuKfytq+V'
       'q/f/AAq/5E9T/r4//SYHlY7+IvQKKKK/TDiCiiigAooooAKKKKACiiigAooo'
       'oAKKKKACiiigAooooA98/YD/AOS+at/2K03/AKVW9fdtfCX7Af8AyXzVv+xW'
       'm/8ASq3r7tr+WuMv+R7if8X6I9zD/wAKIUUUV8ybBRRRQB4J+1v8GvFnxZn8'
       'KTeFr/RLVtH+2ef/AGlNKgbzhCF2+XG+ceW2c46jrXhv/DIXxd/6Dngb/wAC'
       '7r/4xX3bRXsZfn+ZZbTdLC1nCLd7Lvor/gjOdKE3eSPhL/hkL4u/9BzwN/4F'
       '3X/xij/hkL4u/wDQc8Df+Bd1/wDGK+7aK7v9cs9/6CZE/V6X8p8Jf8MhfF3/'
       'AKDngb/wLuv/AIxR/wAMhfF3/oOeBv8AwLuv/jFfdtFH+uWe/wDQTIPq9L+U'
       '+Ev+GQvi7/0HPA3/AIF3X/xij/hkL4u/9BzwN/4F3X/xivu2ij/XLPf+gmQf'
       'V6X8p8Jf8MhfF3/oOeBv/Au6/wDjFH/DIXxd/wCg54G/8C7r/wCMV920Uf65'
       'Z7/0EyD6vS/lPhL/AIZC+Lv/AEHPA3/gXdf/ABij/hkL4u/9BzwN/wCBd1/8'
       'Yr7too/1yz3/AKCZB9Xpfynwl/wyF8Xf+g54G/8AAu6/+MUf8MhfF3/oOeBv'
       '/Au6/wDjFfdtFH+uWe/9BMg+r0v5T4S/4ZC+Lv8A0HPA3/gXdf8Axij/AIZC'
       '+Lv/AEHPA3/gXdf/ABivu2ij/XLPf+gmQfV6X8p8Jf8ADIXxd/6Dngb/AMC7'
       'r/4xR/wyF8Xf+g54G/8AAu6/+MV920Uf65Z7/wBBMg+r0v5T4S/4ZC+Lv/Qc'
       '8Df+Bd1/8Yo/4ZC+Lv8A0HPA3/gXdf8Axivu2ij/AFyz3/oJkH1el/KfM37L'
       'PwD8cfDD4lX3ifxPqXh25tbjR5LBE06eZ3DtNFICQ8ajGI27+nFfTNFFeBic'
       'TVxVWVatLmlLVt9TWMVFWQUUUVgMKKKKACiiigAooooAKKKKACiiigAooooA'
       'KKKKACiiigAooooAKKKKACiiigAooooAKKKKAP/Z',

    // Book item
    '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAUDBAQEAwUEBAQFBQUGBwwIBwcH'
       'Bw8LCwkMEQ8SEhEPERETFhwXExQaFRERGCEYGh0dHx8fExciJCIeJBweHx7/'
       '2wBDAQUFBQcGBw4ICA4eFBEUHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4e'
       'Hh4eHh4eHh4eHh4eHh4eHh4eHh4eHh7/wAARCADIAMgDASIAAhEBAxEB/8QA'
       'HwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUF'
       'BAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkK'
       'FhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1'
       'dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXG'
       'x8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEB'
       'AQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAEC'
       'AxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRom'
       'JygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOE'
       'hYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU'
       '1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwD7LooooAKK'
       'KKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooo'
       'oAKKKKAPIf2ivjRc/Ca88N2lp4S/4SKbXPtW1f7RFr5XkCInkxuGyJD6Y298'
       '15f/AMNb+I/+iO/+XLH/APGKP29P+Ru+GP8A3Fv/AEXb14bXi5lmVXC1VCCV'
       'rX1+fmfO5vm9bBVlTppNNX1v3fmux7l/w1v4j/6I7/5csf8A8Yo/4a38R/8A'
       'RHf/AC5Y/wD4xXhtFef/AG5iOy/H/M8v/WTFfyx+5/5nuX/DW/iP/ojv/lyx'
       '/wDxij/hrfxH/wBEd/8ALlj/APjFeG0Uf25iOy/H/MP9ZMV/LH7n/me5f8Nb'
       '+I/+iO/+XLH/APGKP+Gt/Ef/AER3/wAuWP8A+MV4bRR/bmI7L8f8w/1kxX8s'
       'fuf+Z7l/w1v4j/6I7/5csf8A8Yo/4a38R/8ARHf/AC5Y/wD4xXhtFH9uYjsv'
       'x/zD/WTFfyx+5/5nuX/DW/iP/ojv/lyx/wDxij/hrfxH/wBEd/8ALlj/APjF'
       'eG0Uf25iOy/H/MP9ZMV/LH7n/me5f8Nb+I/+iO/+XLH/APGKP+Gt/Ef/AER3'
       '/wAuWP8A+MV4bRR/bmI7L8f8w/1kxX8sfuf+Z7l/w1v4j/6I7/5csf8A8Yo/'
       '4a38R/8ARHf/AC5Y/wD4xXhtFH9uYjsvx/zD/WTFfyx+5/5nuX/DW/iP/ojv'
       '/lyx/wDxij/hrfxH/wBEd/8ALlj/APjFeG0Uf25iOy/H/MP9ZMV/LH7n/me5'
       'f8Nb+I/+iO/+XLH/APGKP+Gt/Ef/AER3/wAuWP8A+MV4bRR/bmI7L8f8w/1k'
       'xX8sfuf+Z9WfAb4/XvxN+IF34Rv/AAN/wj0sGlPqIm/tYXW8LLHHt2iJcZ8w'
       'nOf4enNe6V8W/sbf8nIal/2KEv8A6WQV9pV9FharrUYzluz6zBV5V8PCpLdo'
       'KKKK6DqCiiigD5R/b0/5G74Y/wDcW/8ARdvXhte5ft6f8jd8Mf8AuLf+i7ev'
       'Da+Vzz/eF6fqz4niT/eo/wCFfmwooorxj58KKKKACiiigAooooAKKKKACiii'
       'gAooooAKKKKACiiigD079jb/AJOQ1L/sUJf/AEsgr7Sr4t/Y2/5OQ1L/ALFC'
       'X/0sgr7Sr7bLv92h6H6NlX+50/QKKKK7T0AooooA+Uf29P8Akbvhj/3Fv/Rd'
       'vXhte5ft6f8AI3fDH/uLf+i7evDa+Vzz/eF6fqz4niT/AHqP+Ffmwooorxj5'
       '8KKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigD079jb/k5DUv+xQl/'
       '9LIK+0q+Lf2Nv+TkNS/7FCX/ANLIK+0q+2y7/doeh+jZV/udP0Ciiiu09AKK'
       'KKAPlH9vT/kbvhj/ANxb/wBF29eG17l+3p/yN3wx/wC4t/6Lt68Nr5XPP94X'
       'p+rPieJP96j/AIV+bCiiivGPnwooooAKKKKACiiigAooooAKKKKACiiigAoo'
       'ooAKKKKAPTv2Nv8Ak5DUv+xQl/8ASyCvtKvi39jb/k5DUv8AsUJf/SyCvtKv'
       'tsu/3aHofo2Vf7nT9AooortPQCiiigD5R/b0/wCRu+GP/cW/9F29eG17l+3p'
       '/wAjd8Mf+4t/6Lt68Nr5XPP94Xp+rPieJP8Aeo/4V+bCiiivGPnwooooAKKK'
       'KACiiigAooooAKKKKACiiigAooooAKKKKAPTv2Nv+TkNS/7FCX/0sgr7Sr4t'
       '/Y2/5OQ1L/sUJf8A0sgr7Sr7bLv92h6H6NlX+50/QKKKK7T0AooooA+Uf29P'
       '+Ru+GP8A3Fv/AEXb14bXuX7en/I3fDH/ALi3/ou3rw2vlc8/3hen6s+J4k/3'
       'qP8AhX5sKKKK8Y+fCiiigAr7G13/AIWL/wAKp8F/8K52/a/sVt9r3eRjyvIX'
       'r5vv/d5r45r6W+IUGh+N/hV4N0nTvHXhGwu9Ptrd7hb7VUjKEQBSuFyQwPY4'
       'r1MulyxqW3stnZ79z2spnywq2vey2dnv0Zj/ALWOnWEmveGLOx02NfEV3Gy3'
       'X2aAqs5YoEGcYY7t4HcZ57Viv8ErGw1HT9C1/wAf6bpviLUEDW+nraPKCSSA'
       'DJuABJBAyOSOM10Xxd8feG7C28A6fp2qQ+JNR8O3Vtc3V3C25XESqGG/oS5G'
       'eCcYGaueLYvBfjL4m6H8QrX4gaFZ6fbC3lurW7n8q6BifcFVDzzwPbkjNdNW'
       'nRqVpy0butL2069dWdlelh61epPSTvHS9rK2r0au11PKIPhX4ql+JT+A/KgX'
       'UEHmPMWPkiHAPm5xnbyO2cnGM106fBOy1K51PSfDHj3TtY17TFJudPNo8OCD'
       'ghZCxDYPGcYBIBIrqLT4w+Gx+0LP4gdnXQ5dNGlLdmM5GHD+aVxnbuBHTOMH'
       'Hap/AqeDPh7458QeObzx9oeo2V1HMLO0sZ/NuWEkgfDoOhG0D05ySKzp4bDN'
       '2Wqu03e1l0ZlSwmDbsrSXM023ay6Na6+upQ/Zzt54/hf8SrV4XWdbV4zHt+Y'
       'N5Eoxj1zxXB+J/hlH4T8EW2teKvEA07WLxS1roqWvmzMOxdt42e/Bx05PFeg'
       '/Anx1punaN8Q9dutS0zT9Qu5nvbO1urhEMkm2VwqqSC3zEDj1rI+K7+EviX4'
       'Zi8eaVrdhpniKGIR3+k3t8kbyhB/yzDkZI7Y4YejAgucKU8LG2sknZfPf18g'
       'nTo1MHC3vSSdle2l3r6+X5nh9FFFeKfPBRRRQAUUUUAenfsbf8nIal/2KEv/'
       'AKWQV9pV8W/sbf8AJyGpf9ihL/6WQV9pV9tl3+7Q9D9Gyr/c6foFFFFdp6AU'
       'UUUAfKP7en/I3fDH/uLf+i7evDa9y/b0/wCRu+GP/cW/9F29eG18rnn+8L0/'
       'VnxPEn+9R/wr82FFFFeMfPhRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQA'
       'UUUUAenfsbf8nIal/wBihL/6WQV9pV8W/sbf8nIal/2KEv8A6WQV9pV9tl3+'
       '7Q9D9Gyr/c6foFFFFdp6AUUUUAfKP7en/I3fDH/uLf8Aou3rw2vcv29P+Ru+'
       'GP8A3Fv/AEXb14bXyuef7wvT9WfE8Sf71H/CvzYUUUV4x8+FFFFABRRRQAUU'
       'UUAFFFFABRRRQAUUUUAFFFFABRRRQB6d+xt/ychqX/YoS/8ApZBX2lXxb+xt'
       '/wAnIal/2KEv/pZBX2lX22Xf7tD0P0bKv9zp+gUUUV2noBRRRQB8o/t6f8jd'
       '8Mf+4t/6Lt68Nr3L9vT/AJG74Y/9xb/0Xb14bXyuef7wvT9WfE8Sf71H/Cvz'
       'YUUUV4x8+FFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQB6d+xt/yc'
       'hqX/AGKEv/pZBX2lXxb+xt/ychqX/YoS/wDpZBX2lX22Xf7tD0P0bKv9zp+g'
       'UUUV2noBRRRQB8o/t6f8jd8Mf+4t/wCi7evDa9y/b0/5G74Y/wDcW/8ARdvX'
       'htfK55/vC9P1Z8TxJ/vUf8K/NhRRRXjHz4UUUUAFFFFABRRRQAUUUUAFFFFA'
       'BRRRQAUUUUAFFFFAHp37G3/JyGpf9ihL/wClkFfaVfFv7G3/ACchqX/YoS/+'
       'lkFfaVfbZd/u0PQ/Rsq/3On6BRRRXaegFFFFAHhf7VPwk8YfE3UfCN/4RvdC'
       'tpdE+2+cNUllRX84Qhdvlo2ceW2c47dea8h/4Zo+Nn/QW+Hv/gRef/Gq+0qK'
       '56uFo1nzTjdnLXwWHry5qkE2fFv/AAzR8bP+gt8Pf/Ai8/8AjVH/AAzR8bP+'
       'gt8Pf/Ai8/8AjVfaVFZf2dhv5EY/2Vg/+faPi3/hmj42f9Bb4e/+BF5/8ao/'
       '4Zo+Nn/QW+Hv/gRef/Gq+0qKP7Ow38iD+ysH/wA+0fFv/DNHxs/6C3w9/wDA'
       'i8/+NUf8M0fGz/oLfD3/AMCLz/41X2lRR/Z2G/kQf2Vg/wDn2j4t/wCGaPjZ'
       '/wBBb4e/+BF5/wDGqP8Ahmj42f8AQW+Hv/gRef8AxqvtKij+zsN/Ig/srB/8'
       '+0fFv/DNHxs/6C3w9/8AAi8/+NUf8M0fGz/oLfD3/wACLz/41X2lRR/Z2G/k'
       'Qf2Vg/8An2j4t/4Zo+Nn/QW+Hv8A4EXn/wAao/4Zo+Nn/QW+Hv8A4EXn/wAa'
       'r7Soo/s7DfyIP7Kwf/PtHxb/AMM0fGz/AKC3w9/8CLz/AONUf8M0fGz/AKC3'
       'w9/8CLz/AONV9pUUf2dhv5EH9lYP/n2j4t/4Zo+Nn/QW+Hv/AIEXn/xqj/hm'
       'j42f9Bb4e/8AgRef/Gq+0qKP7Ow38iD+ysH/AM+0fFv/AAzR8bP+gt8Pf/Ai'
       '8/8AjVH/AAzR8bP+gt8Pf/Ai8/8AjVfaVFH9nYb+RB/ZWD/59o+cf2bPgj49'
       '8AfFK98W+LdQ8Mz282iSadHHpc07OGM8UgJEkajGEbnPpxX0dRRXXCEYRUYq'
       'yR206cacVCCskFFFFUWFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRR'
       'QAUUUUAFFFFABRRRQAUUUUAFFFFAH//Z',

    // Bottle item
    '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAUDBAQEAwUEBAQFBQUGBwwIBwcH'
       'Bw8LCwkMEQ8SEhEPERETFhwXExQaFRERGCEYGh0dHx8fExciJCIeJBweHx7/'
       '2wBDAQUFBQcGBw4ICA4eFBEUHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4e'
       'Hh4eHh4eHh4eHh4eHh4eHh4eHh4eHh7/wAARCADIAMgDASIAAhEBAxEB/8QA'
       'HwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUF'
       'BAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkK'
       'FhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1'
       'dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXG'
       'x8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEB'
       'AQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAEC'
       'AxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRom'
       'JygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOE'
       'hYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU'
       '1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwD7LooooAKK'
       'KKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooo'
       'oAKKKKAPK/jr8WNU+HWt+F9F0Xwb/wAJPf8AiH7X5UX9prZ+X9nWNjyyMDkO'
       'TyR93vmuM/4Xx8UP+iD/APl3W3/xuj9qD/ktfwf/AO43/wCk0VSV8FxTxTi8'
       'oxcaFCMWnFPVO97tdGux9Jk+T0MdQdSo2mnbS3ZeT7kf/C+Pih/0Qf8A8u62'
       '/wDjdH/C+Pih/wBEH/8ALutv/jdSUV81/wARCzL+SH3S/wDkj1v9WMJ/NL71'
       '/kR/8L4+KH/RB/8Ay7rb/wCN0f8AC+Pih/0Qf/y7rb/43UlFH/EQsy/kh90v'
       '/kg/1Ywn80vvX+RH/wAL4+KH/RB//Lutv/jdH/C+Pih/0Qf/AMu62/8AjdSU'
       'Uf8AEQsy/kh90v8A5IP9WMJ/NL71/kR/8L4+KH/RB/8Ay7rb/wCN0f8AC+Pi'
       'h/0Qf/y7rb/43UlFH/EQsy/kh90v/kg/1Ywn80vvX+RH/wAL4+KH/RB//Lut'
       'v/jdH/C+Pih/0Qf/AMu62/8AjdSUUf8AEQsy/kh90v8A5IP9WMJ/NL71/kR/'
       '8L4+KH/RB/8Ay7rb/wCN0f8AC+Pih/0Qf/y7rb/43UlFH/EQsy/kh90v/kg/'
       '1Ywn80vvX+RH/wAL4+KH/RB//Lutv/jdH/C+Pih/0Qf/AMu62/8AjdSUUf8A'
       'EQsy/kh90v8A5IP9WMJ/NL71/kR/8L4+KH/RB/8Ay7rb/wCN0f8AC+Pih/0Q'
       'f/y7rb/43UlFH/EQsy/kh90v/kg/1Ywn80vvX+RH/wAL4+KH/RB//Lutv/jd'
       'H/C+Pih/0Qf/AMu62/8AjdSUUf8AEQsy/kh90v8A5IP9WMJ/NL71/kb3wh+M'
       '+veMviVceB/EPw+/4Re6i0dtVST+2UvN6CZIgMJGAMlm53Z+XpzmvZa+aPhH'
       '/wAndXH/AGITf+l6V9L1+oZPjJ47A0sRUSTkru236nyGOoRw+InSjsmFFFFe'
       'kcgUUUUAfPH7UH/Ja/g//wBxv/0miqSo/wBqD/ktfwf/AO43/wCk0VSV+O+I'
       'X/Iyh/gX/pUj7rhj/dJf4n+SCiiivhD6MKKKKACiiigAooooAKKKKACiiigA'
       'ooooAKKKKACiiigDL+Ef/J3Vx/2ITf8ApelfS9fNHwj/AOTurj/sQm/9L0r6'
       'Xr+gOGP+RTQ/wn5nm/8AvtT1CiiivdPOCiiigD54/ag/5LX8H/8AuN/+k0VS'
       'VH+1B/yWv4P/APcb/wDSaKpK/HfEL/kZQ/wL/wBKkfdcMf7pL/E/yQUUUV8I'
       'fRhRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAZfwj/5O6uP+xCb/'
       'ANL0r6Xr5o+Ef/J3Vx/2ITf+l6V9L1/QHDH/ACKaH+E/M83/AN9qeoUUUV7p'
       '5wUUUUAfPH7UH/Ja/g//ANxv/wBJoqkqP9qD/ktfwf8A+43/AOk0VSV+O+IX'
       '/Iyh/gX/AKVI+64Y/wB0l/if5IKKKK+EPowooooAKKKKACiiigAooooAKKKK'
       'ACiiigAooooAKKKKAMv4R/8AJ3Vx/wBiE3/pelfS9fNHwj/5O6uP+xCb/wBL'
       '0r6Xr+gOGP8AkU0P8J+Z5v8A77U9Qooor3TzgooooA+eP2oP+S1/B/8A7jf/'
       'AKTRVJUf7UH/ACWv4P8A/cb/APSaKpK/HfEL/kZQ/wAC/wDSpH3XDH+6S/xP'
       '8kFFFFfCH0YUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFAGX8I/8A'
       'k7q4/wCxCb/0vSvpevmj4R/8ndXH/YhN/wCl6V9L1/QHDH/Ipof4T8zzf/fa'
       'nqFFFFe6ecFFFFAHzx+1B/yWv4P/APcb/wDSaKpKj/ag/wCS1/B//uN/+k0V'
       'SV+O+IX/ACMof4F/6VI+64Y/3SX+J/kgooor4Q+jCiiigD0nwB9t/wCEEvf7'
       'N/4/POfyen3tq4+9x+dJ4pjuP+EDMniGGM6nvAjdUBIO7uV4Hy59vxqn4Sms'
       'pfAl/psuo2VrcTyOEE84Tqq8+uKX7Tp+i+BrvSp9VtNQuZy3lpbyeYqZAA57'
       'AEZ7V+oU68HlsISl7vsWruS5U+nubuXZ3+R8hOnL63KSWvtF0d7f4u3dfiYt'
       'j4YU6PHquranFpttMQIsxmRmz04FM1bw1/Zd3aG81CMaddDKXkcZcAYzyo59'
       'K2rm507xJ4T0+xGp2theWYVWW5fYrALtyD+Rqr441SwbRtN0OxuVu/sir5ky'
       '/dyF2gA9+pP5V4eJwGW0sLKpFJpRg4y5necn8UXFPbfZJruehSxOKnWUG3du'
       'SatpFdGnb87p9jR+Imk6FC8Ti6g02UQsY4IrMkTEdMlcAc8c0+TR/D58BW8j'
       'XsEal/8AkICyJdjvb5cfe9uvaq/j42OuwW+pWWr6eBDAxaGSbbKe+Avr7cUz'
       'T5bHVPh7Do41OytLqKUki5l2D75b+Rr167wzzLFKNKDUqb5Xd+8/d0+Kyvrt'
       'Z6adb8VNVVhKLc5JqSvptv5X++619CW1SKP4YarHBN58S3DBJNpXeN6YOD0z'
       '6Vh2XhlP7Ii1TVtTi023nOIcxGRn98DtWpa3Fnb/AA51LTnvrVrkTkKiyglw'
       'HXlR1I4JzWjYa/8AbfDFnbadrdrpV/bIsci3IUK4UY6sD6A8VzOhgcVKisRa'
       '8aKtG/XmenxRvZdOZPzNVUxFFT9ls6ju/Ky12e/ezOQ8SaDPorQSGaO5trhd'
       '0MydGHB6duorHro/GF9ezw28F3r1rqjBmYrBGAsfTB3ADOcn8q5yvj82p4en'
       'i5Rw6ajpo2m1prs5L8W1s9T3MFOrOinVd35X/VL8gooorzTrCiiigDL+Ef8A'
       'yd1cf9iE3/pelfS9fNHwj/5O6uP+xCb/ANL0r6Xr+gOGP+RTQ/wn5nm/++1P'
       'UKKKK9084KKKKAPnj9qD/ktfwf8A+43/AOk0VSVH+1B/yWv4P/8Acb/9Joqk'
       'r8d8Qv8AkZQ/wL/0qR91wx/ukv8AE/yQUUUV8IfRhRRRQAUUUUAFFFFABRRR'
       'QAUUUUAFFFFABRRRQAUUUUAZfwj/AOTurj/sQm/9L0r6Xr5o+Ef/ACd1cf8A'
       'YhN/6XpX0vX9AcMf8imh/hPzPN/99qeoUUUV7p5wUUUUAfPH7UH/ACWv4P8A'
       '/cb/APSaKpKj/ag/5LX8H/8AuN/+k0VSV+O+IX/Iyh/gX/pUj7rhj/dJf4n+'
       'SCiiivhD6MKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigDL+Ef/J3'
       'Vx/2ITf+l6V9L180fCP/AJO6uP8AsQm/9L0r6Xr+gOGP+RTQ/wAJ+Z5v/vtT'
       '1CiiivdPOCiiigD54/ag/wCS1/B//uN/+k0VSVH+1B/yWv4P/wDcb/8ASaKp'
       'K/HfEL/kZQ/wL/0qR91wx/ukv8T/ACQUUUV8IfRhRRRQAUUUUAFFFFABRRRQ'
       'AUUUUAFFFFABRRRQAUUUUAZfwj/5O6uP+xCb/wBL0r6Xr5o+Ef8Ayd1cf9iE'
       '3/pelfS9f0Bwx/yKaH+E/M83/wB9qeoUUUV7p5wUUUUAfPH7UH/Ja/g//wBx'
       'v/0miqSo/wBqD/ktfwf/AO43/wCk0VSV+O+IX/Iyh/gX/pUj7rhj/dJf4n+S'
       'CiiivhD6MKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigDL+Ef/J3V'
       'x/2ITf8ApelfS9fNHwj/AOTurj/sQm/9L0r6Xr+gOGP+RTQ/wn5nm/8AvtT1'
       'CiiivdPOCiiigDxr9on4ceOPGXijwX4h8D3Xh2G68O/b/MTWJJljf7QkSDAi'
       'Qk4Cv3HOOvNcb/wrr9oz/n6+FP8A38v/AP4mvpeivNxmT4HHTVTEUlJpWu+3'
       '9M66GOxGHjy0ptI+aP8AhXX7Rn/P18Kf+/l//wDE0f8ACuv2jP8An6+FP/fy'
       '/wD/AImvpeiuT/VjKf8AnxE2/tfG/wDPxnzR/wAK6/aM/wCfr4U/9/L/AP8A'
       'iaP+FdftGf8AP18Kf+/l/wD/ABNfS9FH+rGU/wDPiIf2vjf+fjPmj/hXX7Rn'
       '/P18Kf8Av5f/APxNH/Cuv2jP+fr4U/8Afy//APia+l6KP9WMp/58RD+18b/z'
       '8Z80f8K6/aM/5+vhT/38v/8A4mj/AIV1+0Z/z9fCn/v5f/8AxNfS9FH+rGU/'
       '8+Ih/a+N/wCfjPmj/hXX7Rn/AD9fCn/v5f8A/wATR/wrr9oz/n6+FP8A38v/'
       'AP4mvpeij/VjKf8AnxEP7Xxv/PxnzR/wrr9oz/n6+FP/AH8v/wD4mj/hXX7R'
       'n/P18Kf+/l//APE19L0Uf6sZT/z4iH9r43/n4z5o/wCFdftGf8/Xwp/7+X//'
       'AMTR/wAK6/aM/wCfr4U/9/L/AP8Aia+l6KP9WMp/58RD+18b/wA/GfNH/Cuv'
       '2jP+fr4U/wDfy/8A/iaP+FdftGf8/Xwp/wC/l/8A/E19L0Uf6sZT/wA+Ih/a'
       '+N/5+M+aP+FdftGf8/Xwp/7+X/8A8TR/wrr9oz/n6+FP/fy//wDia+l6KP8A'
       'VjKf+fEQ/tfG/wDPxng/wW+GHxJ0L4xXPjvx3eeEnjfw++kxRaLJcE5NwkoZ'
       'hKg44cEhv7vHU17xRRXr0KFPD01SpK0VsjhqVJVZOc3dsKKKK2ICiiigAooo'
       'oAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiig'
       'D//Z',

    // Badge item
    '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAUDBAQEAwUEBAQFBQUGBwwIBwcH'
       'Bw8LCwkMEQ8SEhEPERETFhwXExQaFRERGCEYGh0dHx8fExciJCIeJBweHx7/'
       '2wBDAQUFBQcGBw4ICA4eFBEUHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4e'
       'Hh4eHh4eHh4eHh4eHh4eHh4eHh4eHh7/wAARCADIAMgDASIAAhEBAxEB/8QA'
       'HwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUF'
       'BAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkK'
       'FhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1'
       'dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXG'
       'x8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEB'
       'AQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAEC'
       'AxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRom'
       'JygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOE'
       'hYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU'
       '1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwD7LooooAKK'
       'KKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooo'
       'oAKKKKAPH/2j/jXN8Ibjw5b2/hP/AISCXW/tW1f7RFr5XkiI9433Z8z2xt75'
       'ryj/AIbF1j/okX/lyJ/8Yo/4KD/8jD8Nf+4r/wCgW1fOde1luW0sVSc5t3vb'
       'T5eR9FlGUUcbRdSo2mnbS3ZeT7n0Z/w2LrH/AESL/wAuRP8A4xR/w2LrH/RI'
       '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'
       'jNfb9FH9o4n+dh/auM/5+M+IP+GVvjL/ANBnwD/4E3f/AMZo/wCGVvjL/wBB'
       'nwD/AOBN3/8AGa+36KP7RxP87D+1cZ/z8Z8Qf8MrfGX/AKDPgH/wJu//AIzR'
       '/wAMrfGX/oM+Af8AwJu//jNfb9FH9o4n+dh/auM/5+M+IP8Ahlb4y/8AQZ8A'
       '/wDgTd//ABmj/hlb4y/9BnwD/wCBN3/8Zr7foo/tHE/zsP7Vxn/PxnxB/wAM'
       'rfGX/oM+Af8AwJu//jNH/DK3xl/6DPgH/wACbv8A+M19v0Uf2jif52H9q4z/'
       'AJ+M+IP+GVvjL/0GfAP/AIE3f/xmj/hlb4y/9BnwD/4E3f8A8Zr7foo/tHE/'
       'zsP7Vxn/AD8Z8Qf8MrfGX/oM+Af/AAJu/wD4zR/wyt8Zf+gz4B/8Cbv/AOM1'
       '9v0Uf2jif52H9q4z/n4z5s/Zj+BXjv4cfE6+8VeKtR8N3FtPosmnxx6bNM7h'
       '2mikBIkjUYwjc59OK+k6KK5JzlOTlJ3bOKpUlUk5zd2woooqSAooooAKKKKA'
       'CiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooA/'
       '/9k=',

    // Bag item
    '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAUDBAQEAwUEBAQFBQUGBwwIBwcH'
       'Bw8LCwkMEQ8SEhEPERETFhwXExQaFRERGCEYGh0dHx8fExciJCIeJBweHx7/'
       '2wBDAQUFBQcGBw4ICA4eFBEUHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4e'
       'Hh4eHh4eHh4eHh4eHh4eHh4eHh4eHh7/wAARCADIAMgDASIAAhEBAxEB/8QA'
       'HwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUF'
       'BAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkK'
       'FhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1'
       'dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXG'
       'x8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEB'
       'AQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAEC'
       'AxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRom'
       'JygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOE'
       'hYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU'
       '1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwD7LooooAKK'
       'KKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooo'
       'oAKKKKAPIf2ifjPc/Ce88N2dn4S/4SKfXPtW1f7RFr5XkCInkxuGyJD6Y298'
       '15j/AMNaeJf+iOf+XNH/APGKP28f+Rx+GH/cW/8ARdvXiVcWJxMqUrI+myXJ'
       'aGOoOpUbTTtpbsvJ9z23/hrTxL/0Rz/y5o//AIxR/wANaeJf+iOf+XNH/wDG'
       'K8Sorn+vVOyPX/1Wwn80vvX+R7b/AMNaeJf+iOf+XNH/APGKP+GtPEv/AERz'
       '/wAuaP8A+MV4lRR9eqdkH+q2E/ml96/yPbf+GtPEv/RHP/Lmj/8AjFH/AA1p'
       '4l/6I5/5c0f/AMYrxKij69U7IP8AVbCfzS+9f5Htv/DWniX/AKI5/wCXNH/8'
       'Yo/4a08S/wDRHP8Ay5o//jFeJUUfXqnZB/qthP5pfev8j23/AIa08S/9Ec/8'
       'uaP/AOMUf8NaeJf+iOf+XNH/APGK8Soo+vVOyD/VbCfzS+9f5Htv/DWniX/o'
       'jn/lzR//ABij/hrTxL/0Rz/y5o//AIxXiVFH16p2Qf6rYT+aX3r/ACPbf+Gt'
       'PEv/AERz/wAuaP8A+MUf8NaeJf8Aojn/AJc0f/xivEqKPr1Tsg/1Wwn80vvX'
       '+R7b/wANaeJf+iOf+XNH/wDGKP8AhrTxL/0Rz/y5o/8A4xXiVFH16p2Qf6rY'
       'T+aX3r/I9t/4a08S/wDRHP8Ay5o//jFH/DWniX/ojn/lzR//ABivEqKPr1Ts'
       'g/1Wwn80vvX+R9TfAf4+33xM+IF34Rv/AAN/wj0sGlPqQm/tZbreqyxx7doi'
       'XGfMJzn+HpzXudfGH7HX/JyWo/8AYny/+lkFfZ9ejSm5wUmfHY/Dxw+JnSjs'
       'n1CiiitDjCiiigD5T/bx/wCRx+GH/cW/9F29eJV7b+3j/wAjj8MP+4t/6Lt6'
       '8Srysd/EXofe8Lf7pL/E/wAkFFFFcR9KFFFFABRRRQAUUUUAFFFFABRRRQAU'
       'UUUAFFFFABRRRQB6V+x1/wAnJaj/ANifL/6WQV9n18Yfsdf8nJaj/wBifL/6'
       'WQV9n17mH/hRPy/OP9+q+oUUUVseaFFFFAHyn+3j/wAjj8MP+4t/6Lt68Sr2'
       '39vH/kcfhh/3Fv8A0Xb14lXlY7+IvQ+94W/3SX+J/kgoooriPpQooooAKKKK'
       'ACiiigAooooAKKKKACiiigAooooAKKKKAPSv2Ov+TktR/wCxPl/9LIK+z6+M'
       'P2Ov+TktR/7E+X/0sgr7Pr3MP/Cifl+cf79V9QooorY80KKKKAPlP9vH/kcf'
       'hh/3Fv8A0Xb14lXtv7eP/I4/DD/uLf8Aou3rxKvKx38Reh97wt/ukv8AE/yQ'
       'UUUVxH0oUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFAHpX7HX/JyW'
       'o/8AYny/+lkFfZ9fGH7HX/JyWo/9ifL/AOlkFfZ9e5h/4UT8vzj/AH6r6hRR'
       'RWx5oUUUUAfKf7eP/I4/DD/uLf8Aou3rxKvbf28f+Rx+GH/cW/8ARdvXiVeV'
       'jv4i9D73hb/dJf4n+SCiiiuI+lCiiigAoopUVndUUZZjgD3oASivRW+B/wAU'
       'VUk+Fzgel9bH/wBqVxGvaNqmg6nJpms2M9jeR43RSrg4PQj1B9RxVypyjurH'
       'PSxVCs7U5pvyaZRoooqDoCiiigAooooAKKKKACiiigD0r9jr/k5LUf8AsT5f'
       '/SyCvs+vjD9jr/k5LUf+xPl/9LIK+z69zD/won5fnH+/VfUKKKK2PNCiiigD'
       '5T/bx/5HH4Yf9xb/ANF29eJV7b+3j/yOPww/7i3/AKLt68Srysd/EXofe8Lf'
       '7pL/ABP8kFFFFcR9KFFFFABUtl/x+Q/9dF/nUVPt3Ec8cjZwrAnHsaYnsfWv'
       'xvsPCs3j7wnqGv8AjNtAntH3wQrZu5nAkUn96p2x8jGT61wH7ScGoXXxo0Nb'
       'zwy+pWjQRRW9tDMwfUEEjM67lG5DliOMkde9HxF+I3wk8d6np9/ren+Mt1gp'
       'VIoEt0SQEgkNlye3YisvxL8bv7S+KeheKrbRSun6MskcVvJIPMkEqlXYkcKc'
       'EYHPTrzXfVqQlfXdo+SwOExVL2b5G3GMlZ2SV9kmrPXrfY7fw58KNF8QPJaa'
       'x8J7zwnC8JaO/i8Q/aWVuMAxlsj8VPSuC+Dvww0vWvGPiaDxJNJJpnhuRorh'
       'ImKGdwzgcjkLiNicc9Oa3NM+LPw7034lXPjKDRfEstzfwsly87xP5PC/LEm4'
       'cHAyS3AGAOeMv4Q+OL6H4n+KrrSfD99rWl63JPdXNlCF+0LF5rFWC5wxAkIK'
       'g/xdeKT9k5R9f62SNEsfGlV3Xupq7ejvrZylJ7efyNr4XeGPhZ47tvE1/aeF'
       'ryz+wQr5drNqErqgIkKyKwYHJ28qxYDaMHk18/V9X/Dey0Xwf4Q8YarD4e1n'
       'w7pTwBhJrbBbmZgr/IEH3VXcAucli554r5QrKvFKMe+p35VVdStWs24rltd3'
       '6a9X8/xCiiiuU9sKKKKACiiigD0r9jr/AJOS1H/sT5f/AEsgr7Pr4w/Y6/5O'
       'S1H/ALE+X/0sgr7Pr3MP/Cifl+cf79V9QooorY80KKKKAPlP9vH/AJHH4Yf9'
       'xb/0Xb14lXtv7eP/ACOPww/7i3/ou3rxKvKx38Reh97wt/ukv8T/ACQUUUVx'
       'H0oUUUUAFFFFABRRRQAVNZXd1Y3KXNlczW06HKSwuUZfoRyKhopiaT0Zpavr'
       '+u6wiJq+talqKocqLq6eUL9NxOKzaKKG29xRioq0VYKKKKRQUUUUAFFFFAHp'
       'X7HX/JyWo/8AYny/+lkFfZ9fGH7HX/JyWo/9ifL/AOlkFfZ9e5h/4UT8vzj/'
       'AH6r6hRRRWx5oUUUUAfKf7eP/I4/DD/uLf8Aou3rxKvbf28f+Rx+GH/cW/8A'
       'RdvXiVeVjv4i9D73hb/dJf4n+SCiiiuI+lCiiigAooooAKKKKACiiigAoooo'
       'AKKKKACiiigAooooA9K/Y6/5OS1H/sT5f/SyCvs+vjD9jr/k5LUf+xPl/wDS'
       'yCvs+vcw/wDCifl+cf79V9QooorY80KKKKAPlP8Abx/5HH4Yf9xb/wBF29eJ'
       'V7b+3j/yOPww/wC4t/6Lt68Srysd/EXofe8Lf7pL/E/yQUUUVxH0oUUUUAFF'
       'FFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFAHpX7HX/JyWo/9ifL/AOlkFfZ9'
       'fGH7HX/JyWo/9ifL/wClkFfZ9e5h/wCFE/L84/36r6hRRRWx5oUUUUAfKf7e'
       'P/I4/DD/ALi3/ou3rxKvbf28f+Rx+GH/AHFv/RdvXiVeVjv4i9D73hb/AHSX'
       '+J/kgoooriPpQooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKAPSv2O'
       'v+TktR/7E+X/ANLIK+z6+MP2Ov8Ak5LUf+xPl/8ASyCvs+vcw/8ACifl+cf7'
       '9V9QooorY80KKKKAPDP2p/hL4w+JmpeEb/wje6FbS6H9t84apLKiv56whdvl'
       'o2ceW2c47dea8j/4Zs+Nv/QV+Hn/AIEXn/xqvs+is50oTd5I68Pj8Th48tKb'
       'S3PjD/hmz42/9BX4ef8AgRef/GqP+GbPjb/0Ffh5/wCBF5/8ar7Poqfq9L+U'
       '3/tjHf8AP1nxh/wzZ8bf+gr8PP8AwIvP/jVH/DNnxt/6Cvw8/wDAi8/+NV9n'
       '0UfV6X8of2xjv+frPjD/AIZs+Nv/AEFfh5/4EXn/AMao/wCGbPjb/wBBX4ef'
       '+BF5/wDGq+z6KPq9L+UP7Yx3/P1nxh/wzZ8bf+gr8PP/AAIvP/jVH/DNnxt/'
       '6Cvw8/8AAi8/+NV9n0UfV6X8of2xjv8An6z4w/4Zs+Nv/QV+Hn/gRef/ABqj'
       '/hmz42/9BX4ef+BF5/8AGq+z6KPq9L+UP7Yx3/P1nxh/wzZ8bf8AoK/Dz/wI'
       'vP8A41R/wzZ8bf8AoK/Dz/wIvP8A41X2fRR9Xpfyh/bGO/5+s+MP+GbPjb/0'
       'Ffh5/wCBF5/8ao/4Zs+Nv/QV+Hn/AIEXn/xqvs+ij6vS/lD+2Md/z9Z8Yf8A'
       'DNnxt/6Cvw8/8CLz/wCNUf8ADNnxt/6Cvw8/8CLz/wCNV9n0UfV6X8of2xjv'
       '+frPjD/hmz42/wDQV+Hn/gRef/GqP+GbPjb/ANBX4ef+BF5/8ar7Poo+r0v5'
       'Q/tjHf8AP1nzl+zd8EvH3gH4pXvi7xdqHhme3m0STTo49LmnZwxnikBIkjUY'
       'wjc59OOtfRtFFaxioqyOCrVnVm5zd2wooopkBRRRQAUUUUAFFFFABRRRQAUU'
       'UUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQB//2Q==',
  ];
  /// Create dummy video bytes (minimal MP4)
  static List<int> _createDummyVideoBytes() {
    // Get a random dummy video from our collection
    final random = Random();
    final videoIndex = random.nextInt(_dummyVideos.length);
    final videoBytes = _dummyVideos[videoIndex];
    
    Logger.debug('🎭 [CAMERA EMULATION] Using dummy video ${videoIndex + 1}/${_dummyVideos.length}');
    return videoBytes;
  }

  /// Collection of different dummy videos for variety
  static const List<List<int>> _dummyVideos = [
    // Video 1: Red theme
    [
      0x00,
          0x00,
          0x00,
          0x20,
          0x66,
          0x74,
          0x79,
          0x70,
          0x69,
          0x73,
          0x6F,
          0x6D,
          0x00,
          0x00,
          0x02,
          0x00,
      0x69,
          0x73,
          0x6F,
          0x6D,
          0x69,
          0x73,
          0x6F,
          0x32,
          0x61,
          0x76,
          0x63,
          0x31,
          0x6D,
          0x70,
          0x34,
          0x31,
      0x00,
          0x00,
          0x00,
          0x08,
          0x6D,
          0x64,
          0x61,
          0x74,
          0x00,
          0x00,
          0x00,
          0x00,
          0xFF,
          0xFF,
          0xFF,
          0xFF,
      0xFF,
          0xFF,
          0xFF,
          0xFF,
          0xFF,
          0xFF,
          0xFF,
          0xFF,
          0xFF,
          0xFF,
          0xFF,
          0xFF,
          0xFF,
          0xFF,
          0xFF,
          0xFF,
    ],
    
    // Video 2: Blue theme
    [
      0x00,
          0x00,
          0x00,
          0x20,
          0x66,
          0x74,
          0x79,
          0x70,
          0x69,
          0x73,
          0x6F,
          0x6D,
          0x00,
          0x00,
          0x02,
          0x00,
      0x69,
          0x73,
          0x6F,
          0x6D,
          0x69,
          0x73,
          0x6F,
          0x32,
          0x61,
          0x76,
          0x63,
          0x31,
          0x6D,
          0x70,
          0x34,
          0x31,
      0x00,
          0x00,
          0x00,
          0x08,
          0x6D,
          0x64,
          0x61,
          0x74,
          0x00,
          0x00,
          0x00,
          0x00,
          0x00,
          0x00,
          0xFF,
          0xFF,
      0x00,
          0x00,
          0xFF,
          0xFF,
          0x00,
          0x00,
          0xFF,
          0xFF,
          0x00,
          0x00,
          0xFF,
          0xFF,
          0x00,
          0x00,
          0xFF,
          0xFF,
    ],
    
    // Video 3: Green theme
    [
      0x00,
          0x00,
          0x00,
          0x20,
          0x66,
          0x74,
          0x79,
          0x70,
          0x69,
          0x73,
          0x6F,
          0x6D,
          0x00,
          0x00,
          0x02,
          0x00,
      0x69,
          0x73,
          0x6F,
          0x6D,
          0x69,
          0x73,
          0x6F,
          0x32,
          0x61,
          0x76,
          0x63,
          0x31,
          0x6D,
          0x70,
          0x34,
          0x31,
      0x00,
          0x00,
          0x00,
          0x08,
          0x6D,
          0x64,
          0x61,
          0x74,
          0x00,
          0x00,
          0x00,
          0x00,
          0x00,
          0xFF,
          0x00,
          0xFF,
      0x00,
          0xFF,
          0x00,
          0xFF,
          0x00,
          0xFF,
          0x00,
          0xFF,
          0x00,
          0xFF,
          0x00,
          0xFF,
          0x00,
          0xFF,
          0x00,
          0xFF,
    ],
    
    // Video 4: Yellow theme
    [
      0x00,
          0x00,
          0x00,
          0x20,
          0x66,
          0x74,
          0x79,
          0x70,
          0x69,
          0x73,
          0x6F,
          0x6D,
          0x00,
          0x00,
          0x02,
          0x00,
      0x69,
          0x73,
          0x6F,
          0x6D,
          0x69,
          0x73,
          0x6F,
          0x32,
          0x61,
          0x76,
          0x63,
          0x31,
          0x6D,
          0x70,
          0x34,
          0x31,
      0x00,
          0x00,
          0x00,
          0x08,
          0x6D,
          0x64,
          0x61,
          0x74,
          0x00,
          0x00,
          0x00,
          0x00,
          0xFF,
          0xFF,
          0x00,
          0xFF,
      0xFF,
          0xFF,
          0x00,
          0xFF,
          0xFF,
          0xFF,
          0x00,
          0xFF,
          0xFF,
          0xFF,
          0x00,
          0xFF,
          0xFF,
          0xFF,
          0x00,
          0xFF,
    ],
    
    // Video 5: Purple theme
    [
      0x00,
          0x00,
          0x00,
          0x20,
          0x66,
          0x74,
          0x79,
          0x70,
          0x69,
          0x73,
          0x6F,
          0x6D,
          0x00,
          0x00,
          0x02,
          0x00,
      0x69,
          0x73,
          0x6F,
          0x6D,
          0x69,
          0x73,
          0x6F,
          0x32,
          0x61,
          0x76,
          0x63,
          0x31,
          0x6D,
          0x70,
          0x34,
          0x31,
      0x00,
          0x00,
          0x00,
          0x08,
          0x6D,
          0x64,
          0x61,
          0x74,
          0x00,
          0x00,
          0x00,
          0x00,
          0xFF,
          0x00,
          0xFF,
          0xFF,
      0xFF,
          0x00,
          0xFF,
          0xFF,
          0xFF,
          0x00,
          0xFF,
          0xFF,
          0xFF,
          0x00,
          0xFF,
          0xFF,
          0xFF,
          0x00,
          0xFF,
          0xFF,
    ],
    
    // Video 6: Orange theme
    [
      0x00,
          0x00,
          0x00,
          0x20,
          0x66,
          0x74,
          0x79,
          0x70,
          0x69,
          0x73,
          0x6F,
          0x6D,
          0x00,
          0x00,
          0x02,
          0x00,
      0x69,
          0x73,
          0x6F,
          0x6D,
          0x69,
          0x73,
          0x6F,
          0x32,
          0x61,
          0x76,
          0x63,
          0x31,
          0x6D,
          0x70,
          0x34,
          0x31,
      0x00,
          0x00,
          0x00,
          0x08,
          0x6D,
          0x64,
          0x61,
          0x74,
          0x00,
          0x00,
          0x00,
          0x00,
          0xFF,
          0x80,
          0x00,
          0xFF,
      0xFF,
          0x80,
          0x00,
          0xFF,
          0xFF,
          0x80,
          0x00,
          0xFF,
          0xFF,
          0x80,
          0x00,
          0xFF,
          0xFF,
          0x80,
          0x00,
          0xFF,
    ],
  ];
  
  /// Get emulated item image (for item capture)
  static Future<XFile?> getEmulatedItemImage() async {
    try {
      Logger.debug('🎭 [CAMERA EMULATION] Providing dummy item image...');
      
      // Create a dummy image file in the app's documents directory
      final Directory appDir = await getApplicationDocumentsDirectory();
      final String itemImagesDir = '${appDir.path}/item_images';
      await Directory(itemImagesDir).create(recursive: true);
      
      // Generate unique filename like the real camera capture
      final String fileName = 
          'item_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final String dummyImagePath = '$itemImagesDir/$fileName';
      
      // Create a simple dummy image using a base64 encoded valid JPEG
      final dummyImageBytes = _createValidDummyItemImage();
      await File(dummyImagePath).writeAsBytes(dummyImageBytes);
      
      Logger.debug(
          '🎭 [CAMERA EMULATION] Created dummy item image: $dummyImagePath',);
      return XFile(dummyImagePath);
    } catch (e) {
      Logger.debug('🎭 [CAMERA EMULATION] Error creating dummy item image: $e');
      return null;
    }
  }

  /// Get emulation status message
  static String getEmulationMessage() =>
      '🎭 Camera emulation active - Using dummy media for testing';
  
  /// Check if emulation is available
  static bool isEmulationAvailable() => true; // Always available for emulators
}
