// UI screen: Booth Form Screen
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
import '../providers/booth_provider.dart';
import '../utils/camera_emulation.dart';
import '../utils/device_utils.dart';
import '../utils/logger.dart';

/// A screen for creating new booths with comprehensive information and media.
///
/// This screen provides a detailed form for creating booths including:
/// - Basic booth information (title, notes)
/// - Location details (address, city, state, etc.)
/// - Event information (booth number, hall, event name, date)
/// - Contact information (name, email, phone, position)
/// - Company information (website, phone)
/// - Media capture and management (photos, videos)
class BoothFormScreen extends StatefulWidget {
  /// Creates a new [BoothFormScreen].
  const BoothFormScreen({
    super.key,
    required this.imagePaths,
    required this.videoPaths,
  });

  /// List of initial image paths for the booth.
  final List<String> imagePaths;
  
  /// List of initial video paths for the booth.
  final List<String> videoPaths;

  @override
  State<BoothFormScreen> createState() => _BoothFormScreenState();
}

class _BoothFormScreenState extends State<BoothFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _postalCodeController = TextEditingController();
  String? _selectedCountry;
  final _boothNumberController = TextEditingController();
  final _hallController = TextEditingController();
  final _eventNameController = TextEditingController();
  final _websiteController = TextEditingController();
  final _phoneController = TextEditingController();

  // Contact Information Controllers
  final _contactFirstNameController = TextEditingController();
  final _contactLastNameController = TextEditingController();
  final _contactEmailController = TextEditingController();
  final _contactPhoneNumberController = TextEditingController();
  final _contactJobPositionController = TextEditingController();
  final _contactAdditionalNotesController = TextEditingController();

  DateTime? _selectedDate;
  bool _isLoading = false;
  bool _isPrimaryContact = false;

  // Additional media paths that can be added during form editing
  final List<String> _additionalImagePaths = [];
  final List<String> _additionalVideoPaths = [];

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

  Widget _buildMediaPreview() {
    final totalImages = widget.imagePaths.length + _additionalImagePaths.length;
    final totalVideos = widget.videoPaths.length + _additionalVideoPaths.length;

    if (totalImages == 0 && totalVideos == 0) {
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

    final allImages = [...widget.imagePaths, ..._additionalImagePaths];
    final allVideos = [...widget.videoPaths, ..._additionalVideoPaths];

    return Container(
      width: double.infinity,
      height: 200,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: PageView.builder(
          itemCount: allImages.length + allVideos.length,
          itemBuilder: (final context, final index) {
            if (index < allImages.length) {
              // Display image
              return Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(File(allImages[index]), fit: BoxFit.cover),
                  if (index >=
                      widget
                          .imagePaths
                          .length) // Show delete button for additional images
                    Positioned(
                      top: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: () => _removeAdditionalImage(
                          index - widget.imagePaths.length,
                        ),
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
              return Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(
                    color: Colors.black87,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.videocam, size: 40, color: Colors.white70),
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
                  ),
                  const Center(
                    child: Icon(
                      Icons.play_circle_filled,
                      size: 60,
                      color: Colors.white,
                    ),
                  ),
                  if (videoIndex >=
                      widget
                          .videoPaths
                          .length) // Show delete button for additional videos
                    Positioned(
                      top: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: () => _removeAdditionalVideo(
                          videoIndex - widget.videoPaths.length,
                        ),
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
            }
          },
        ),
      ),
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
                    const Text(
                      '🎭 Camera Emulation Active',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        border: Border.all(color: Colors.blue.shade200),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Camera emulation is active.\nDummy images/videos will be used for testing.',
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
                return Column(
                  children: [
                    const Text(
                      '📸 Camera Not Available',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        border: Border.all(color: Colors.orange.shade200),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Camera is not available on emulators.\n'
                        'Use a physical device for camera testing.',
                        style: TextStyle(
                          color: Colors.orange,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                );
              }
            },
          );
        }
        
        return Column(
          children: [
            // Camera capture buttons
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
    Logger.debug('📸 [UI DEBUG] _capturePhotoFromCamera() called');
    final boothProvider = context.read<BoothProvider>();
    Logger.debug('📸 [UI DEBUG] Calling boothProvider.captureBoothImage()...');
    final imagePath = await boothProvider.captureBoothImage();
    Logger.debug(
      '📸 [UI DEBUG] Camera result: '
      '${imagePath != null ? 'Success - $imagePath' : 'Failed - no image'}',
    );
    if (imagePath != null) {
      setState(() {
        _additionalImagePaths.add(imagePath);
      });
      Logger.debug(
        '📸 [UI DEBUG] Image added to UI, total images: '
        '${_additionalImagePaths.length}',
      );
    } else {
      Logger.debug('📸 [UI DEBUG] No image captured');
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

    if (videoPath != null) {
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

  void _removeAdditionalImage(final int index) {
    setState(() {
      _additionalImagePaths.removeAt(index);
    });
  }

  void _removeAdditionalVideo(final int index) {
    setState(() {
      _additionalVideoPaths.removeAt(index);
    });
  }

  @override
  // ignore: prefer_expression_function_bodies
  Widget build(final BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Booth Details'),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveBooth,
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save'),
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
                child: _buildMediaCaptureButtons(),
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
                      ? '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}'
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
  }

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

  Future<void> _saveBooth() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final boothProvider = context.read<BoothProvider>();
      final localId = await boothProvider.createBooth(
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

        imagePaths: [...widget.imagePaths, ..._additionalImagePaths],
        videoPaths: [...widget.videoPaths, ..._additionalVideoPaths],
      );

      if (localId != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booth saved successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save booth: $e'),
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
}
