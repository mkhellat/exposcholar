// UI screen: Item Form Screen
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

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/item_provider.dart';
import '../theme/app_theme.dart';

/// A screen for creating new items with detailed information and image support.
///
/// This screen provides a comprehensive form for creating items including:
/// - Basic information (title, description, notes)
/// - Pricing information
/// - Dimensions and volume calculations
/// - Packaging details
/// - Additional specifications
/// - Image capture and management
class ItemFormScreen extends StatefulWidget {
  /// Creates a new [ItemFormScreen].
  const ItemFormScreen({
    super.key,
    required this.boothLocalId,
    required this.imagePaths,
  });

  /// The local ID of the booth this item belongs to.
  final String boothLocalId;
  
  /// List of image paths for the item.
  final List<String> imagePaths;

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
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
  bool _isLoading = false;
  bool _isCapturingImage = false;

  // Dynamic list of image paths that can be modified
  late List<String> _imagePaths;
  final PageController _imagePageController = PageController();
  int _currentImageIndex = 0;

  @override
  void initState() {
    super.initState();
    // Initialize with the provided image paths
    _imagePaths = List<String>.from(widget.imagePaths);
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
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: AppTheme.textInverse,
        title: const Text('Item Details'),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveItem,
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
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
              // Enhanced image preview section
              _buildImageSection(),

              const SizedBox(height: 24),

              // Basic Information
              _buildSectionHeader('Basic Information'),
              _buildTextField(
                controller: _titleController,
                label: 'Item Title',
                hint: 'Enter item name or title',
              ),
              _buildTextField(
                controller: _descriptionController,
                label: 'Description',
                hint: 'Describe the item',
                maxLines: 3,
              ),
              _buildTextField(
                controller: _notesController,
                label: 'Notes',
                hint: 'Add any additional notes',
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
                      label: 'Min Order Qty',
                      hint: 'Minimum order quantity',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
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

  Future<void> _saveItem() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final itemProvider = context.read<ItemProvider>();
      final localId = await itemProvider.createItem(
        boothLocalId: widget.boothLocalId,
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
        imagePaths: _imagePaths, // Use dynamic image paths
      );

      if (localId != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Item saved successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true); // Return true to indicate success
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save item: $e'),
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

  Widget _buildImageSection() {
    if (_imagePaths.isEmpty) {
      return _buildEmptyImageState();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with image count and add button
        Row(
          children: [
            const Icon(
              Icons.photo_library,
              color: AppTheme.primaryBlue,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              'Item Photos (${_imagePaths.length})',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            _buildAddImageButton(),
          ],
        ),
        const SizedBox(height: 16),

        // Main image viewer
        _buildMainImageViewer(),

        const SizedBox(height: 12),

        // Thumbnail strip
        if (_imagePaths.length > 1) _buildThumbnailStrip(),

        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildEmptyImageState() => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.grey[300]!,
          width: 2,
          style: BorderStyle.solid,
        ),
      ),
      child: Column(
        children: [
          Icon(Icons.add_a_photo, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No photos yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add photos to showcase your item',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
          const SizedBox(height: 20),
          _buildAddImageButton(isLarge: true),
        ],
      ),
    );

  Widget _buildAddImageButton({final bool isLarge = false}) =>
      ElevatedButton.icon(
      onPressed: _isCapturingImage ? null : _captureAdditionalImage,
      icon: _isCapturingImage
          ? SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(
                  isLarge ? Colors.white : AppTheme.primaryBlue,
                ),
              ),
            )
          : Icon(Icons.add_a_photo, size: isLarge ? 20 : 16),
      label: Text(
        _isCapturingImage ? 'Capturing...' : 'Add Photo',
        style: TextStyle(
          fontSize: isLarge ? 16 : 14,
          fontWeight: isLarge ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: isLarge ? AppTheme.primaryBlue : Colors.white,
        foregroundColor: isLarge ? Colors.white : AppTheme.primaryBlue,
        side: isLarge ? null : const BorderSide(color: AppTheme.primaryBlue),
        padding: EdgeInsets.symmetric(
          horizontal: isLarge ? 24 : 16,
          vertical: isLarge ? 16 : 12,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(isLarge ? 12 : 8),
        ),
      ),
    );

  Widget _buildMainImageViewer() => Container(
      height: 280,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Main image
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: PageView.builder(
              controller: _imagePageController,
              physics: const BouncingScrollPhysics(),
              onPageChanged: (final index) {
                setState(() {
                  _currentImageIndex = index;
                });
              },
              itemCount: _imagePaths.length,
              itemBuilder: (final context, final index) =>
                  _buildLazyImageItem(_imagePaths[index], index),
            ),
          ),

          // Image counter overlay
          if (_imagePaths.length > 1)
            Positioned(
              top: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_currentImageIndex + 1}/${_imagePaths.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),

          // Delete button overlay
          Positioned(
            top: 12,
            left: 12,
            child: GestureDetector(
              onTap: () => _deleteImage(_currentImageIndex),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.delete, color: Colors.white, size: 18),
              ),
            ),
          ),

          // Navigation arrows
          if (_imagePaths.length > 1) ...[
            // Previous arrow
            Positioned(
              left: 8,
              top: 0,
              bottom: 0,
              child: Center(
                child: GestureDetector(
                  onTap: _currentImageIndex > 0
                      ? () {
                          _imagePageController.previousPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        }
                      : null,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(
                      Icons.chevron_left,
                      color: _currentImageIndex > 0
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.3),
                      size: 24,
                    ),
                  ),
                ),
              ),
            ),

            // Next arrow
            Positioned(
              right: 8,
              top: 0,
              bottom: 0,
              child: Center(
                child: GestureDetector(
                  onTap: _currentImageIndex < _imagePaths.length - 1
                      ? () {
                          _imagePageController.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        }
                      : null,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(
                      Icons.chevron_right,
                      color: _currentImageIndex < _imagePaths.length - 1
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.3),
                      size: 24,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );

  /// Builds a lazy-loaded image item to avoid blocking main thread
  Widget _buildLazyImageItem(final String imagePath, final int index) {
    // Only load the current image and adjacent ones
    final shouldLoad = (index - _currentImageIndex).abs() <= 1;
    
    if (!shouldLoad) {
      // Return a placeholder for images that are not currently visible
      return Container(
        color: Colors.grey[200],
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.image, size: 48, color: Colors.grey),
              SizedBox(height: 8),
              Text(
                'Loading...',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }
    
    return GestureDetector(
      onTap: () => _showFullScreenImage(index),
      child: Image.file(
        File(imagePath),
        fit: BoxFit.cover,
        errorBuilder: (final context, final error, final stackTrace) =>
            Container(
            color: Colors.grey[300],
            child: const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.broken_image, size: 40, color: Colors.grey),
                  SizedBox(height: 8),
                  Text(
                    'Image not found',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        frameBuilder: (
          final context,
          final child,
          final frame,
          final wasSynchronouslyLoaded,
        ) {
          if (wasSynchronouslyLoaded) return child;
          return AnimatedOpacity(
            opacity: frame == null ? 0 : 1,
            duration: const Duration(milliseconds: 300),
            child: frame == null
                ? Container(
                    color: Colors.grey[200],
                    child: const Center(child: CircularProgressIndicator()),
                  )
                : child,
          );
        },
      ),
    );
  }

  Widget _buildThumbnailStrip() => SizedBox(
      height: 70,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _imagePaths.length,
        itemBuilder: (final context, final index) {
          final isSelected = index == _currentImageIndex;
          return GestureDetector(
            onTap: () {
              _imagePageController.animateToPage(
                index,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            },
            child: Container(
              width: 70,
              height: 70,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? AppTheme.primaryBlue : Colors.grey[300]!,
                  width: isSelected ? 3 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: _buildLazyThumbnail(_imagePaths[index], index),
              ),
            ),
          );
        },
      ),
    );

  /// Builds a lazy-loaded thumbnail to avoid blocking main thread
  Widget _buildLazyThumbnail(final String imagePath, final int index) {
    // Only load thumbnails that are visible or near the current selection
    final shouldLoad = (index - _currentImageIndex).abs() <= 2;
    
    if (!shouldLoad) {
      // Return a placeholder for images that are far from current selection
      return Container(
        color: Colors.grey[200],
        child: const Center(
          child: Icon(Icons.image, size: 24, color: Colors.grey),
        ),
      );
    }
    
    return Image.file(
      File(imagePath),
      fit: BoxFit.cover,
      // Use cached network image approach for better performance
      frameBuilder: (
        final context,
        final child,
        final frame,
        final wasSynchronouslyLoaded,
      ) {
        if (wasSynchronouslyLoaded) return child;
        return AnimatedOpacity(
          opacity: frame == null ? 0 : 1,
          duration: const Duration(milliseconds: 200),
          child: frame == null
              ? Container(
                  color: Colors.grey[200],
                  child: const Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                )
              : child,
        );
      },
      errorBuilder: (final context, final error, final stackTrace) =>
          Container(
        color: Colors.grey[200],
        child: const Center(
          child: Icon(Icons.broken_image, size: 24, color: Colors.grey),
        ),
      ),
    );
  }

  Future<void> _captureAdditionalImage() async {
    setState(() {
      _isCapturingImage = true;
    });

    try {
      final itemProvider = context.read<ItemProvider>();
      final imagePath = await itemProvider.captureAdditionalImage();

      if (imagePath != null) {
        setState(() {
          _imagePaths.add(imagePath);
          _currentImageIndex = _imagePaths.length - 1;
        });

        // Animate to the new image
        if (_imagePaths.length > 1) {
          unawaited(_imagePageController.animateToPage(
            _currentImageIndex,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          ),);
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Photo added successfully!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Photo capture was cancelled'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to capture photo: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isCapturingImage = false;
      });
    }
  }

  void _deleteImage(final int index) {
    if (_imagePaths.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You need at least one photo for the item'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (final BuildContext context) => AlertDialog(
          title: const Text('Delete Photo'),
          content: const Text('Are you sure you want to delete this photo?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                setState(() {
                  _imagePaths.removeAt(index);
                  if (_currentImageIndex >= _imagePaths.length) {
                    _currentImageIndex = _imagePaths.length - 1;
                  }
                });

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Photo deleted'),
                    backgroundColor: Colors.green,
                  ),
                );
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        ),
    );
  }

  void _showFullScreenImage(final int index) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (final context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            title: Text('Photo ${index + 1} of ${_imagePaths.length}'),
          ),
          body: Center(
            child: InteractiveViewer(
              child: Image.file(File(_imagePaths[index]), fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }
}
