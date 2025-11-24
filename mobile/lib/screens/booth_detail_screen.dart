// UI screen: Booth Detail Screen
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

import '../models/booth.dart';
import '../models/item.dart';
import '../providers/booth_provider.dart';
import '../providers/item_provider.dart';
import '../providers/sync_provider.dart';
import '../theme/app_theme.dart';
import '../utils/logger.dart';
import '../utils/video_thumbnail_helper.dart';
import '../widgets/booth_sync_dialog.dart';
import 'booth_edit_screen.dart';
import 'image_gallery_screen.dart';
import 'item_detail_screen.dart';
import 'item_form_screen.dart';
import 'video_player_screen.dart';

/// A screen for displaying detailed information about a booth.
///
/// This screen shows:
/// - Booth media (images and videos) with navigation
/// - Booth details (title, notes, location, event info, contact info)
/// - Associated items in a grid layout
/// - Actions to add items, edit booth, or delete booth
///
/// The screen automatically refreshes when returning from edit screens
/// to ensure the latest data is displayed.
class BoothDetailScreen extends StatefulWidget {
  /// Creates a new [BoothDetailScreen] for the given [booth].
  const BoothDetailScreen({super.key, required this.booth});

  /// The booth to display details for.
  final Booth booth;

  @override
  State<BoothDetailScreen> createState() => _BoothDetailScreenState();
}

class _BoothDetailScreenState extends State<BoothDetailScreen> {
  List<Item> _items = [];
  bool _isLoadingItems = true;
  bool _isAddingItem = false;
  Booth? _currentBooth;
  final PageController _mediaPageController = PageController();
  int _currentMediaIndex = 0;
  // Cache video thumbnail paths
  final Map<String, String?> _videoThumbnailCache = {};

  @override
  void initState() {
    super.initState();
    _currentBooth = widget.booth;
    _loadItems();
  }

  @override
  void dispose() {
    _mediaPageController.dispose();
    super.dispose();
  }

  Future<void> _loadItems() async {
    setState(() {
      _isLoadingItems = true;
    });

    try {
      final itemProvider = context.read<ItemProvider>();
      final items = await itemProvider.getItemsByBooth(widget.booth.localId!);
      setState(() {
        _items = items;
      });
    } catch (e) {
      // Handle error
    } finally {
      setState(() {
        _isLoadingItems = false;
      });
    }
  }

  Widget _buildMediaDisplay() {
    final currentBooth = _currentBooth ?? widget.booth;
    final totalMedia =
        currentBooth.imagePaths.length + currentBooth.videoPaths.length;

    if (totalMedia == 0) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.photo_library_outlined, size: 60, color: Colors.grey),
              SizedBox(height: 12),
              Text(
                'No media available',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Stack(
      children: [
        // Main media viewer
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: PageView.builder(
            controller: _mediaPageController,
            physics: const BouncingScrollPhysics(),
            onPageChanged: (final index) {
              setState(() {
                _currentMediaIndex = index;
              });
            },
            itemCount: totalMedia,
            itemBuilder: (final context, final index) {
              if (index < currentBooth.imagePaths.length) {
                // Display image
                return _buildImageItem(currentBooth.imagePaths[index], index);
              } else {
                // Display video thumbnail
                final videoIndex = index - currentBooth.imagePaths.length;
                return _buildVideoItem(
                  currentBooth.videoPaths[videoIndex],
                  videoIndex,
                );
              }
            },
          ),
        ),

        // Media counter overlay (top-right)
        if (totalMedia > 1)
          Positioned(
            top: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_currentMediaIndex + 1}/$totalMedia',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),

        // Page indicators (bottom)
        if (totalMedia > 1)
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                totalMedia,
                (final index) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: _currentMediaIndex == index ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _currentMediaIndex == index
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),

        // Navigation arrows (for desktop/large screens)
        if (totalMedia > 1) ...[
          // Previous button
          Positioned(
            left: 8,
            top: 0,
            bottom: 0,
            child: Center(
              child: GestureDetector(
                onTap: _currentMediaIndex > 0
                    ? () {
                        _mediaPageController.previousPage(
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
                    color: _currentMediaIndex > 0
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.3),
                    size: 24,
                  ),
                ),
              ),
            ),
          ),

          // Next button
          Positioned(
            right: 8,
            top: 0,
            bottom: 0,
            child: Center(
              child: GestureDetector(
                onTap: _currentMediaIndex < totalMedia - 1
                    ? () {
                        _mediaPageController.nextPage(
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
                    color: _currentMediaIndex < totalMedia - 1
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
    );
  }

  Widget _buildImageItem(final String imagePath, final int imageIndex) =>
      GestureDetector(
      onTap: () => _showImageGallery(imageIndex),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Image with loading and error handling
          Image.file(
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

          // Image type indicator
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.image, size: 12, color: Colors.white),
                  SizedBox(width: 4),
                  Text(
                    'Photo',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

  Widget _buildVideoItem(final String videoPath, final int videoIndex) =>
      GestureDetector(
      onTap: () => _showVideoPlayer(videoIndex),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Video thumbnail or placeholder
          _buildVideoThumbnail(videoPath),

          // Play button overlay
          Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(50),
              ),
              child: const Icon(
                Icons.play_arrow,
                size: 40,
                color: Colors.white,
              ),
            ),
          ),

          // Video type indicator
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.videocam, size: 12, color: Colors.white),
                  SizedBox(width: 4),
                  Text(
                    'Video',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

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
    return const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.black87, Colors.black54, Colors.black87],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.videocam, size: 50, color: Colors.white70),
              SizedBox(height: 12),
              Text(
                'Video',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
  }

  void _showImageGallery(final int initialIndex) {
    final currentBooth = _currentBooth ?? widget.booth;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (final context) => ImageGalleryScreen(
          images: currentBooth.imagePaths,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  void _showVideoPlayer(final int videoIndex) {
    final currentBooth = _currentBooth ?? widget.booth;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (final context) =>
            VideoPlayerScreen(videoPath: currentBooth.videoPaths[videoIndex]),
      ),
    );
  }

  @override
  Widget build(final BuildContext context) => Consumer<BoothProvider>(
      builder: (final context, final boothProvider, final child) {
        // Get the latest booth data from provider
        final currentBooth = boothProvider.booths.firstWhere(
          (final b) => b.localId == widget.booth.localId,
          orElse: () => widget.booth,
        );

        return Scaffold(
          appBar: AppBar(
            title: Text(currentBooth.title ?? 'Booth Details'),
            actions: [
              IconButton(
                icon: _isAddingItem
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : const Icon(Icons.add),
                tooltip: 'Add Item',
                onPressed: _isAddingItem ? null : _addItemToBooth,
              ),
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () async {
                  // Store context before async operations
                  final navigator = Navigator.of(context);
                  final mounted = this.mounted;
                  final boothProvider = context.read<BoothProvider>();
                  
                  // Get the latest booth data from database before editing
                  await boothProvider.loadBooths();

                  // Find the updated booth in the provider's booth list
                  final latestBooth = boothProvider.booths.firstWhere(
                    (final b) => b.localId == currentBooth.localId,
                    orElse: () => currentBooth,
                  );

                  await navigator.push(
                    MaterialPageRoute(
                      builder: (final context) =>
                          BoothEditScreen(booth: latestBooth),
                    ),
                  );
                  
                  if (mounted) {
                    // Refresh booth data and items
                    unawaited(_loadItems());

                    // Get the updated booth from provider
                    await boothProvider.loadBooths();

                    // Find the updated booth in the provider's booth list
                    final updatedBooth = boothProvider.booths.firstWhere(
                      (final b) => b.localId == currentBooth.localId,
                      orElse: () => currentBooth,
                    );

                    setState(() {
                      _currentBooth = updatedBooth;
                    });
                  }
                },
              ),
              IconButton(
                icon: const Icon(Icons.delete),
                onPressed: _showDeleteDialog,
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: _loadItems,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Booth images and videos
                  Container(
                    width: double.infinity,
                    height: 280,
                    margin: const EdgeInsets.all(16),
                    child: _buildMediaDisplay(),
                  ),

                  // Sync Actions
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildSyncActions(currentBooth),
                  ),

                  const SizedBox(height: 16),

                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Basic info
                        if (currentBooth.title != null) ...[
                          Text(
                            currentBooth.title!,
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
                              'Captured: '
                              '${_formatDate(currentBooth.createdAt)}',
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Notes
                        if (currentBooth.notes != null &&
                            currentBooth.notes!.isNotEmpty) ...[
                          _buildInfoSection('Notes', currentBooth.notes!),
                          const SizedBox(height: 16),
                        ],

                        // Location info
                        if (_hasLocationInfo(currentBooth)) ...[
                          _buildLocationSection(currentBooth),
                          const SizedBox(height: 16),
                        ],

                        // Event info
                        if (_hasEventInfo(currentBooth)) ...[
                          _buildEventSection(currentBooth),
                          const SizedBox(height: 16),
                        ],

                        // Contact info
                        if (_hasContactInfo(currentBooth)) ...[
                          _buildContactSection(currentBooth),
                          const SizedBox(height: 16),
                        ],

                        // Items section
                        _buildItemsSection(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          floatingActionButton: _items.isNotEmpty
              ? FloatingActionButton.extended(
                  onPressed: _isAddingItem ? null : _addItemToBooth,
                  icon: _isAddingItem
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Icon(Icons.add),
                  label: Text(_isAddingItem ? 'Adding...' : 'Add Item'),
                  backgroundColor: _isAddingItem
                      ? Colors.grey
                      : AppTheme.secondaryTeal,
                  foregroundColor: AppTheme.textInverse,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  ),
                )
              : null,
        );
      },
    );

  Widget _buildInfoSection(final String title, final String content) =>
      Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.blue,
          ),
        ),
        const SizedBox(height: 8),
        Text(content, style: const TextStyle(fontSize: 16)),
      ],
    );

  Widget _buildLocationSection(final Booth booth) {
    final locationParts = <String>[];
    if (booth.address != null && booth.address!.isNotEmpty) {
      locationParts.add(booth.address!);
    }
    if (booth.city != null && booth.city!.isNotEmpty) {
      locationParts.add(booth.city!);
    }
    if (booth.state != null && booth.state!.isNotEmpty) {
      locationParts.add(booth.state!);
    }
    if (booth.postalCode != null && booth.postalCode!.isNotEmpty) {
      locationParts.add(booth.postalCode!);
    }
    if (booth.country != null && booth.country!.isNotEmpty) {
      locationParts.add(booth.country!);
    }

    if (locationParts.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Location',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.blue,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(Icons.location_on, size: 20, color: Colors.grey[600]),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                locationParts.join(', '),
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEventSection(final Booth booth) {
    final eventParts = <String>[];
    if (booth.boothNumber != null && booth.boothNumber!.isNotEmpty) {
      eventParts.add('Booth ${booth.boothNumber}');
    }
    if (booth.hall != null && booth.hall!.isNotEmpty) {
      eventParts.add(booth.hall!);
    }
    if (booth.eventName != null && booth.eventName!.isNotEmpty) {
      eventParts.add(booth.eventName!);
    }
    if (booth.eventDate != null) {
      eventParts.add(
        '${booth.eventDate!.day}/${booth.eventDate!.month}/${booth.eventDate!.year}',
      );
    }

    if (eventParts.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Event Details',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.blue,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(Icons.event, size: 20, color: Colors.grey[600]),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                eventParts.join(' • '),
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildContactSection(final Booth booth) {
    final contactParts = <Widget>[];
    if (booth.website != null && booth.website!.isNotEmpty) {
      contactParts.add(
        Row(
          children: [
            Icon(Icons.language, size: 16, color: Colors.grey[600]),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                booth.website!,
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.blue,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      );
    }
    if (booth.phone != null && booth.phone!.isNotEmpty) {
      contactParts.add(
        Row(
          children: [
            Icon(Icons.phone, size: 16, color: Colors.grey[600]),
            const SizedBox(width: 8),
            Expanded(
              child: Text(booth.phone!, style: const TextStyle(fontSize: 16)),
            ),
          ],
        ),
      );
    }

    if (contactParts.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Contact Information',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.blue,
          ),
        ),
        const SizedBox(height: 8),
        ...contactParts.map(
          (final widget) =>
              Padding(padding: const EdgeInsets.only(bottom: 4), child: widget),
        ),
      ],
    );
  }

  Widget _buildItemsSection() => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Items',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            Text(
              '${_items.length} items',
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
          ],
        ),
        const SizedBox(height: 16),

        if (_isLoadingItems)
          const Center(child: CircularProgressIndicator())
        else if (_items.isEmpty)
          Column(
            children: [
              const SizedBox(height: 10),
              Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 48,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No items captured yet',
                      style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add items to this booth to start '
                      'building your inventory',
                      style: TextStyle(color: Colors.grey[500], fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _isAddingItem ? null : _addItemToBooth,
                      icon: _isAddingItem
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Icon(Icons.add),
                      label: Text(
                        _isAddingItem ? 'Adding...' : 'Add First Item',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            _isAddingItem ? Colors.grey : Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 100),
            ],
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.8,
            ),
            itemCount: _items.length,
            itemBuilder: (final context, final index) {
              final item = _items[index];
              return _buildItemCard(item);
            },
          ),
      ],
    );

  Widget _buildItemCard(final Item item) => Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: InkWell(
        onTap: () async {
          // Store context before async operations
          final navigator = Navigator.of(context);
          final scaffoldMessenger = ScaffoldMessenger.of(context);
          final mounted = this.mounted;
          
          final result = await navigator.push(
            MaterialPageRoute(
              builder: (final context) => ItemDetailScreen(item: item),
            ),
          );

          // Refresh the items list when returning from item detail screen
          // This ensures any changes (deletion, updates) are reflected
          // immediately
          if (result == 'deleted' || result == 'updated') {
            // Show a brief loading indicator while refreshing
            if (mounted) {
              scaffoldMessenger.showSnackBar(
                const SnackBar(
                  content: Text('Updating booth items...'),
                  backgroundColor: Colors.blue,
                  duration: Duration(seconds: 1),
                ),
              );
            }
            unawaited(_loadItems());
          }
        },
        borderRadius: BorderRadius.circular(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Item image
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
                child: item.imagePaths.isNotEmpty
                    ? Image.file(
                        File(item.primaryImagePath),
                        width: double.infinity,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        width: double.infinity,
                        color: Colors.grey[300],
                        child: const Icon(
                          Icons.image,
                          size: 50,
                          color: Colors.grey,
                        ),
                      ),
              ),
            ),

            // Item info
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title ?? 'Untitled Item',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (item.unitPrice != null)
                    Text(
                      '\$${item.unitPrice!.toStringAsFixed(2)}',
                      style: TextStyle(
                        color: Colors.green[700],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

  bool _hasLocationInfo(final Booth booth) =>
      booth.address != null ||
      booth.city != null ||
      booth.state != null ||
      booth.postalCode != null ||
      booth.country != null;

  bool _hasEventInfo(final Booth booth) =>
      booth.boothNumber != null ||
      booth.hall != null ||
      booth.eventName != null ||
      booth.eventDate != null;

  bool _hasContactInfo(final Booth booth) =>
      booth.website != null || booth.phone != null;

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

  void _showDeleteDialog() {
    showDialog(
      context: context,
      builder: (final context) => AlertDialog(
        title: const Text('Delete Booth'),
        content: const Text(
          'Are you sure you want to delete this booth? '
          'This will also delete all associated items.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteBooth();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteBooth() async {
    Logger.debug('🗑️ [BOOTH DELETE] Starting booth deletion process...');
    try {
      // Get the current booth data
      Logger.debug('🗑️ [BOOTH DELETE] Getting booth provider and current '
          'booth...');
      final boothProvider = context.read<BoothProvider>();
      final currentBooth = boothProvider.booths.firstWhere(
        (final b) => b.localId == widget.booth.localId,
        orElse: () => widget.booth,
      );
      Logger.debug('🗑️ [BOOTH DELETE] Found booth: ${currentBooth.title} '
          '(localId: ${currentBooth.localId})');

      // Show loading indicator
      Logger.debug('🗑️ [BOOTH DELETE] Showing loading dialog...');
      unawaited(showDialog(
        context: context,
        barrierDismissible: false,
        builder: (final context) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Text('Deleting booth and items...'),
            ],
          ),
        ),
      ),);
      Logger.debug('🗑️ [BOOTH DELETE] Loading dialog shown');

      // Items will be automatically deleted due to CASCADE DELETE constraint
      // No need to manually delete items
      Logger.debug('🗑️ [BOOTH DELETE] Skipping manual item deletion '
          '(CASCADE DELETE)');

      // Delete booth image files
      Logger.debug('🗑️ [BOOTH DELETE] Deleting '
          '${currentBooth.imagePaths.length} booth image files...');
      for (final imagePath in currentBooth.imagePaths) {
        Logger.debug('🗑️ [BOOTH DELETE] Deleting image: $imagePath');
        final boothImageFile = File(imagePath);
        if (await boothImageFile.exists()) {
          await boothImageFile.delete();
          Logger.debug('🗑️ [BOOTH DELETE] Image deleted successfully');
        } else {
          Logger.debug('🗑️ [BOOTH DELETE] Image file does not exist, '
              'skipping');
        }
      }

      // Delete booth video files
      Logger.debug('🗑️ [BOOTH DELETE] Deleting '
          '${currentBooth.videoPaths.length} booth video files...');
      for (final videoPath in currentBooth.videoPaths) {
        Logger.debug('🗑️ [BOOTH DELETE] Deleting video: $videoPath');
        final boothVideoFile = File(videoPath);
        if (await boothVideoFile.exists()) {
          await boothVideoFile.delete();
          Logger.debug('🗑️ [BOOTH DELETE] Video deleted successfully');
        } else {
          Logger.debug('🗑️ [BOOTH DELETE] Video file does not exist, '
              'skipping');
        }
      }

      // Delete booth from database
      Logger.debug('🗑️ [BOOTH DELETE] Calling boothProvider.deleteBooth()...');
      await boothProvider.deleteBooth(currentBooth.localId!);
      Logger.debug('🗑️ [BOOTH DELETE] boothProvider.deleteBooth() completed');

      // Close loading dialog
      Logger.debug('🗑️ [BOOTH DELETE] Closing loading dialog...');
      if (mounted) {
        Navigator.pop(context);
        Logger.debug('🗑️ [BOOTH DELETE] Loading dialog closed');
      }

      // Show success message and navigate back
      Logger.debug('🗑️ [BOOTH DELETE] Showing success message...');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booth and all items deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );
        Logger.debug('🗑️ [BOOTH DELETE] Success message shown');

        // Navigate back to booth list
        Logger.debug('🗑️ [BOOTH DELETE] Navigating back to booth list...');
        Navigator.pop(context);
        Logger.debug('🗑️ [BOOTH DELETE] Navigation completed - '
            'deletion successful!');
      }
    } catch (e) {
      Logger.debug('🗑️ [BOOTH DELETE ERROR] Exception caught: $e');
      Logger.debug('🗑️ [BOOTH DELETE ERROR] Stack trace: '
          '${StackTrace.current}');
      
      // Close loading dialog
      Logger.debug('🗑️ [BOOTH DELETE ERROR] Closing loading dialog '
          'due to error...');
      if (mounted) {
        Navigator.pop(context);
        Logger.debug('🗑️ [BOOTH DELETE ERROR] Loading dialog closed');
      }

      // Show error message
      Logger.debug('🗑️ [BOOTH DELETE ERROR] Showing error message...');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete booth: $e'),
            backgroundColor: Colors.red,
          ),
        );
        Logger.debug('🗑️ [BOOTH DELETE ERROR] Error message shown');
      }
    }
  }


  Future<void> _addItemToBooth() async {
    if (_isAddingItem) return; // Prevent multiple taps

    setState(() {
      _isAddingItem = true;
    });

    try {
      final itemProvider = context.read<ItemProvider>();
      final imagePaths = await itemProvider.captureMultipleImages();

      if (imagePaths.isNotEmpty && mounted) {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (final context) => ItemFormScreen(
              boothLocalId: widget.booth.localId!,
              imagePaths: imagePaths,
            ),
          ),
        );

        // Refresh the items list after returning from the form
        await _loadItems();

        // Show success message if item was added
        if (mounted && result == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Item added successfully to this booth!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to capture image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAddingItem = false;
        });
      }
    }
  }

  Widget _buildSyncActions(final Booth booth) {
    final syncProvider = Provider.of<SyncProvider>(context, listen: false);
    final isAuthenticated = syncProvider.authToken != null;

    if (!isAuthenticated) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.orange.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: Colors.orange.withValues(alpha: 0.3),
          ),
        ),
        child: const Row(
          children: [
            Icon(Icons.info_outline, color: Colors.orange),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Please sign in to sync this booth',
                style: TextStyle(color: Colors.orange),
              ),
            ),
          ],
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _showSyncDialog(booth, false),
            icon: const Icon(Icons.sync),
            label: const Text('Sync'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryBlue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _showSyncDialog(booth, true),
            icon: const Icon(Icons.content_copy),
            label: const Text('Clone Booth'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primaryBlue,
              padding: const EdgeInsets.symmetric(vertical: 12),
              side: const BorderSide(color: AppTheme.primaryBlue),
            ),
          ),
        ),
      ],
    );
  }

  void _showSyncDialog(final Booth booth, final bool forceSync) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (final context) => BoothSyncDialog(
        booth: booth,
        forceSync: forceSync,
      ),
    );
  }
}
