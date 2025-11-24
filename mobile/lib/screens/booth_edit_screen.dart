// UI screen: Booth Edit Screen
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

import '../constants/countries.dart';
import '../models/booth.dart';
import '../providers/booth_provider.dart';
import '../utils/camera_emulation.dart';
import '../utils/device_utils.dart';
import '../utils/logger.dart';
import '../utils/video_info_helper.dart';
import '../utils/video_thumbnail_helper.dart';
import '../widgets/video_compression_dialog.dart';

/// A screen for editing existing booth information and media.
///
/// This screen allows users to:
/// - Edit booth details (title, notes, location, event info, contact info)
/// - Add new photos and videos to the booth
/// - Remove existing photos and videos
/// - Update all booth metadata
///
/// The screen maintains the original booth data while tracking changes
/// for proper synchronization with the backend.
class BoothEditScreen extends StatefulWidget {
  /// Creates a new [BoothEditScreen] for editing the given [booth].
  const BoothEditScreen({super.key, required this.booth});

  /// The booth to be edited.
  final Booth booth;

  @override
  State<BoothEditScreen> createState() => _BoothEditScreenState();
}

class _BoothEditScreenState extends State<BoothEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late final TextEditingController _addressController;
  late final TextEditingController _cityController;
  late final TextEditingController _stateController;
  late final TextEditingController _postalCodeController;
  String? _selectedCountry;
  late final TextEditingController _boothNumberController;
  late final TextEditingController _hallController;
  late final TextEditingController _eventNameController;
  late final TextEditingController _websiteController;
  late final TextEditingController _phoneController;

  // Contact Information Controllers
  late final TextEditingController _contactFirstNameController;
  late final TextEditingController _contactLastNameController;
  late final TextEditingController _contactEmailController;
  late final TextEditingController _contactPhoneNumberController;
  late final TextEditingController _contactJobPositionController;
  late final TextEditingController _contactAdditionalNotesController;

  DateTime? _selectedDate;
  bool _isLoading = false;
  bool _isPrimaryContact = false;

  // Additional media paths that can be added during editing
  final List<String> _additionalImagePaths = [];
  final List<String> _additionalVideoPaths = [];
  // Track which videos have been compressed to prevent re-compression
  final Set<String> _compressedVideoPaths = {};
  // Cache video info to avoid repeated FFprobe calls
  final Map<String, VideoInfo?> _videoInfoCache = {};
  // Cache video thumbnail paths
  final Map<String, String?> _videoThumbnailCache = {};

  // Track deleted original images/videos for sync purposes
  final List<String> _deletedOriginalImagePaths = [];
  final List<String> _deletedOriginalVideoPaths = [];

  int _currentMediaIndex = 0;

  @override
  void initState() {
    super.initState();
    // Initialize controllers with existing booth data
    _titleController = TextEditingController(text: widget.booth.title);
    _notesController = TextEditingController(text: widget.booth.notes);
    _addressController = TextEditingController(text: widget.booth.address);
    _cityController = TextEditingController(text: widget.booth.city);
    _stateController = TextEditingController(text: widget.booth.state);
    _postalCodeController = TextEditingController(
      text: widget.booth.postalCode,
    );
    _boothNumberController = TextEditingController(
      text: widget.booth.boothNumber,
    );
    _hallController = TextEditingController(text: widget.booth.hall);
    _eventNameController = TextEditingController(text: widget.booth.eventName);
    _websiteController = TextEditingController(text: widget.booth.website);
    _phoneController = TextEditingController(text: widget.booth.phone);

    // Initialize contact controllers with existing booth data
    _contactFirstNameController = TextEditingController(
      text: widget.booth.contactFirstName,
    );
    _contactLastNameController = TextEditingController(
      text: widget.booth.contactLastName,
    );
    _contactEmailController = TextEditingController(
      text: widget.booth.contactEmail,
    );
    _contactPhoneNumberController = TextEditingController(
      text: widget.booth.contactPhoneNumber,
    );
    _contactJobPositionController = TextEditingController(
      text: widget.booth.contactJobPosition,
    );
    _contactAdditionalNotesController = TextEditingController(
      text: widget.booth.contactAdditionalNotes,
    );

    _selectedDate = widget.booth.eventDate;
    _isPrimaryContact = widget.booth.isPrimaryContact;
    
    // Set selected country from booth data
    _selectedCountry = widget.booth.country;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _postalCodeController.dispose();
    _boothNumberController.dispose();
    _hallController.dispose();
    _eventNameController.dispose();
    _websiteController.dispose();
    _phoneController.dispose();

    // Contact Information Controllers
    _contactFirstNameController.dispose();
    _contactLastNameController.dispose();
    _contactEmailController.dispose();
    _contactPhoneNumberController.dispose();
    _contactJobPositionController.dispose();
    _contactAdditionalNotesController.dispose();

    super.dispose();
  }

  @override
  Widget build(final BuildContext context) => Scaffold(
      appBar: AppBar(
        title: const Text('Edit Booth'),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _updateBooth,
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Update'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Booth media preview
              _buildMediaPreview(),

              // Media capture buttons - prominently displayed
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
                ),
                child: Column(children: [_buildMediaCaptureButtons()]),
              ),

              const SizedBox(height: 24),

              // Basic Information
              _buildSectionHeader('Basic Information'),
              _buildTextField(
                controller: _titleController,
                label: 'Booth Title',
                hint: 'Enter booth name or title',
              ),
              _buildTextField(
                controller: _notesController,
                label: 'Notes',
                hint: 'Add any notes about this booth',
                maxLines: 3,
              ),

              const SizedBox(height: 16),

              // Location Information
              _buildSectionHeader('Location'),
              _buildTextField(
                controller: _addressController,
                label: 'Address',
                hint: 'Street address',
              ),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      controller: _cityController,
                      label: 'City',
                      hint: 'City',
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildTextField(
                      controller: _stateController,
                      label: 'State/Province',
                      hint: 'State',
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      controller: _postalCodeController,
                      label: 'Postal Code',
                      hint: 'ZIP/Postal code',
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildCountryDropdown(),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Event Information
              _buildSectionHeader('Event Details'),
              _buildTextField(
                controller: _boothNumberController,
                label: 'Booth Number',
                hint: 'Booth/stand number',
              ),
              _buildTextField(
                controller: _hallController,
                label: 'Hall',
                hint: 'Hall or section',
              ),
              _buildTextField(
                controller: _eventNameController,
                label: 'Event Name',
                hint: 'Exhibition or event name',
              ),

              // Date picker
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Event Date'),
                subtitle: Text(
                  _selectedDate != null
                      ? '${_selectedDate!.day}/'
                          '${_selectedDate!.month}/'
                          '${_selectedDate!.year}'
                      : 'Select date',
                ),
                trailing: const Icon(Icons.calendar_today),
                onTap: _selectDate,
              ),

              const SizedBox(height: 16),

              // Contact Information (matching Django Add New Contact page)
              _buildSectionHeader('Contact Information'),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      controller: _contactFirstNameController,
                      label: 'First Name',
                      hint: 'Contact first name',
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildTextField(
                      controller: _contactLastNameController,
                      label: 'Last Name',
                      hint: 'Contact last name',
                    ),
                  ),
                ],
              ),
              _buildTextField(
                controller: _contactEmailController,
                label: 'Email Address',
                hint: 'contact@example.com',
                keyboardType: TextInputType.emailAddress,
              ),
              _buildTextField(
                controller: _contactPhoneNumberController,
                label: 'Phone Number (Optional)',
                hint: 'Contact phone number',
                keyboardType: TextInputType.phone,
                required: false,
              ),
              _buildTextField(
                controller: _contactJobPositionController,
                label: 'Job Position (Optional)',
                hint: 'Job title or position',
                required: false,
              ),

              // Primary Contact Checkbox
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Primary Contact'),
                subtitle: const Text('Mark as the main contact for this booth'),
                value: _isPrimaryContact,
                onChanged: (final bool? value) {
                  setState(() {
                    _isPrimaryContact = value ?? false;
                  });
                },
              ),

              _buildTextField(
                controller: _contactAdditionalNotesController,
                label: 'Additional Notes (Optional)',
                hint: 'Any additional notes about the contact',
                maxLines: 3,
                required: false,
              ),

              const SizedBox(height: 16),

              // Company/Booth Information
              _buildSectionHeader('Company Information'),
              _buildTextField(
                controller: _websiteController,
                label: 'Website',
                hint: 'https://example.com',
                keyboardType: TextInputType.url,
              ),
              _buildTextField(
                controller: _phoneController,
                label: 'Company Phone',
                hint: 'Company phone number',
                keyboardType: TextInputType.phone,
              ),
            ],
          ),
        ),
      ),
    );

  Widget _buildSectionHeader(final String title) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.blue,
        ),
      ),
    );

  Widget _buildTextField({
    required final TextEditingController controller,
    required final String label,
    required final String hint,
    final int maxLines = 1,
    final TextInputType? keyboardType,
    final bool required = true,
  }) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          filled: true,
          fillColor: Colors.grey[50],
        ),
        maxLines: maxLines,
        keyboardType: keyboardType,
      ),
    );
  
  Widget _buildCountryDropdown() => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
        // Using value instead of initialValue because this field needs to
        // reflect programmatic updates to _selectedCountry
        // ignore: deprecated_member_use
        value: _selectedCountry,
        decoration: InputDecoration(
          labelText: 'Country',
          hintText: 'Select a country',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          filled: true,
          fillColor: Colors.grey[50],
        ),
        isExpanded: true,
        items: kCountries.map((final country) => DropdownMenuItem<String>(
            value: country,
            child: Text(country),
          ),).toList(),
        onChanged: (final String? newValue) {
          setState(() {
            _selectedCountry = newValue;
          });
        },
      ),
    );

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _updateBooth() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final boothProvider = context.read<BoothProvider>();

      // Debug logging
      Logger.debug(
        '🏢 [EDIT DEBUG] Original booth serverId: ${widget.booth.serverId}',
      );
      Logger.debug(
          '🏢 [EDIT DEBUG] Original booth localId: ${widget.booth.localId}',);

      // Filter out deleted original images/videos
      final remainingOriginalImages = widget.booth.imagePaths
          .where((final path) => !_deletedOriginalImagePaths.contains(path))
          .toList();
      final remainingOriginalVideos = widget.booth.videoPaths
          .where((final path) => !_deletedOriginalVideoPaths.contains(path))
          .toList();

      // Create updated booth object - only update fields that have values
      final updatedBooth = widget.booth.copyWith(
        title: _titleController.text.trim(),
        notes: _notesController.text.trim(),
        address: _addressController.text.trim(),
        city: _cityController.text.trim(),
        state: _stateController.text.trim(),
        postalCode: _postalCodeController.text.trim(),
        country: _selectedCountry,
        boothNumber: _boothNumberController.text.trim(),
        hall: _hallController.text.trim(),
        eventName: _eventNameController.text.trim(),
        eventDate: _selectedDate,
        website: _websiteController.text.trim(),
        phone: _phoneController.text.trim(),

        // Contact Information
        contactFirstName: _contactFirstNameController.text.trim(),
        contactLastName: _contactLastNameController.text.trim(),
        contactEmail: _contactEmailController.text.trim(),
        contactPhoneNumber: _contactPhoneNumberController.text.trim(),
        contactJobPosition: _contactJobPositionController.text.trim(),
        isPrimaryContact: _isPrimaryContact,
        contactAdditionalNotes: _contactAdditionalNotesController.text.trim(),

        imagePaths: [...remainingOriginalImages, ..._additionalImagePaths],
        videoPaths: [...remainingOriginalVideos, ..._additionalVideoPaths],
      );

      // Debug logging after copyWith
      Logger.debug(
          '🏢 [EDIT DEBUG] Updated booth serverId: ${updatedBooth.serverId}',);
      Logger.debug(
          '🏢 [EDIT DEBUG] Updated booth localId: ${updatedBooth.localId}',);
      Logger.debug(
          '🏢 [EDIT DEBUG] Original image paths: ${widget.booth.imagePaths}',);
      Logger.debug(
          '🏢 [EDIT DEBUG] Additional image paths: $_additionalImagePaths',);
      Logger.debug(
        '🏢 [EDIT DEBUG] Final image paths being sent: '
        '${updatedBooth.imagePaths}',
      );

      final success = await boothProvider.updateBooth(
        localId: widget.booth.localId!,
        title: updatedBooth.title,
        notes: updatedBooth.notes,
        address: updatedBooth.address,
        city: updatedBooth.city,
        state: updatedBooth.state,
        postalCode: updatedBooth.postalCode,
        country: updatedBooth.country,
        boothNumber: updatedBooth.boothNumber,
        hall: updatedBooth.hall,
        eventName: updatedBooth.eventName,
        eventDate: updatedBooth.eventDate,
        website: updatedBooth.website,
        phone: updatedBooth.phone,

        // Contact Information
        contactFirstName: updatedBooth.contactFirstName,
        contactLastName: updatedBooth.contactLastName,
        contactEmail: updatedBooth.contactEmail,
        contactPhoneNumber: updatedBooth.contactPhoneNumber,
        contactJobPosition: updatedBooth.contactJobPosition,
        isPrimaryContact: updatedBooth.isPrimaryContact,
        contactAdditionalNotes: updatedBooth.contactAdditionalNotes,

        imagePaths: updatedBooth.imagePaths,
        videoPaths: updatedBooth.videoPaths,

        // Pass only new images/videos for sync
        newImagePaths: _additionalImagePaths,
        newVideoPaths: _additionalVideoPaths,

        // Pass deleted images/videos for sync
        deletedImagePaths: _deletedOriginalImagePaths,
        deletedVideoPaths: _deletedOriginalVideoPaths,
      );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booth updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true); // Return true to indicate update
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update booth'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update booth: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildMediaPreview() {
    // Filter out deleted original images/videos
    final remainingOriginalImages = widget.booth.imagePaths
        .where((final path) => !_deletedOriginalImagePaths.contains(path))
        .toList();
    final remainingOriginalVideos = widget.booth.videoPaths
        .where((final path) => !_deletedOriginalVideoPaths.contains(path))
        .toList();

    final allImages = [...remainingOriginalImages, ..._additionalImagePaths];
    final allVideos = [...remainingOriginalVideos, ..._additionalVideoPaths];

    if (allImages.isEmpty && allVideos.isEmpty) {
      return Container(
        width: double.infinity,
        height: 200,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: const Center(
          child: Icon(Icons.image, size: 50, color: Colors.grey),
        ),
      );
    }

    final totalMediaCount = allImages.length + allVideos.length;

    return Column(
      children: [
        Container(
          width: double.infinity,
          height: 200,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: PageView.builder(
              controller: PageController(viewportFraction: 1),
              physics: const BouncingScrollPhysics(),
              itemCount: totalMediaCount,
              onPageChanged: (final index) {
                setState(() {
                  _currentMediaIndex = index;
                });
              },
              itemBuilder: (final context, final index) {
                if (index < allImages.length) {
                  // Display image
                  final isOriginalImage =
                      index < remainingOriginalImages.length;
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.file(File(allImages[index]), fit: BoxFit.cover),
                      // Show delete button for all images
                      Positioned(
                        top: 8,
                        right: 8,
                        child: GestureDetector(
                          onTap: () => _removeImage(index, isOriginalImage),
                          child: Container(
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            padding: const EdgeInsets.all(4),
                            child: const Icon(
                              Icons.close,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                } else {
                  // Display video thumbnail
                  final videoIndex = index - allImages.length;
                  final isOriginalVideo =
                      videoIndex < remainingOriginalVideos.length;
                  final videoPath = isOriginalVideo
                      ? remainingOriginalVideos[videoIndex]
                      : _additionalVideoPaths[videoIndex -
                          remainingOriginalVideos.length];
                  final isCompressed =
                      _compressedVideoPaths.contains(videoPath);
                  
                  // Load video info if not cached
                  if (!_videoInfoCache.containsKey(videoPath)) {
                    VideoInfoHelper.getVideoInfo(videoPath).then((final info) {
                      if (mounted) {
                        setState(() {
                          _videoInfoCache[videoPath] = info;
                        });
                      }
                    });
                  }
                  
                  final videoInfo = _videoInfoCache[videoPath];
                  
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      // Video thumbnail or placeholder
                      _buildVideoThumbnail(videoPath),
                      const Center(
                        child: Icon(
                          Icons.play_circle_filled,
                          size: 60,
                          color: Colors.white,
                        ),
                      ),
                      // Video information overlay (bottom)
                      if (videoInfo != null)
                        Positioned(
                          bottom: 50,
                          left: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Size: ${videoInfo.formattedSize}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                  ),
                                ),
                                if (videoInfo.formattedDuration != 'Unknown')
                                  Text(
                                    'Duration: ${videoInfo.formattedDuration}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                    ),
                                  ),
                                if (videoInfo.resolution != null)
                                  Text(
                                    'Resolution: ${videoInfo.resolution}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                    ),
                                  ),
                                if (videoInfo.formattedBitrate != 'Unknown')
                                  Text(
                                    'Bitrate: ${videoInfo.formattedBitrate}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      // Show action buttons for videos
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Compress button (disabled if already compressed)
                            GestureDetector(
                              onTap: isCompressed
                                  ? null
                                  : () {
                                      _compressVideo(
                                        videoPath,
                                        isOriginalVideo,
                                        videoIndex,
                                      );
                                    },
                              child: Container(
                                decoration: BoxDecoration(
                                  color: isCompressed
                                      ? Colors.grey
                                      : Colors.blue,
                                  shape: BoxShape.circle,
                                ),
                                padding: const EdgeInsets.all(4),
                                child: const Icon(
                                  Icons.compress,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Delete button
                            GestureDetector(
                              onTap: () =>
                                  _removeVideo(videoIndex, isOriginalVideo),
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                                padding: const EdgeInsets.all(4),
                                child: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // "Compressed" badge
                      if (isCompressed)
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'Compressed',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                }
              },
            ),
          ),
        ),
        // Page indicators
        if (totalMediaCount > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(totalMediaCount, (final index) =>
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  height: 8,
                  width: _currentMediaIndex == index ? 24 : 8,
                  decoration: BoxDecoration(
                    color: _currentMediaIndex == index
                        ? Colors.blue
                        : Colors.grey.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ignore: prefer_expression_function_bodies
  Widget _buildMediaCaptureButtons() {
    return FutureBuilder<bool>(
      future: DeviceUtils.isCameraAvailable(),
      builder: (final context, final snapshot) {
        final isCameraAvailable = snapshot.data ?? false;
        
        if (!isCameraAvailable) {
          return FutureBuilder<bool>(
            future: CameraEmulation.shouldUseEmulation(),
            builder: (final context, final emulationSnapshot) {
              final useEmulation = emulationSnapshot.data ?? false;
              
              if (useEmulation) {
                return Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        border: Border.all(color: Colors.blue.shade200),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        '🎭 Camera emulation active - '
                        'Using dummy media for testing',
                        style: TextStyle(
                          color: Colors.blue,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _capturePhotoFromCamera,
                            icon: const Icon(Icons.camera_alt),
                            label: const Text('Take Photo (Emulated)'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _captureVideoFromCamera,
                            icon: const Icon(Icons.videocam),
                            label: const Text('Record Video (Emulated)'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              } else {
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    border: Border.all(color: Colors.orange.shade200),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Camera not available on emulators. '
                    'Use a physical device for camera testing.',
                    style: TextStyle(
                      color: Colors.orange,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                );
              }
            },
          );
        }
        
        return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _capturePhotoFromCamera,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Take Photo'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _captureVideoFromCamera,
                    icon: const Icon(Icons.videocam),
                    label: const Text('Record Video'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  // Camera capture methods
  Future<void> _capturePhotoFromCamera() async {
    final boothProvider = context.read<BoothProvider>();
    final imagePath = await boothProvider.captureBoothImage();
    if (imagePath != null) {
      setState(() {
        _additionalImagePaths.add(imagePath);
      });
    }
  }

  Future<void> _captureVideoFromCamera() async {
    final boothProvider = context.read<BoothProvider>();

    // Show loading indicator
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Opening camera for video recording...'),
          duration: Duration(seconds: 3),
        ),
      );
    }

    // Direct camera video capture
    final videoPath = await boothProvider.captureBoothVideo();

    Logger.debug('🎬 [COMPRESSION] Video captured, path: $videoPath');

    if (videoPath != null) {
      Logger.debug('🎬 [COMPRESSION] Video path is not null, showing dialog');
      // Ask user if they want to compress the video
      if (mounted) {
        Logger.debug(
          '🎬 [COMPRESSION] Context is mounted, showing compress dialog',
        );
        final shouldCompress = await showDialog<bool>(
          context: context,
          builder: (final dialogContext) => AlertDialog(
            title: const Text('Compress Video?'),
            content: const Text(
              'This video is quite large. Would you like to compress it to '
              'reduce file size? Compression typically reduces size by 90% '
              'while maintaining good quality.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Skip'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Compress'),
              ),
            ],
          ),
        );

        Logger.debug(
          '🎬 [COMPRESSION] User choice: $shouldCompress (mounted: $mounted)',
        );

        if ((shouldCompress ?? false) && mounted) {
          Logger.debug('🎬 [COMPRESSION] Showing compression dialog');
          // Show compression dialog
          await showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (final dialogContext) => VideoCompressionDialog(
              videoPath: videoPath,
              onComplete: (final result) {
                if (mounted) {
                  Navigator.of(dialogContext).pop();
                  if (result.success) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Video compressed successfully! '
                          'Reduced from ${_formatBytes(result.originalSize!)} '
                          'to ${_formatBytes(result.compressedSize!)}',
                        ),
                        backgroundColor: Colors.green,
                        duration: const Duration(seconds: 3),
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Compression failed: '
                          '${result.errorMessage ?? "Unknown error"}',
                        ),
                        backgroundColor: Colors.orange,
                        duration: const Duration(seconds: 4),
                      ),
                    );
                  }
                }
              },
            ),
          );
        }
      }

      setState(() {
        _additionalVideoPaths.add(videoPath);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Video recorded and saved successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Video recording failed or was cancelled.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }


  // Legacy methods (keeping for compatibility)

  void _removeImage(final int index, final bool isOriginalImage) {
    if (isOriginalImage) {
      // Remove from original images by adding to deleted list
      final remainingOriginalImages = widget.booth.imagePaths
          .where((final path) => !_deletedOriginalImagePaths.contains(path))
          .toList();
      if (index < remainingOriginalImages.length) {
        final imagePath = remainingOriginalImages[index];
        setState(() {
          _deletedOriginalImagePaths.add(imagePath);
        });
      }
    } else {
      // Remove from additional images
      final additionalIndex =
          index -
          widget.booth.imagePaths
              .where((final path) => !_deletedOriginalImagePaths.contains(path))
              .length;
      if (additionalIndex >= 0 &&
          additionalIndex < _additionalImagePaths.length) {
        setState(() {
          _additionalImagePaths.removeAt(additionalIndex);
        });
      }
    }
  }

  void _removeVideo(final int index, final bool isOriginalVideo) {
    if (isOriginalVideo) {
      // Remove from original videos by adding to deleted list
      final remainingOriginalVideos = widget.booth.videoPaths
          .where((final path) => !_deletedOriginalVideoPaths.contains(path))
          .toList();
      if (index < remainingOriginalVideos.length) {
        final videoPath = remainingOriginalVideos[index];
        setState(() {
          _deletedOriginalVideoPaths.add(videoPath);
        });
      }
    } else {
      // Remove from additional videos
      final additionalIndex =
          index -
          widget.booth.videoPaths
              .where((final path) => !_deletedOriginalVideoPaths.contains(path))
              .length;
      if (additionalIndex >= 0 &&
          additionalIndex < _additionalVideoPaths.length) {
        setState(() {
          _additionalVideoPaths.removeAt(additionalIndex);
        });
      }
    }
  }

  Future<void> _compressVideo(
    final String videoPath,
    final bool isOriginalVideo,
    final int videoIndex,
  ) async {
    Logger.debug('🎬 [COMPRESS BUTTON] Compressing video: $videoPath');
    
    if (!mounted) return;

    // Show compression dialog
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (final dialogContext) => VideoCompressionDialog(
        videoPath: videoPath,
        onComplete: (final result) {
          if (mounted) {
            Navigator.of(dialogContext).pop();
            if (result.success) {
                  // Update the video path in the list
              final compressedPath = result.compressedPath;
              if (compressedPath != null) {
                setState(() {
                  if (isOriginalVideo) {
                    // Replace original video path
                    final remainingOriginalVideos = widget.booth.videoPaths
                        .where(
                          (final path) =>
                              !_deletedOriginalVideoPaths.contains(path),
                        )
                        .toList();
                    final oldPath = remainingOriginalVideos[videoIndex];
                    // Mark old path as compressed
                    _compressedVideoPaths.add(oldPath);
                    // Add old path to deleted list
                    _deletedOriginalVideoPaths.add(oldPath);
                    // Add new compressed path to additional videos
                    _additionalVideoPaths.add(compressedPath);
                    // Mark new compressed path
                    _compressedVideoPaths.add(compressedPath);
                    // Clear old video info cache
                    _videoInfoCache.remove(oldPath);
                    // Load new video info
                    VideoInfoHelper.getVideoInfo(
                      compressedPath,
                    ).then((final info) {
                      if (mounted) {
                        setState(() {
                          _videoInfoCache[compressedPath] = info;
                        });
                      }
                    });
                  } else {
                    // Replace additional video path
                    final remainingOriginalVideos = widget.booth.videoPaths
                        .where(
                          (final path) =>
                              !_deletedOriginalVideoPaths.contains(path),
                        )
                        .toList();
                    final additionalIndex =
                        videoIndex - remainingOriginalVideos.length;
                    if (additionalIndex >= 0 &&
                        additionalIndex < _additionalVideoPaths.length) {
                      final oldPath = _additionalVideoPaths[additionalIndex];
                      // Mark old path as compressed
                      _compressedVideoPaths.add(oldPath);
                      _additionalVideoPaths[additionalIndex] = compressedPath;
                      // Mark new compressed path
                      _compressedVideoPaths.add(compressedPath);
                      // Clear old video info cache
                      _videoInfoCache.remove(oldPath);
                      // Load new video info
                      VideoInfoHelper.getVideoInfo(
                        compressedPath,
                      ).then((final info) {
                        if (mounted) {
                          setState(() {
                            _videoInfoCache[compressedPath] = info;
                          });
                        }
                      });
                    }
                  }
                });
                
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Video compressed successfully! '
                      'Reduced from ${_formatBytes(result.originalSize!)} '
                      'to ${_formatBytes(result.compressedSize!)}',
                    ),
                    backgroundColor: Colors.green,
                    duration: const Duration(seconds: 3),
                  ),
                );
              }
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Compression failed: '
                    '${result.errorMessage ?? "Unknown error"}',
                  ),
                  backgroundColor: Colors.orange,
                  duration: const Duration(seconds: 4),
                ),
              );
            }
          }
        },
      ),
    );
  }

  /// Build video thumbnail widget
  Widget _buildVideoThumbnail(final String videoPath) {
    // Check cache first
    if (_videoThumbnailCache.containsKey(videoPath)) {
      final cachedThumbnailPath = _videoThumbnailCache[videoPath];
      if (cachedThumbnailPath != null) {
        final thumbnailFile = File(cachedThumbnailPath);
        if (thumbnailFile.existsSync()) {
          return Image.file(
            thumbnailFile,
            fit: BoxFit.cover,
            errorBuilder: (final context, final error, final stackTrace) =>
                _buildVideoPlaceholder(),
          );
        }
      }
    }

    // Load thumbnail asynchronously
    if (!_videoThumbnailCache.containsKey(videoPath)) {
      _videoThumbnailCache[videoPath] = null; // Mark as loading
      VideoThumbnailHelper.generateThumbnail(videoPath).then(
        (final thumbnailPath) {
        if (mounted) {
          setState(() {
            _videoThumbnailCache[videoPath] = thumbnailPath;
          });
        }
      });
    }

    // Show placeholder while loading
    return _buildVideoPlaceholder();
  }

  /// Placeholder widget for videos
  // ignore: prefer_expression_function_bodies
  Widget _buildVideoPlaceholder() {
    return const ColoredBox(
      color: Colors.black87,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.videocam,
              size: 40,
              color: Colors.white70,
            ),
            SizedBox(height: 8),
            Text(
              'Video',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatBytes(final int bytes) {
    if (bytes < 1024) {
      return '${bytes}B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)}KB';
    } else {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)}MB';
    }
  }
}
