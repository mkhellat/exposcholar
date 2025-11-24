// UI screen: Item Detail Screen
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
import 'item_edit_screen.dart';

/// A screen for displaying detailed information about an item.
///
/// This screen shows comprehensive item details including:
/// - Item images with navigation
/// - Basic information (title, description, notes)
/// - Pricing information
/// - Dimensions and volume
/// - Packaging details
/// - Additional specifications
/// - Edit and delete functionality
class ItemDetailScreen extends StatefulWidget {
  /// Creates a new [ItemDetailScreen].
  const ItemDetailScreen({super.key, required this.item});

  /// The item to display details for.
  final Item item;

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  bool _isDeleting = false;
  late Item _currentItem;

  // Image display
  final PageController _imagePageController = PageController();
  int _currentImageIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentItem = widget.item;
  }

  @override
  void dispose() {
    _imagePageController.dispose();
    super.dispose();
  }

  @override
  // ignore: prefer_expression_function_bodies
  Widget build(final BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (final didPop, final result) {
        if (!didPop) {
          // Return 'no_change' when user presses back button
          Navigator.pop(context, 'no_change');
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_currentItem.title ?? 'Item Details'),
          actions: [
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () async {
                final itemProvider = Provider.of<ItemProvider>(
                  context,
                  listen: false,
                );
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (final context) =>
                        ItemEditScreen(item: _currentItem),
                  ),
                );

                if (result == 'updated') {
                  // Refresh the item data from the provider
                  final updatedItem = await itemProvider.getItem(
                    _currentItem.localId!,
                  );
                  if (updatedItem != null && mounted) {
                    setState(() {
                      _currentItem = updatedItem;
                    });
                  }
                }
              },
              tooltip: 'Edit Item',
            ),
            IconButton(
              icon: _isDeleting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Icon(Icons.delete),
              onPressed: _isDeleting ? null : () => _showDeleteDialog(context),
              tooltip: 'Delete Item',
            ),
          ],
        ),
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Item images
              _buildMediaDisplay(),

              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Basic info
                    if (_currentItem.title != null) ...[
                      Text(
                        _currentItem.title!,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],

                    // Date
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          size: 16,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Captured: ${_formatDate(_currentItem.createdAt)}',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Description
                    if (_currentItem.description != null &&
                        _currentItem.description!.isNotEmpty) ...[
                      _buildInfoSection(
                        'Description',
                        _currentItem.description!,
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Notes
                    if (_currentItem.notes != null &&
                        _currentItem.notes!.isNotEmpty) ...[
                      _buildInfoSection('Notes', _currentItem.notes!),
                      const SizedBox(height: 24),
                    ],

                    // Pricing
                    if (_hasPricingInfo()) ...[
                      _buildPricingSection(),
                      const SizedBox(height: 24),
                    ],

                    // Dimensions
                    if (_hasDimensionInfo()) ...[
                      _buildDimensionSection(),
                      const SizedBox(height: 24),
                    ],

                    // Packaging
                    if (_hasPackagingInfo()) ...[
                      _buildPackagingSection(),
                      const SizedBox(height: 24),
                    ],

                    // Additional details
                    if (_hasAdditionalInfo()) ...[_buildAdditionalSection()],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ignore: prefer_expression_function_bodies
  Widget _buildInfoSection(final String title, final String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
        const SizedBox(height: 8),
        Text(content, style: const TextStyle(fontSize: 16)),
      ],
    );
  }

  // ignore: prefer_expression_function_bodies
  Widget _buildPricingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pricing',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
        const SizedBox(height: 16),

        if (_currentItem.unitPrice != null)
          _buildInfoRow(
            'Unit Price',
            '\$${_currentItem.unitPrice!.toStringAsFixed(2)}',
          ),
        if (_currentItem.minOrderQuantity != null)
          _buildInfoRow(
            'Min Order Quantity',
            _currentItem.minOrderQuantity.toString(),
          ),
      ],
    );
  }

  // ignore: prefer_expression_function_bodies
  Widget _buildDimensionSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Dimensions',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
        const SizedBox(height: 16),

        if (_currentItem.length != null)
          _buildInfoRow('Length', '${_currentItem.length} cm'),
        if (_currentItem.width != null)
          _buildInfoRow('Width', '${_currentItem.width} cm'),
        if (_currentItem.height != null)
          _buildInfoRow('Height', '${_currentItem.height} cm'),
        if (_currentItem.volume != null)
          _buildInfoRow('Volume', '${_currentItem.volume} cm³'),
      ],
    );
  }

  // ignore: prefer_expression_function_bodies
  Widget _buildPackagingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Packaging',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
        const SizedBox(height: 16),

        if (_currentItem.packageVolume != null)
          _buildInfoRow('Package Volume', '${_currentItem.packageVolume} m³'),
        if (_currentItem.piecesPerBox != null)
          _buildInfoRow('Pieces per Box', _currentItem.piecesPerBox.toString()),
      ],
    );
  }

  // ignore: prefer_expression_function_bodies
  Widget _buildAdditionalSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Additional Details',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
        const SizedBox(height: 16),

        if (_currentItem.weight != null)
          _buildInfoRow('Weight', '${_currentItem.weight} kg'),
      ],
    );
  }

  // ignore: prefer_expression_function_bodies
  Widget _buildInfoRow(final String label, final String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[700],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  // ignore: prefer_expression_function_bodies
  bool _hasPricingInfo() {
    return _currentItem.unitPrice != null ||
        _currentItem.minOrderQuantity != null;
  }

  // ignore: prefer_expression_function_bodies
  bool _hasDimensionInfo() {
    return _currentItem.length != null ||
        _currentItem.width != null ||
        _currentItem.height != null ||
        _currentItem.volume != null;
  }

  // ignore: prefer_expression_function_bodies
  bool _hasPackagingInfo() {
    return _currentItem.packageVolume != null ||
        _currentItem.piecesPerBox != null;
  }

  // ignore: prefer_expression_function_bodies
  bool _hasAdditionalInfo() {
    return _currentItem.weight != null;
  }

  Widget _buildMediaDisplay() {
    if (_currentItem.imagePaths.isEmpty) {
      return Container(
        width: double.infinity,
        height: 200,
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image_outlined, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No images available',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      height: 280,
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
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
              itemCount: _currentItem.imagePaths.length,
               itemBuilder: (final context, final index) =>
                   _buildImageItem(_currentItem.imagePaths[index], index),
            ),

            // Image counter
            if (_currentItem.imagePaths.length > 1)
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_currentImageIndex + 1}/${_currentItem.imagePaths.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),

            // Navigation arrows (for desktop/large screens)
            if (_currentItem.imagePaths.length > 1) ...[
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
                      if (_currentImageIndex <
                          _currentItem.imagePaths.length - 1) {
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
            if (_currentItem.imagePaths.length > 1)
              Positioned(
                bottom: 12,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _currentItem.imagePaths.length,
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
      ),
    );
  }

  // ignore: prefer_expression_function_bodies
  Widget _buildImageItem(final String imagePath, final int index) {
    return GestureDetector(
      onTap: () => _showFullScreenImage(imagePath),
      child: Image.file(
        File(imagePath),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        // ignore: prefer_expression_function_bodies
        errorBuilder: (final context, final error, final stackTrace) {
          return Container(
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
          );
        },
      ),
    );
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

  String _formatDate(final DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  void _showDeleteDialog(final BuildContext context) {
    // Check if localId exists before showing delete dialog
    if (_currentItem.localId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot delete item: Item ID not found'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (final context) => AlertDialog(
        title: const Text('Delete Item'),
        content: const Text(
          'Are you sure you want to delete this item? '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: _isDeleting ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: _isDeleting
                ? null
                : () async {
                    Navigator.pop(context); // Close the dialog
                    await _deleteItem(context);
                  },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: _isDeleting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.red),
                    ),
                  )
                : const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteItem(final BuildContext context) async {
    if (_currentItem.localId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot delete item: Item ID not found'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isDeleting = true;
    });

    try {
      // Delete the item from the database
      final itemProvider = context.read<ItemProvider>();
      await itemProvider.deleteItem(_currentItem.localId!);

      // Try to delete the associated image file
      try {
        // Delete item image files
        for (final imagePath in _currentItem.imagePaths) {
          final imageFile = File(imagePath);
          if (await imageFile.exists()) {
            await imageFile.delete();
          }
        }
      } catch (e) {
        // Image deletion is not critical, just log it
        Logger.debug('Failed to delete image file: $e');
      }

      if (context.mounted) {
        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Item deleted successfully'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );

        // Navigate back to the previous screen with 'deleted' result
        Navigator.pop(context, 'deleted');
      }
    } catch (e) {
      if (context.mounted) {
        // Show error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete item: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }
}
