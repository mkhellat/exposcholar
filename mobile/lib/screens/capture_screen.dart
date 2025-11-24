// UI screen: Capture Screen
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

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/booth.dart';
import '../providers/booth_provider.dart';
import '../providers/item_provider.dart';
import 'booth_detail_screen.dart';
import 'booth_form_screen.dart';
import 'item_form_screen.dart';

/// A screen that allows users to capture photos and videos 
/// of exhibition booths and their items.
class CaptureScreen extends StatefulWidget {
  /// Constructor for the CaptureScreen widget.
  const CaptureScreen({super.key});

  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}


/// A screen that allows users to capture photos and videos of
/// exhibition booths and their items.
///
/// This screen provides two main functions:
/// 1. Capturing booth media (photos and/or videos) and creating 
///    a new booth
/// 2. Adding items to an existing booth by capturing photos
///
/// The screen maintains a [_selectedBooth] state to track which 
/// booth is currently
/// selected for adding items. Users can:
/// - Create a new booth by capturing media
/// - Select a booth to add items to
/// - View details of the selected booth
/// - Clear the selected booth
class _CaptureScreenState extends State<CaptureScreen> {
  Booth? _selectedBooth;

  @override
  // ignore: prefer_expression_function_bodies
  Widget build(final BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    // Header
                    const Text(
                      'Capture Expo Items',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Start by capturing a booth, then add items to it',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 48),

                    // Booth capture section
                    _buildCaptureSection(
                      title: 'Capture New Booth',
                      subtitle: 'Take a photo of an exhibition booth or stand',
                      icon: Icons.storefront,
                      color: Colors.blue,
                      onTap: () => _captureBooth(context),
                    ),

                    const SizedBox(height: 24),

                    // Item capture section
                    _buildCaptureSection(
                      title: 'Add Items to Booth',
                      subtitle: 'Capture products or items from a booth',
                      icon: Icons.inventory_2,
                      color: Colors.green,
                      onTap: _selectedBooth != null
                          ? () => _captureItem(context, _selectedBooth!)
                          : null,
                      isEnabled: _selectedBooth != null,
                    ),

                    const SizedBox(height: 32),

                    // Booth selector
                    if (_selectedBooth != null) ...[
                      const Divider(),
                      const SizedBox(height: 16),
                      Text(
                        'Selected Booth:',
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: SizedBox(
                                width: 40,
                                height: 40,
                                child: _selectedBooth!.imagePaths.isNotEmpty
                                    ? Image.file(
                                        File(_selectedBooth!.primaryImagePath),
                                        fit: BoxFit.cover,
                                      )
                                    : Container(
                                        color: Colors.grey[300],
                                        child: const Icon(
                                          Icons.image,
                                          size: 20,
                                          color: Colors.grey,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _selectedBooth!.title ?? 'Untitled Booth',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                setState(() {
                                  _selectedBooth = null;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (_selectedBooth != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            _viewBoothDetails(context, _selectedBooth!),
                        icon: const Icon(Icons.visibility),
                        label: const Text('View Booth'),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _captureItem(context, _selectedBooth!),
                        icon: const Icon(Icons.add),
                        label: const Text('Add Item'),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCaptureSection({
    required final String title,
    required final String subtitle,
    required final IconData icon,
    required final Color color,
    required final VoidCallback? onTap,
    final bool isEnabled = true,
    // ignore: prefer_expression_function_bodies
  }) {
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isEnabled ? onTap : null,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isEnabled 
                  ? color.withValues(alpha: 0.1) 
                  : Colors.grey[100],
              border: Border.all(
                color: isEnabled 
                    ? color.withValues(alpha: 0.3) 
                    : Colors.grey[300]!,
                width: 2,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isEnabled ? color : Colors.grey[400],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isEnabled ? color : Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 14,
                          color: isEnabled
                              ? Colors.grey[700]
                              : Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  color: isEnabled ? color : Colors.grey[400],
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _captureBooth(final BuildContext context) async {
    final boothProvider = context.read<BoothProvider>();

    // Show options for media capture
    final mediaType = await _showMediaTypeDialog();
    if (mediaType == null) return;

    List<String> imagePaths = [];
    List<String> videoPaths = [];

    if (mediaType == 'images') {
      imagePaths = await boothProvider.captureMultipleImages();
    } else if (mediaType == 'videos') {
      videoPaths = await boothProvider.captureMultipleVideos();
    } else if (mediaType == 'both') {
      imagePaths = await boothProvider.captureMultipleImages();
      videoPaths = await boothProvider.captureMultipleVideos();
    }

    if ((imagePaths.isNotEmpty || videoPaths.isNotEmpty) && mounted) {
      final result = await Navigator.push(
        // ignore: use_build_context_synchronously
        context,
        MaterialPageRoute(
          builder: (final BuildContext context) =>
              BoothFormScreen(imagePaths: imagePaths, videoPaths: videoPaths),
        ),
      );

      if (result == true) {
        // Booth created successfully, select it
        final booths = boothProvider.booths;
        if (booths.isNotEmpty) {
          setState(() {
            _selectedBooth = booths.first;
          });
        }
      }
    }
  }

  // ignore: prefer_expression_function_bodies
  Future<String?> _showMediaTypeDialog() async {
    return showDialog<String>(
      context: context,
      // ignore: prefer_expression_function_bodies
      builder: (final BuildContext context) {
        return AlertDialog(
          title: const Text('Select Media Type'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Capture Image'),
                subtitle: const Text('Take photo with camera'),
                onTap: () => Navigator.pop(context, 'images'),
              ),
              ListTile(
                leading: const Icon(Icons.videocam),
                title: const Text('Record Video'),
                subtitle: const Text('Record video with camera'),
                onTap: () => Navigator.pop(context, 'videos'),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Both Image & Video'),
                subtitle: const Text('Capture both photo and video'),
                onTap: () => Navigator.pop(context, 'both'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _captureItem(
    final BuildContext context,
    final Booth booth,
  ) async {
    final itemProvider = context.read<ItemProvider>();
    final imagePaths = await itemProvider.captureMultipleImages();

    if (imagePaths.isNotEmpty && mounted) {
      await Navigator.push(
        // ignore: use_build_context_synchronously
        context,
        MaterialPageRoute(
          builder: (final BuildContext context) => ItemFormScreen(
            boothLocalId: booth.localId!,
            imagePaths: imagePaths,
          ),
        ),
      );
    }
  }

  void _viewBoothDetails(final BuildContext context, final Booth booth) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (final BuildContext context) => 
                  BoothDetailScreen(booth: booth),
      ),
    );
  }
}
