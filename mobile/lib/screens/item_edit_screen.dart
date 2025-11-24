// UI screen: Item Edit Screen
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

import '../models/item.dart';
import '../providers/item_provider.dart';
import '../utils/logger.dart';

/// A screen for editing existing item information and media.
///
/// This screen allows users to:
/// - Edit item details (title, description, notes, pricing, dimensions)
/// - Add new photos to the item
/// - Remove existing photos
/// - Update all item metadata
///
/// The screen maintains the original item data while tracking changes
/// for proper synchronization with the backend.
class ItemEditScreen extends StatefulWidget {
  /// Creates a new [ItemEditScreen] for editing the given [item].
  const ItemEditScreen({super.key, required this.item});

  /// The item to be edited.
  final Item item;

  @override
  State<ItemEditScreen> createState() => _ItemEditScreenState();
}

class _ItemEditScreenState extends State<ItemEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _notesController = TextEditingController();
  final _unitPriceController = TextEditingController();
  final _lengthController = TextEditingController();
  final _widthController = TextEditingController();
  final _heightController = TextEditingController();
  final _volumeController = TextEditingController();
  final _packageVolumeController = TextEditingController();
  final _piecesPerBoxController = TextEditingController();
  final _weightController = TextEditingController();
  final _minOrderQuantityController = TextEditingController();

  bool _isSaving = false;
  bool _isCapturingImage = false;

  // Image management
  final List<String> _additionalImagePaths = [];
  final List<String> _deletedOriginalImagePaths = [];

  // Page controller for image display
  final PageController _imagePageController = PageController();
  int _currentImageIndex = 0;

  @override
  void initState() {
    super.initState();
    // Initialize controllers with existing item data
    _titleController.text = widget.item.title ?? '';
    _descriptionController.text = widget.item.description ?? '';
    _notesController.text = widget.item.notes ?? '';
    _unitPriceController.text = widget.item.unitPrice?.toString() ?? '';
    _lengthController.text = widget.item.length?.toString() ?? '';
    _widthController.text = widget.item.width?.toString() ?? '';
    _heightController.text = widget.item.height?.toString() ?? '';
    _volumeController.text = widget.item.volume?.toString() ?? '';
    _packageVolumeController.text = widget.item.packageVolume?.toString() ?? '';
    _piecesPerBoxController.text = widget.item.piecesPerBox?.toString() ?? '';
    _weightController.text = widget.item.weight?.toString() ?? '';
    _minOrderQuantityController.text =
        widget.item.minOrderQuantity?.toString() ?? '';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _notesController.dispose();
    _unitPriceController.dispose();
    _lengthController.dispose();
    _widthController.dispose();
    _heightController.dispose();
    _volumeController.dispose();
    _packageVolumeController.dispose();
    _piecesPerBoxController.dispose();
    _weightController.dispose();
    _minOrderQuantityController.dispose();
    _imagePageController.dispose();
    super.dispose();
  }

  @override
  Widget build(final BuildContext context) => Scaffold(
      appBar: AppBar(
        title: const Text('Edit Item'),
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            )
          else
            TextButton(
              onPressed: _saveItem,
              child: const Text(
                'Update',
                style: TextStyle(color: Colors.white),
              ),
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
              // Image Management Section
              _buildImageSection(),

              const SizedBox(height: 24),

              // Basic Information
              _buildSectionHeader('Basic Information'),
              _buildTextField(
                controller: _titleController,
                label: 'Title',
                hint: 'Item title',
              ),
              _buildTextField(
                controller: _descriptionController,
                label: 'Description',
                hint: 'Item description',
                maxLines: 3,
              ),
              _buildTextField(
                controller: _notesController,
                label: 'Notes',
                hint: 'Additional notes',
                maxLines: 3,
              ),

              const SizedBox(height: 16),

              // Pricing
              _buildSectionHeader('Pricing'),
              _buildTextField(
                controller: _unitPriceController,
                label: 'Unit Price',
                hint: 'Price per unit',
                keyboardType: TextInputType.number,
              ),

              const SizedBox(height: 16),

              // Dimensions
              _buildSectionHeader('Dimensions (cm)'),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      controller: _lengthController,
                      label: 'Length',
                      hint: 'Length in cm',
                      keyboardType: TextInputType.number,
                      onChanged: _calculateVolume,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildTextField(
                      controller: _widthController,
                      label: 'Width',
                      hint: 'Width in cm',
                      keyboardType: TextInputType.number,
                      onChanged: _calculateVolume,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      controller: _heightController,
                      label: 'Height',
                      hint: 'Height in cm',
                      keyboardType: TextInputType.number,
                      onChanged: _calculateVolume,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildTextField(
                      controller: _volumeController,
                      label: 'Volume (cm³)',
                      hint: 'Auto-calculated',
                      keyboardType: TextInputType.number,
                      enabled: false,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Packaging
              _buildSectionHeader('Packaging'),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      controller: _packageVolumeController,
                      label: 'CBM',
                      hint: 'Package volume in m³',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildTextField(
                      controller: _piecesPerBoxController,
                      label: 'Pieces per Box',
                      hint: 'Number of pieces per box',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Additional Details
              _buildSectionHeader('Additional Details'),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      controller: _weightController,
                      label: 'Weight (kg)',
                      hint: 'Weight in kilograms',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildTextField(
                      controller: _minOrderQuantityController,
                      label: 'Min Order Quantity',
                      hint: 'Minimum order quantity',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );

  Widget _buildSectionHeader(final String title) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.green,
        ),
      ),
    );

  Widget _buildTextField({
    required final TextEditingController controller,
    required final String label,
    required final String hint,
    final int maxLines = 1,
    final TextInputType? keyboardType,
    final bool enabled = true,
    final Function(String)? onChanged,
  }) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          filled: true,
          fillColor: enabled ? Colors.grey[50] : Colors.grey[200],
        ),
        maxLines: maxLines,
        keyboardType: keyboardType,
        enabled: enabled,
        onChanged: onChanged,
      ),
    );

  void _calculateVolume(final String value) {
    final length = double.tryParse(_lengthController.text.trim());
    final width = double.tryParse(_widthController.text.trim());
    final height = double.tryParse(_heightController.text.trim());

    if (length != null && width != null && height != null) {
      _volumeController.text = (length * width * height).toStringAsFixed(2);
    } else {
      _volumeController.text = '';
    }
  }

  Widget _buildImageSection() {
    // Get remaining original images (excluding deleted ones)
    final remainingOriginalImages = widget.item.imagePaths
        .where((final path) => !_deletedOriginalImagePaths.contains(path))
        .toList();

    // Combine remaining original images with additional images
    final allImages = [...remainingOriginalImages, ..._additionalImagePaths];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Images'),

        if (allImages.isEmpty)
          _buildEmptyImageState()
        else
          _buildImagePreview(allImages),

        const SizedBox(height: 16),

        // Add image button
        _buildAddImageButton(),
      ],
    );
  }

  Widget _buildEmptyImageState() => Container(
      height: 200,
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image_outlined, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No images added yet',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap the button below to add images',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );

  Widget _buildImagePreview(final List<String> images) => Container(
      height: 280,
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        children: [
          // Main image viewer
          PageView.builder(
            controller: _imagePageController,
            physics: const BouncingScrollPhysics(),
            onPageChanged: (final index) {
              setState(() {
                _currentImageIndex = index;
              });
            },
            itemCount: images.length,
            itemBuilder: (final context, final index) =>
                _buildImageItem(images[index], index),
          ),

          // Image counter
          if (images.length > 1)
            Positioned(
              top: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_currentImageIndex + 1}/${images.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),

          // Delete button
          Positioned(
            top: 12,
            left: 12,
            child: GestureDetector(
              onTap: () => _removeImage(images[_currentImageIndex]),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.close, color: Colors.white, size: 16),
              ),
            ),
          ),

          // Navigation arrows (for desktop/large screens)
          if (images.length > 1) ...[
            // Left arrow
            Positioned(
              left: 8,
              top: 0,
              bottom: 0,
              child: Center(
                child: GestureDetector(
                  onTap: () {
                    if (_currentImageIndex > 0) {
                      _imagePageController.previousPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.chevron_left,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),

            // Right arrow
            Positioned(
              right: 8,
              top: 0,
              bottom: 0,
              child: Center(
                child: GestureDetector(
                  onTap: () {
                    if (_currentImageIndex < images.length - 1) {
                      _imagePageController.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.chevron_right,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ],

          // Page indicators
          if (images.length > 1)
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  images.length,
                  (final index) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _currentImageIndex == index
                          ? Colors.white
                          : Colors.white54,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

  Widget _buildImageItem(final String imagePath, final int index) =>
      GestureDetector(
      onTap: () => _showFullScreenImage(imagePath),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(
          File(imagePath),
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (final context, final error, final stackTrace) =>
              Container(
              color: Colors.grey[200],
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.broken_image, size: 48, color: Colors.grey),
                    SizedBox(height: 8),
                    Text(
                      'Failed to load image',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
        ),
      ),
    );

  Widget _buildAddImageButton() => SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _isCapturingImage ? null : _captureImage,
        icon: _isCapturingImage
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Icon(Icons.camera_alt),
        label: Text(_isCapturingImage ? 'Capturing...' : 'Add Image'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );

  Future<void> _captureImage() async {
    setState(() {
      _isCapturingImage = true;
    });

    try {
      final itemProvider = Provider.of<ItemProvider>(context, listen: false);
      final imagePath = await itemProvider.captureItemImage();

      if (imagePath != null) {
        setState(() {
          _additionalImagePaths.add(imagePath);
          _currentImageIndex = _additionalImagePaths.length - 1;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Image captured successfully!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to capture image'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error capturing image: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCapturingImage = false;
        });
      }
    }
  }

  void _removeImage(final String imagePath) {
    // Check if it's an original image or an additional image
    final isOriginal = widget.item.imagePaths.contains(imagePath);

    if (isOriginal) {
      // Add to deleted original images list
      setState(() {
        _deletedOriginalImagePaths.add(imagePath);
      });
    } else {
      // Remove from additional images list
      setState(() {
        _additionalImagePaths.remove(imagePath);
      });
    }

    // Adjust current index if needed
    if (_currentImageIndex >= _getAllImages().length) {
      setState(() {
        _currentImageIndex = (_getAllImages().length - 1)
            .clamp(0, double.infinity)
            .toInt();
      });
    }
  }

  List<String> _getAllImages() {
    final remainingOriginalImages = widget.item.imagePaths
        .where((final path) => !_deletedOriginalImagePaths.contains(path))
        .toList();
    return [...remainingOriginalImages, ..._additionalImagePaths];
  }

  void _showFullScreenImage(final String imagePath) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (final context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          body: Center(
            child: InteractiveViewer(
              child: Image.file(File(imagePath), fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _saveItem() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      // Debug logging
      Logger.debug(
        '📦 [EDIT DEBUG] Original item serverId: ${widget.item.serverId}',
      );
      Logger.debug(
        '📦 [EDIT DEBUG] Original item localId: ${widget.item.localId}',
      );
      Logger.debug(
        '📦 [EDIT DEBUG] Original image paths: ${widget.item.imagePaths}',
      );
      Logger.debug(
        '📦 [EDIT DEBUG] Additional image paths: $_additionalImagePaths',
      );
      Logger.debug(
        '📦 [EDIT DEBUG] Deleted original image paths: '
        '$_deletedOriginalImagePaths',
      );

      // Get remaining original images
      final remainingOriginalImages = widget.item.imagePaths
          .where((final path) => !_deletedOriginalImagePaths.contains(path))
          .toList();

      // Combine remaining original images with additional images
      final finalImagePaths = [
        ...remainingOriginalImages,
        ..._additionalImagePaths,
      ];

      Logger.debug(
        '📦 [EDIT DEBUG] Final image paths being sent: $finalImagePaths',
      );

      final itemProvider = Provider.of<ItemProvider>(context, listen: false);
      final success = await itemProvider.updateItem(
        localId: widget.item.localId!,
        title: _titleController.text.trim().isEmpty
            ? null
            : _titleController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        unitPrice: _unitPriceController.text.trim().isEmpty
            ? null
            : double.tryParse(_unitPriceController.text.trim()),
        length: _lengthController.text.trim().isEmpty
            ? null
            : double.tryParse(_lengthController.text.trim()),
        width: _widthController.text.trim().isEmpty
            ? null
            : double.tryParse(_widthController.text.trim()),
        height: _heightController.text.trim().isEmpty
            ? null
            : double.tryParse(_heightController.text.trim()),
        volume: _volumeController.text.trim().isEmpty
            ? null
            : double.tryParse(_volumeController.text.trim()),
        packageVolume: _packageVolumeController.text.trim().isEmpty
            ? null
            : double.tryParse(_packageVolumeController.text.trim()),
        piecesPerBox: _piecesPerBoxController.text.trim().isEmpty
            ? null
            : int.tryParse(_piecesPerBoxController.text.trim()),
        weight: _weightController.text.trim().isEmpty
            ? null
            : double.tryParse(_weightController.text.trim()),
        minOrderQuantity: _minOrderQuantityController.text.trim().isEmpty
            ? null
            : int.tryParse(_minOrderQuantityController.text.trim()),
        imagePaths: finalImagePaths,
        newImagePaths: _additionalImagePaths,
        deletedImagePaths: _deletedOriginalImagePaths,
      );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Item updated successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );

        // Return 'updated' to indicate successful update
        Navigator.pop(context, 'updated');
      } else if (!success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update item'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update item: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }
}
